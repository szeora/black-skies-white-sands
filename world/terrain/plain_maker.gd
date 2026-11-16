class_name PlainMaker
extends SceneTree

# Writes the terrain's maps from the placeholder world's layout (`world/layout.tres`,
# WorldLayout): a flat plane at height 0 with the sea all round it, its biomes painted on.
# It writes, under `world/terrain/maps/`:
#
#   height.exr    the ground's height in metres, one float a sample
#   ground.png    what the ground map holds (rock red, damp green, life blue, region alpha)
#   colour.png    the ground's colour seen from above, sRGB
#   map.png       the pause map's sheet: that colour, the sea darkened by its depth
#   terrain.tscn  the terrain placed so its middle is the layout's, with a marker at the middle
#                 of every biome, named for it
#
# Run it after changing the layout, then import the project and bake the moon's shade:
#
#   Godot --headless --path . --script res://world/terrain/plain_maker.gd
#   Godot --headless --path . --import
#   Godot --headless --path . res://world/terrain/bake_moon_shade.tscn
#   Godot --headless --path . --import
#
# It is generated, as the interface's skin is, and is a placeholder of mine until Roberto's own
# terrain takes its place, which is a drop-in of these same files.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LAYOUT: String = "res://world/layout.tres"
const MAPS: String = "res://world/terrain/maps/"
const SCENE: String = "res://world/terrain/terrain.tscn"
const SWING_GRAIN: float = 0.008
const SEED: int = 4111
const WET_FROM: float = 0.6
const SAND_OVER: float = 0.35
const SEA_TINT: Color = Color(0.18, 0.2, 0.3)
const SEA_DARKEST: float = 0.75

# =================================================================================================
# HOOKS
# =================================================================================================

# Writes every map and quits.
func _init() -> void:
	var layout: WorldLayout = load(LAYOUT) as WorldLayout
	if layout == null or layout.biomes.is_empty():
		push_error("PlainMaker: no layout with biomes at %s" % LAYOUT)
		quit(1)
		return
	var count: Vector2i = layout.samples()
	var heights: Image = Image.create_empty(count.x, count.y, false, Image.FORMAT_RF)
	var ground: Image = Image.create_empty(count.x, count.y, false, Image.FORMAT_RGBA8)
	var colour: Image = Image.create_empty(count.x, count.y, false, Image.FORMAT_RGB8)
	var sheet: Image = Image.create_empty(count.x, count.y, false, Image.FORMAT_RGB8)
	var swing: FastNoiseLite = FastNoiseLite.new()
	swing.seed = SEED
	swing.frequency = SWING_GRAIN
	swing.fractal_octaves = 3
	var corner: Vector2 = layout.canvas().position
	for row: int in range(count.y):
		for column: int in range(count.x):
			var at: Vector2 = corner + Vector2(column, row) * layout.pixel_size
			var high: float = layout.height_at(at)
			var stirred: float = swing.get_noise_2dv(at)
			heights.set_pixel(column, row, Color(high, 0.0, 0.0))
			ground.set_pixel(column, row, _laid(layout, at, stirred))
			var seen: Color = _colour(layout, at, stirred)
			colour.set_pixel(column, row, seen)
			sheet.set_pixel(column, row, _charted(layout, seen, high))
	_save_exr(heights, "height.exr")
	_save_png(ground, "ground.png")
	_save_png(colour, "colour.png")
	_save_png(sheet, "map.png")
	_write_scene(layout)
	print("PlainMaker: %d x %d samples, %s m, %d biomes" % [count.x, count.y,
			layout.canvas().size, layout.biomes.size()])
	quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# What the ground map holds at a point: its biome's, on the plane; past the rim the beach and
# the seabed, damp toward the water, lifeless, keeping the region of the biome beside them so
# the music does not change at the shore.
func _laid(layout: WorldLayout, at: Vector2, stirred: float) -> Color:
	var biome: WorldBiome = layout.biome_at(layout.on_plane(at))
	var region: float = biome.region if biome != null else 1.0
	var out: float = layout.past_rim(at)
	if out > 0.0:
		return Color(0.0, smoothstep(layout.shore * WET_FROM, layout.shore, out), 0.0, region)
	if biome == null:
		return Color(0.0, 0.0, 0.0, region)
	return Color(biome.rock, biome.damp, clampf(biome.life + biome.life_swing * stirred, 0.0,
			1.0), region)

# The ground's colour at a point, sRGB: its biome's, stirred a little; past the rim, sand
# into the beach's and down into the deep.
func _colour(layout: WorldLayout, at: Vector2, stirred: float) -> Color:
	var biome: WorldBiome = layout.biome_at(layout.on_plane(at))
	var own: Color = biome.colour if biome != null else layout.beach
	var swing: float = biome.colour_swing if biome != null else 0.0
	own = own * (1.0 + swing * stirred)
	own.a = 1.0
	var out: float = layout.past_rim(at)
	if out <= 0.0:
		return own.clamp()
	var sand: Color = own.lerp(layout.beach, smoothstep(0.0, layout.shore * SAND_OVER, out))
	return sand.lerp(layout.deep, smoothstep(layout.shore, layout.shore + layout.shelf,
			out)).clamp()

# A sample of the pause map's sheet: the ground's colour, and under the sea that colour sunk
# toward the sea's own the deeper the water.
func _charted(layout: WorldLayout, seen: Color, high: float) -> Color:
	if high >= layout.sea_level:
		return seen
	var deep: float = clampf((layout.sea_level - high) / (layout.sea_level - layout.seabed),
			0.0, 1.0)
	return seen.lerp(SEA_TINT, lerpf(0.4, SEA_DARKEST, deep))

# Writes the terrain's scene: the terrain placed so its middle is the canvas's, reading the
# maps, with a marker at the middle of every biome named for it.
func _write_scene(layout: WorldLayout) -> void:
	var middle: Vector2 = layout.canvas().get_center()
	var lines: PackedStringArray = PackedStringArray([
		'[gd_scene format=3]', '',
		'[ext_resource type="PackedScene" path="%s" id="1_terrain"]' % SCENE,
		'[ext_resource type="Texture2D" path="%sheight.exr" id="2_height"]' % MAPS,
		'[ext_resource type="Texture2D" path="%sground.png" id="3_ground"]' % MAPS,
		'[ext_resource type="Texture2D" path="%scolour.png" id="4_colour"]' % MAPS, '',
		'[node name="Terrain" instance=ExtResource("1_terrain")]',
		'position = Vector3(%s, 0, %s)' % [_number(middle.x), _number(middle.y)],
		'heightmap = ExtResource("2_height")',
		'pixel_size = %s' % _number(layout.pixel_size),
		'ground_map = ExtResource("3_ground")',
		'colour_map = ExtResource("4_colour")'])
	for biome: WorldBiome in layout.biomes:
		var at: Vector2 = biome.area.get_center() - middle
		lines.append('')
		lines.append('[node name="%s" type="Marker3D" parent="."]'
				% biome.display_name.to_pascal_case())
		lines.append('position = Vector3(%s, 0, %s)' % [_number(at.x), _number(at.y)])
	var file: FileAccess = FileAccess.open(MAPS + "terrain.tscn", FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	pass

# A number as a scene file writes it: a whole number with a point.
func _number(value: float) -> String:
	return str(value) if not is_equal_approx(value, roundf(value)) else "%.1f" % value

# Writes a picture as a PNG under the maps.
func _save_png(picture: Image, called: String) -> void:
	var error: Error = picture.save_png(ProjectSettings.globalize_path(MAPS + called))
	print("PlainMaker wrote %s: %s" % [called, error_string(error)])
	pass

# Writes the heights as a one-channel float EXR under the maps.
func _save_exr(picture: Image, called: String) -> void:
	var error: Error = picture.save_exr(ProjectSettings.globalize_path(MAPS + called), true)
	print("PlainMaker wrote %s: %s" % [called, error_string(error)])
	pass
