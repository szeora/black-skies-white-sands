# Black Skies White Sands — Terrain

The playable overworld uses the seven separate Gaea exports across a 4.608 × 10.240 km map.
The desert and Tower are north, the canyon runs north–south between mountain and ridge, the
cliff joins the mountain's coast, and the hills meet the forest diagonally to the south. There
are no placed inland lakes or rivers. Open `world/overworld.tscn` to inspect or play it.

## Files and rebuilding

`world/terrain/authoring/` holds the source archive, `source.terrain`, layout, Python baker and
its requirements. Godot ignores this folder. The source graph is an authoring document; the
baker reads the separate height and colour exports, never the draft combined map.
`world/terrain/maps/` holds the generated scene, height, colour, controls, map sheet, provenance and moon shadows. The old procedural map, generator, preview, lava, inland-water
placements and rock-formation layouts have been removed.

Follow `world/terrain/authoring/README.md` for installation and rebuilding. In brief:

```sh
python3 -m venv /tmp/bsws-terrain-env
/tmp/bsws-terrain-env/bin/pip install -r world/terrain/authoring/requirements.txt
/tmp/bsws-terrain-env/bin/python world/terrain/authoring/bake.py
```

Then run Godot's import and `world/terrain/bake_moon_shade.tscn` with the headless engine,
using `BSWS_USER_ROOT` pointed to an empty scratch directory for test data. Import once more
after baking shadows. Rebuild shadows whenever heights, the Tower or moon direction change.
Keep generated `.import` sidecars: height and control data must never acquire lossy colour
compression or sRGB height conversion.

## Composing independent squares

Edit `world/terrain/authoring/layout.json`. Each piece has a footprint, centre, rotation, height range,
height offset and edge feather. Height and colour use identical transforms. Independent
curved masks and directional fades join them; the continent outline gives the coast its shape
without exposing the source squares. Source interiors retain their heights, and overlap
smoothing is local to the seams. The Tower plaza stays flat at zero. Add another separately
exported terrain as another piece; it need not share edge samples with an existing one.

The output is 2305 × 5121 float samples at 2 m spacing. The baker refuses accidental source
downsampling; a smaller `pixel_size` interpolates existing detail without manufacturing new
erosion features. Increasing a source's footprint stretches its existing pixels. Higher Gaea
exports can replace the source files later without replacing the runtime systems.

The height image uses metres, top north (Godot −Z), right east (+X). Width and height can differ.
W × H samples span (W − 1) × (H − 1) × `pixel_size` metres. The node is centred at (0, 0, 3072),
so this map covers (−2304, −2048) to (2304, 8192). The Tower is at world origin. Generic Terrain
also supports normalized exports through `height_scale` and `height_offset`.

## Colour and growth

`world/terrain/maps/colour.png` is the assembled Gaea colour, blended in linear light. The terrain shader
uses that colour directly. It adds lighting, heightmap normals, footprints, wet marks and sea
swash effects; it adds no procedural sand ripples, soil/rock layers, brush recolouring or grain.
Standalone flat battle ground uses `world/terrain/maps/desert.png`, the unchanged Gaea desert colour export.
Southern sand beaches sample the desert texture with the requested golden tint.

`world/terrain/maps/ground.png` is separate behavioural data:

| Channel | Meaning |
| --- | --- |
| Red | Rock: footing and placement |
| Green | Dampness |
| Blue | Life: grass and vegetation suitability |
| Alpha | Region: desert 1, canyon/mountains about 0.5, hills 0.2, forest 0 |

Rocky pieces use low life with optional `life_patches` following their exported erosion
hollows. These produce sparse golden grass and occasional canyon pines. Hills use the existing
green grass and remain open. Forest tree resources accept only the low end of the region
range, with a soft boundary, so trees begin toward the forest. Control painting can change
vegetation or footing without recolouring Gaea's ground.

## Shared world systems

Rendering, collision, sea and battles read the same height data. The existing sea preserves
night-sky and moon reflections, shore waves, foam, sounds, spray, ripples and wet beaches.
The protected Tower field keeps its blue grass; hills and forest use Meadow; rocky patches use
DryGrass. Each field also draws a low-detail terrain canopy out to the horizon, with the same
colours and controls, so nearby blades blend into existing grass coverage. Trees keep their
actual mesh LODs and eight-view captures resident, blending over 128–256 m; nearby streaming handles
collision and shadow proxies. Shrubs and other small plant clutter are removed. Reusable
water, vegetation, grass and rock materials remain available for other scenes.

A heightmap cannot form overhangs or caves, and the imported cliffs are not automatically
walkable. Author routes where needed, or place a mesh for a vertical face. Two-metre samples
and the original Gaea texture resolution are real limits; removing procedural overlays exposes
the exported detail as it is.

H or Sony Square summons or dismisses spectral horses for the whole party. Every rider gets a
2.25× gait multiplier; normal running, slope and water modifiers still apply. A mount dashes
the way it faces and jumps a second time in the air, each for a charge of its rider's Energy
(ARCHITECTURE.md §15). The Tower approach
automatically dismisses horses before its steps. Combat Mounted Traits retain their separate
battle behaviour.

## Verification

```sh
/tmp/bsws-terrain-env/bin/python tests/terrain_bake_test.py
tests/run.sh terrain landscape foliage riding world tower
SHOT_HUD=0 SHOT_LIST='canyon@120,80,2872@0,0,2752' tests/look.sh
tests/look.sh riding
tests/look.sh foliage
```

The first command checks composition and data preservation. The probes run the actual world,
its registration, sea, vegetation, shadows, mounts and Tower. Windowed captures are needed for
shader appearance, GPU footprints and animation transitions. Test runners isolate all saves
and settings in scratch directories.
