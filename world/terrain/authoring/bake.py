#!/usr/bin/env python3
"""Compose independent Gaea exports into registered Godot terrain maps, in world metres."""

import argparse
import hashlib
import json
import math
import shutil
from pathlib import Path

import numpy as np
import OpenEXR
from PIL import Image, ImageDraw
from scipy.interpolate import CubicSpline
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates


ROOT = Path(__file__).resolve().parent


def smooth(low, high, value):
    """Cubic falloff with a flat derivative at both ends."""
    part = np.clip((value - low) / (high - low), 0, 1)
    return part * part * (3 - 2 * part)


def to_linear(colour):
    """Decode an sRGB colour image before resampling or blending."""
    return np.where(colour <= 0.04045, colour / 12.92,
                    ((colour + 0.055) / 1.055) ** 2.4).astype(np.float32)


def to_srgb(colour):
    """Encode the composed linear colours for a Godot source_color texture."""
    colour = np.clip(colour, 0, 1)
    return np.where(colour <= 0.0031308, colour * 12.92,
                    1.055 * colour ** (1 / 2.4) - 0.055)


def read_height(path):
    """Read the scalar float heightfield without normalizing its original range."""
    with OpenEXR.File(str(path), separate_channels=True) as image:
        channels = image.channels()
        key = 'Y' if 'Y' in channels else 'R'
        data = channels[key].pixels.astype(np.float32)
    if data.ndim != 2 or min(data.shape) < 2 or not np.isfinite(data).all():
        raise ValueError(f'Invalid heightfield: {path}')
    return data


def read_colour(path):
    """Load Gaea's sRGB PNG and decode its RGB channels to linear light."""
    with Image.open(path) as image:
        return to_linear(np.asarray(image.convert('RGB'), dtype=np.float32) / 255)


def load_sources(layout, source):
    """Load only the explicitly named terrain exports; assembly drafts are never inputs."""
    loaded = []
    hashes = {}
    for piece in layout['pieces']:
        name = piece['name']
        if not name or '/' in name or '\\' in name or 'draft' in name.lower():
            raise ValueError(f'Invalid terrain source name: {name}')
        height_path = source / f'{name}_heightmap_Out.exr'
        colour_path = source / f'{name}_texture_Out.png'
        height, colour = read_height(height_path), read_colour(colour_path)
        if colour.shape[:2] != height.shape:
            raise ValueError(f'Height and colour dimensions differ: {name}')
        spacing = [piece['size'][0] / (height.shape[1] - 1),
                   piece['size'][1] / (height.shape[0] - 1)]
        if layout['pixel_size'] > min(spacing) and not layout.get('allow_downsample', False):
            raise ValueError(f'{name} needs pixel_size <= {min(spacing):.4f} m to retain '
                             'source detail; reduce it or set allow_downsample explicitly')
        mask = None
        if piece.get('mask'):
            mask_path = source / piece['mask']
            with Image.open(mask_path) as image:
                mask = np.asarray(image.convert('L'), dtype=np.float32) / 255
            hashes[mask_path.name] = hashlib.sha256(mask_path.read_bytes()).hexdigest()
        loaded.append((piece, height, colour, mask))
        for path in (height_path, colour_path):
            hashes[path.name] = hashlib.sha256(path.read_bytes()).hexdigest()
    return loaded, hashes


def validate(layout):
    """Reject ambiguous dimensions and invalid blend settings before allocating the world."""
    def finite(value):
        if isinstance(value, dict):
            return all(finite(item) for item in value.values())
        if isinstance(value, list):
            return all(finite(item) for item in value)
        return not isinstance(value, (int, float)) or math.isfinite(value)

    if not finite(layout):
        raise ValueError('Layout numbers must be finite')
    if layout['version'] != 1 or not layout['pieces']:
        raise ValueError('Expected a version 1 layout with terrain pieces')
    pixel = layout['pixel_size']
    if pixel <= 0 or layout['shore_weight'] <= 0:
        raise ValueError('Pixel size and shore weight must be positive')
    if layout['seabed'] >= layout['sea_level']:
        raise ValueError('The seabed must lie below the sea')
    for size in layout['size']:
        if size <= 0 or not math.isclose(size / pixel, round(size / pixel)):
            raise ValueError('World dimensions must be positive whole numbers of cells')
    names = [piece['name'] for piece in layout['pieces']]
    if len(set(names)) != len(names):
        raise ValueError('Terrain piece names must be unique')
    for piece in layout['pieces']:
        if min(piece['size']) <= 0 or not 0 < piece['edge_blend'] <= 1:
            raise ValueError(f'Invalid size or edge blend: {piece["name"]}')
        if piece['shape'] < 2 or piece.get('edge_warp', 0) < 0:
            raise ValueError(f'Invalid footprint shape: {piece["name"]}')
        if not 0 <= piece['region'] <= 1 or not 0 <= piece['life'] <= 1:
            raise ValueError(f'Invalid ground control values: {piece["name"]}')
        patches = piece.get('life_patches')
        if patches and (patches['size'] <= 0 or not 0.005 < patches['fraction'] < 1
                        or not piece['life'] <= patches['peak'] <= 1):
            raise ValueError(f'Invalid vegetation patches: {piece["name"]}')
        for fade in piece.get('fades', []):
            if fade['axis'] not in ('x', 'z') or fade['from'] == fade['to']:
                raise ValueError(f'Invalid directional fade: {piece["name"]}')
    plaza = layout.get('plaza')
    if plaza and (plaza['radius'] < 0 or plaza['blend'] <= 0):
        raise ValueError('The plaza needs a nonnegative radius and a positive blend width')
    coast = layout.get('coastal_sand')
    if coast:
        if coast['texture'] not in names:
            raise ValueError('Coastal sand must name one of the terrain colour sources')
        if min(coast[key] for key in ['width', 'blend', 'shelf', 'texture_size',
                                     'region_blend', 'rise']) <= 0:
            raise ValueError('Coastal sand dimensions and blends must be positive')
    landmass = layout.get('landmass')
    if landmass and (len(landmass['outline']) < 4
                     or min(landmass['shore_blend'], landmass['shelf']) <= 0):
        raise ValueError('A continent needs a closed outline and positive shore dimensions')


def coordinates(piece, x, z):
    """Map world coordinates into one rotated terrain's normalized source coordinates."""
    angle = math.radians(piece['rotation'])
    dx, dz = x - piece['centre'][0], z - piece['centre'][1]
    u = (math.cos(angle) * dx + math.sin(angle) * dz) / piece['size'][0] + 0.5
    v = (-math.sin(angle) * dx + math.cos(angle) * dz) / piece['size'][1] + 0.5
    return np.broadcast_arrays(u, v)


def sample(image, u, v):
    """Bilinearly sample registered source data, retaining its orientation and endpoints."""
    points = np.array([v * (image.shape[0] - 1), u * (image.shape[1] - 1)])
    return map_coordinates(image, points, order=1, mode='nearest', prefilter=False)


def weight_of(piece, u, v, mask=None, extend=False):
    """Feather an irregular rounded footprint inside the square export and an optional mask."""
    across, down = (u - 0.5) * 2, (v - 0.5) * 2
    power = piece['shape']
    radius = (abs(across) ** power + abs(down) ** power) ** (1 / power)
    warp = np.sin(across * 7 + down * 3) * np.sin(down * 9 - across * 2)
    radius += warp * piece.get('edge_warp', 0) * smooth(0.4, 0.9, radius)
    weight = 1 - smooth(1 - piece['edge_blend'], 1, radius)
    border = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v))
    weight *= smooth(0, piece['edge_blend'] * 0.25, border)
    if extend:
        weight += smooth(0, 0.1, border) * np.exp(-radius * radius) * 0.001
    if piece.get('fades'):
        angle = math.radians(piece['rotation'])
        dx, dz = (u - 0.5) * piece['size'][0], (v - 0.5) * piece['size'][1]
        x = piece['centre'][0] + math.cos(angle) * dx - math.sin(angle) * dz
        z = piece['centre'][1] + math.sin(angle) * dx + math.cos(angle) * dz
        for fade in piece['fades']:
            axis = x if fade['axis'] == 'x' else z
            along = z if fade['axis'] == 'x' else x
            bend = np.sin(along / 192 + np.sin(along / 384)) * fade.get('warp', 0)
            weight *= 1 - smooth(fade['from'], fade['to'], axis + bend)
    if mask is not None:
        weight *= sample(mask, u, v)
    return weight.astype(np.float32)


def life_of(piece, height):
    """Keep rocky terrain bare except for sparse growth in its exported erosion depressions."""
    life = np.full_like(height, piece['life'], dtype=np.float32)
    patches = piece.get('life_patches')
    if not patches:
        return life
    spacing = piece['size'][0] / (height.shape[1] - 1)
    hollow = gaussian_filter(height, patches['size'] / spacing) - height
    low, high = np.quantile(hollow, [1 - patches['fraction'], 0.995])
    if high > low:
        life += (patches['peak'] - piece['life']) * smooth(low, high, hollow)
    return life


def compose(layout, sources):
    """Bake a shared height surface, linear colour field, and separate gameplay control maps."""
    validate(layout)
    pixel = layout['pixel_size']
    columns, rows = [round(size / pixel) + 1 for size in layout['size']]
    x = layout['corner'][0] + np.arange(columns, dtype=np.float32)[None, :] * pixel
    heights = np.zeros((rows, columns), np.float32)
    colour = np.zeros((rows, columns, 3), np.float32)
    region = np.ones((rows, columns), np.float32)
    life = np.zeros((rows, columns), np.float32)
    dominance = np.zeros((rows, columns), np.float32)
    coverage = np.zeros((rows, columns), np.float32)
    living = {piece['name']: life_of(piece, height) for piece, height, _, _ in sources}
    for start in range(0, rows, 64):
        end = min(start + 64, rows)
        z = layout['corner'][1] + np.arange(start, end, dtype=np.float32)[:, None] * pixel
        shape = (end - start, columns)
        total, highest = np.zeros(shape, np.float32), np.zeros(shape, np.float32)
        height_sum, region_sum, life_sum = [np.zeros(shape, np.float32) for _ in range(3)]
        colour_sum = np.zeros((*shape, 3), np.float32)
        for piece, height, tint, mask in sources:
            u, v = coordinates(piece, x, z)
            weight = weight_of(piece, u, v, mask, extend=bool(layout.get('landmass')))
            if not np.any(weight):
                continue
            total += weight
            np.maximum(highest, weight, out=highest)
            lifted = ((sample(height, u, v) - piece['height_zero'])
                      * piece['height_scale'] + piece['height_offset'])
            height_sum += lifted * weight
            region_sum += piece['region'] * weight
            life_sum += sample(living[piece['name']], u, v) * weight
            for channel in range(3):
                colour_sum[:, :, channel] += sample(tint[:, :, channel], u, v) * weight
        divisor = np.where(total > 0, total, 1)
        coast = np.ones_like(total) if layout.get('landmass') \
            else smooth(0, layout['shore_weight'], total)
        heights[start:end] = layout['seabed'] * (1 - coast) + height_sum / divisor * coast
        colour[start:end] = colour_sum / divisor[:, :, None]
        region[start:end] = np.where(total > 0, region_sum / divisor, 1)
        life[start:end] = life_sum / divisor * coast
        dominance[start:end] = highest / divisor
        coverage[start:end] = (total > 0) if layout.get('landmass') else coast
    if layout.get('landmass'):
        heights, colour, region, life, coverage = continent_surface(
            layout, heights, colour, region, life, coverage)
    seam = (1 - dominance) * coverage
    radius = layout.get('seam_smoothing', 0) / pixel
    if radius > 0:
        softened = gaussian_filter(heights, radius)
        heights += (softened - heights) * seam
    plaza = layout.get('plaza')
    if plaza:
        z = layout['corner'][1] + np.arange(rows, dtype=np.float32)[:, None] * pixel
        distance = np.hypot(x - plaza['centre'][0], z - plaza['centre'][1])
        keep = smooth(plaza['radius'], plaza['radius'] + plaza['blend'], distance)
        heights = heights * keep + plaza['height'] * (1 - keep)
    heights, colour, beach, damp = coastal_sand(layout, heights, colour, region, sources)
    dz, dx = np.gradient(heights, pixel)
    slope = np.degrees(np.arctan(np.hypot(dx, dz)))
    rock = smooth(24, 48, slope)
    life *= 1 - smooth(28, 48, slope)
    life *= smooth(layout['sea_level'] + 1, layout['sea_level'] + 5, heights)
    life *= 1 - beach
    ground = np.stack([rock, damp, life, region], axis=-1)
    return np.ascontiguousarray(heights, dtype=np.float32), colour, ground, coverage, dominance


def smooth_curve(points, step=4, closed=False):
    """Sample a curve by chord distance, retaining authored points and a smooth closed seam."""
    points = np.asarray(points, np.float64)
    if closed:
        points = np.vstack([points, points[0]])
    lengths = np.linalg.norm(np.diff(points, axis=0), axis=1)
    if np.any(lengths < 0.001):
        raise ValueError('Curve control points must be distinct')
    distance = np.r_[0, np.cumsum(lengths)]
    spline = CubicSpline(distance, points, bc_type='periodic' if closed else 'natural')
    return spline(np.linspace(0, distance[-1], math.ceil(distance[-1] / step) + 1))


def outline_distance(layout, points, shape):
    """Measure signed distance from an editable curved outline in world metres."""
    curve = smooth_curve(points, closed=True)
    pixels = (curve - np.asarray(layout['corner'])) / layout['pixel_size']
    image = Image.new('1', (shape[1], shape[0]))
    ImageDraw.Draw(image).polygon([tuple(point) for point in pixels], fill=1)
    inside = np.asarray(image, dtype=bool)
    distance = (distance_transform_edt(inside) - distance_transform_edt(~inside))
    return gaussian_filter(distance.astype(np.float32), 2 / layout['pixel_size']) \
        * layout['pixel_size']


def continent_surface(layout, heights, colour, region, life, support):
    """Give the sources one organic coastline and extrapolate only uncovered connecting land."""
    missing = support == 0
    if np.any(missing):
        distance, indices = distance_transform_edt(missing, return_indices=True)
        nearest = tuple(indices)
        reach = smooth(0, 64 / layout['pixel_size'], distance).astype(np.float32)
        for field in [heights, region, life]:
            field[missing] = field[nearest][missing]
            blurred = gaussian_filter(field, 32 / layout['pixel_size'])
            field += (blurred - field) * reach
        for channel in range(3):
            field = colour[:, :, channel]
            field[missing] = field[nearest][missing]
            field += (gaussian_filter(field, 32 / layout['pixel_size']) - field) * reach
    definition = layout['landmass']
    distance = outline_distance(layout, definition['outline'], heights.shape)
    coverage = smooth(0, definition['shore_blend'], distance)
    above = layout['sea_level'] + (np.maximum(heights, layout['sea_level'] + 4)
                                   - layout['sea_level']) * coverage
    below = layout['sea_level'] + (layout['seabed'] - layout['sea_level']) \
        * smooth(0, definition['shelf'], -distance)
    heights = np.where(distance > 0, above, below).astype(np.float32)
    life *= coverage
    return heights, colour, region, life, coverage


def coastal_sand(layout, heights, colour, region, sources):
    """Shape gentle southern beaches and tint sampled desert colour to warm coastal sand."""
    coast = layout.get('coastal_sand')
    if not coast:
        empty = np.zeros_like(heights)
        return heights, colour, empty, empty
    land = heights > layout['sea_level']
    distance = (distance_transform_edt(land) - distance_transform_edt(~land)).astype(np.float32)
    distance *= layout['pixel_size']
    eligible = 1 - smooth(coast['regions_below'], coast['regions_below'] + coast['region_blend'],
                          region)
    x = layout['corner'][0] + np.arange(heights.shape[1], dtype=np.float32)[None, :] \
        * layout['pixel_size']
    z = layout['corner'][1] + np.arange(heights.shape[0], dtype=np.float32)[:, None] \
        * layout['pixel_size']
    wander = (np.sin(z / 128 + np.sin(x / 256)) * 0.6 + np.sin(x / 96 - z / 224) * 0.4)
    width = coast['width'] * (1 + coast.get('variation', 0) * wander)
    beach = eligible * (1 - smooth(width, width + coast['blend'], distance))
    beach *= smooth(-coast['shelf'] * 2, -coast['shelf'], distance)
    ramp = layout['sea_level'] + distance * coast['rise'] / width
    heights = heights * (1 - beach) + ramp * beach
    row, column = np.nonzero(beach > 0)
    u = np.mod((layout['corner'][0] + column * layout['pixel_size']) / coast['texture_size'], 1)
    v = np.mod((layout['corner'][1] + row * layout['pixel_size']) / coast['texture_size'], 1)
    texture = next(tint for piece, _, tint, _ in sources if piece['name'] == coast['texture'])
    tint = to_linear(np.array(coast['tint_srgb'], np.float32))
    for channel in range(3):
        sand = sample(texture[:, :, channel], u, v) * tint[channel]
        colour[row, column, channel] = (colour[row, column, channel] * (1 - beach[row, column])
                                        + sand * beach[row, column])
    damp = beach * (1 - smooth(0, 8, distance))
    return heights, colour, beach, damp


def write_outputs(layout, result, output, hashes, sources, source=None):
    """Write absolute float heights, colour, controls, an aerial sheet, and build provenance."""
    output.mkdir(parents=True, exist_ok=True)
    heights, colour, ground, _, _ = result
    with OpenEXR.File({'compression': OpenEXR.ZIP_COMPRESSION}, {'Y': heights}) as image:
        image.write(str(output / 'height.exr'))
    encoded = np.uint8(np.rint(to_srgb(colour) * 255))
    Image.fromarray(encoded).save(output / 'colour.png')
    Image.fromarray(np.uint8(np.rint(np.clip(ground, 0, 1) * 255))).save(
        output / 'ground.png')
    dz, dx = np.gradient(heights, layout['pixel_size'])
    light = np.clip((1 + dx * -0.6 + dz * -0.4) / np.sqrt(1 + dx * dx + dz * dz), 0.2, 1)
    aerial = to_srgb(colour * (0.5 + light[:, :, None] * 0.5))
    water = heights < layout['sea_level']
    aerial[water] = np.array([0.055, 0.09, 0.12])
    sheet = Image.fromarray(np.uint8(np.rint(aerial * 255)))
    map_image = sheet.copy()
    map_image.thumbnail((1536, 1536), Image.Resampling.LANCZOS)
    map_image.save(output / 'map.png')
    report = {
        'version': 1, 'layout_sha256': hashlib.sha256(
            json.dumps(layout, sort_keys=True).encode()).hexdigest(),
        'sources': hashes, 'samples': [heights.shape[1], heights.shape[0]],
        'pixel_size': layout['pixel_size'], 'corner': layout['corner'],
        'height_range': [float(heights.min()), float(heights.max())],
        'land_samples': int(np.count_nonzero(~water)),
        'source_spacing': {piece['name']: [piece['size'][0] / (height.shape[1] - 1),
                                          piece['size'][1] / (height.shape[0] - 1)]
                           for piece, height, _, _ in sources},
    }
    (output / 'build.json').write_text(json.dumps(report, indent=2) + '\n')
    write_scene(layout, output)
    if source and (source / 'desert_texture_Out.png').exists():
        shutil.copyfile(source / 'desert_texture_Out.png', output / 'desert.png')
    print(f'Baked {heights.shape[1]} x {heights.shape[0]} at {layout["pixel_size"]} m: '
          f'{heights.min():.2f} to {heights.max():.2f} m into {output}')


def write_scene(layout, output):
    """Keep the Godot terrain's transform and sampling settings registered to the bake."""
    try:
        relative = output.resolve().relative_to(ROOT.parents[2])
    except ValueError:
        return
    middle = [layout['corner'][axis] + layout['size'][axis] / 2 for axis in range(2)]
    path = 'res://' + relative.as_posix()
    scene = f'''[gd_scene format=3]

[ext_resource type="PackedScene" path="res://world/terrain/terrain.tscn" id="1_terrain"]
[ext_resource type="Texture2D" path="{path}/height.exr" id="2_height"]
[ext_resource type="Texture2D" path="{path}/ground.png" id="3_ground"]
[ext_resource type="Texture2D" path="{path}/colour.png" id="4_colour"]

[node name="Terrain" instance=ExtResource("1_terrain")]
position = Vector3({middle[0]}, 0, {middle[1]})
heightmap = ExtResource("2_height")
pixel_size = {layout['pixel_size']}
ground_map = ExtResource("3_ground")
colour_map = ExtResource("4_colour")
'''
    for piece in layout['pieces']:
        x, z = piece['centre'][0] - middle[0], piece['centre'][1] - middle[1]
        scene += f'''
[node name="{piece['name'].capitalize()}" type="Marker3D" parent="."]
position = Vector3({x}, 0, {z})
'''
    (output / 'terrain.tscn').write_text(scene)


def main():
    """Build from a saved layout and an explicit folder of independent source exports."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--layout', type=Path, default=ROOT / 'layout.json')
    parser.add_argument('--source', type=Path, default=ROOT / 'source')
    parser.add_argument('--output', type=Path, default=ROOT.parent / 'maps')
    args = parser.parse_args()
    layout = json.loads(args.layout.read_text())
    validate(layout)
    sources, hashes = load_sources(layout, args.source)
    result = compose(layout, sources)
    write_outputs(layout, result, args.output, hashes, sources, args.source)


if __name__ == '__main__':
    main()
