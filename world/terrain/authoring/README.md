# Gaea terrain composition

This assembly is the playable overworld's terrain. Run the game or `world/overworld.tscn`:
the Tower stands at the centre of the white desert, with the existing sea, surf, reflections,
shore sounds, footprints, grass and streamed placeholder trees. There are no inland lakes or
rivers. The old pools, river courses, volcanic overlay and rock formations have been removed from
the repository. Enemy groups and pickups retain their existing placements around the Tower;
the larger continent's routes and encounter distribution can be authored separately.

Inspect the actual overworld with the editor camera or `tests/look.sh`. The separate preview
scene has been removed. H or Sony Square summons and dismisses the entire party's spectral
travel horses, giving every party member 2.25× speed outside the Tower.

## Sources and layout

`source/` archives the seven independent 1024 × 1024 height/colour exports, their additional
erosion outputs, and the Gaea graph supplied on October 17, 2026. Its `.gdignore` keeps those
authoring files out of Godot's imports and resource exports. `combination_draft_Out.exr` is
deliberately excluded. The graph is retained for authoring provenance and is never evaluated by
the game or the baker.

`layout.json` is the editable composition. The current placement is provisional: desert north,
valley through the middle, mountain west, ridge east, cliffs on the mountain's seaward side,
and hills leading into forest south. The canvas is 4608 × 10240 m, with the land stretched out by
placing square source footprints north–south. The valley is rotated 90° so its low channel follows
that axis. The cliff is also rotated 90° so its upper shelf faces inland and its foot faces west.
The hills sit northeast of the forest, rotated in opposite directions and broadly overlapping;
the ridge and cliff reach into their northern slopes.
The desert's centre is world origin, preserving the Tower and its arrival coordinates. The map
has twice the previous assembly's horizontal scale and elevation relief. Its 2 m output spacing
is finer than every source's transformed native spacing; finer sampling would interpolate them.
No transform or height from the combination draft is used.

Each piece has:

- `centre`, `size`: its footprint in world metres, X east, Z south; image tops are north.
- `rotation`: degrees clockwise on the map. Height and colour receive the same transform.
- `height_scale`, `height_zero`, `height_offset`: metres = (export value − zero) × scale + offset.
  The original export ranges are retained; each image is never independently normalized.
- `edge_blend`, `shape`, `edge_warp`: an irregular rounded coverage mask and its feather width.
  A value of 0.4 feathers the outer 40% of the footprint radius. Every square source edge fades
  fully to zero, even when the footprint is warped.
- Optional `mask`: a grayscale image path relative to the source folder, multiplied into that
  piece's coverage. The mask may have a different resolution; it receives the same transform.
- Optional `fades`: directional world-space coverage fades (`axis`: `x` or `z`, `from`, `to`).
  Coverage is full before `from`, zero past `to`, and smooth between them; reversed ranges work
  in the opposite direction. These protect the mountain core from the cliff overlay and stop
  the mountain/ridge from filling the canyon floor. `warp` bends that transition in metres
  rather than leaving its boundary as a straight line.
- `region`, `life`: provisional gameplay controls, separate from the imported colours. The
  current game understands desert 1, mountains 0.5 and forest 0. These remain compatible with
  its existing scatter and grass systems. Steep ground suppresses life and receives a rock mask.

The height and colour fields use normalized overlap weights. Colours are decoded from sRGB before
sampling and blending, then encoded for the shader's `source_color` sampler. `seam_smoothing`
softens heights only where multiple pieces overlap, in metres; exclusive interiors keep their
source samples. Shore coverage lowers the outside into the seabed. The plaza holds a flat inner
radius at its authored elevation and transitions to the source terrain outside it.

`landmass.outline` supplies the continent's overall coast as a closed, smooth curve through world
coordinates. This separates the shape of the island from the square export boundaries. Its
`shore_blend` and `shelf` set the inland and underwater transition distances. Source-free gaps
borrow the nearest source data and blend that extension; source-covered interiors retain their
own detail. The outline and source placement should still agree broadly: extrapolation connects
and shapes the land but cannot invent new erosion detail.

This is feathered composition with local smoothing, not a drainage or terrain-path solver. The
source shapes can still require a different rotation, elevation offset, mask or hand-shaped
transition. The extra erosion masks are preserved for subsequent material/vegetation work; flow
maps are not interpreted as present-day water or wet ground.

`coastal_sand` shapes sandy shorelines in the southern regions. Its signed distance from the
actual sea boundary creates a gentle beach and underwater shelf without moving the waterline.
It samples the desert colour in world space and multiplies it by `tint_srgb` in linear light,
giving the hills and forest golden sand. The band suppresses grass and marks the wet strip as
damp; its width, blend, shelf depth, elevation rise and colour tint are editable in the layout.
`variation` changes the beach's width along the shore to avoid a uniform band around the island.

## Rebuilding

Authoring dependencies are isolated from the game. No Python packages are needed to play or export
the baked scene.

```sh
python3 -m venv /tmp/bsws-terrain-env
/tmp/bsws-terrain-env/bin/pip install -r world/terrain/authoring/requirements.txt
/tmp/bsws-terrain-env/bin/python world/terrain/authoring/bake.py
GODOT="/Users/grupotaak/Downloads/Jogos/Godot.app/Contents/MacOS/Godot"
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . res://world/terrain/bake_moon_shade.tscn
"$GODOT" --headless --path . --import
```

`--layout`, `--source` and `--output` accept alternate paths. For example, a new export folder can
be read directly with `--source "/Users/grupotaak/Downloads/Overworld Terrain"`. Archive updated
source files alongside the bake when keeping a new revision.

The default output is `world/terrain/maps/`:

- `height.exr`: 2305 × 5121 float32 samples in metres, covering 4608 × 10240 m at 2 m spacing.
- `colour.png`: registered sRGB base colour, replacing the procedural albedo while retaining
  heightmap normals, roughness, footprints, lighting and shore interactions. No procedural
  sand/rock/soil/ripple layers recolour the Gaea texture.
- `ground.png`: data, not colour; rock/red, damp/green, life/blue, region/alpha. Southern sand
  beaches receive a damp strip and exclude grass. This is a provisional generated control map.
- `terrain.tscn`: the terrain's transform, image references and pixel size, generated from the
  layout. Instance this scene rather than duplicating those settings by hand.
- `map.png`: the registered aerial sheet used by the pause map.
- `build.json`: source hashes, layout hash, native source spacing and output height range.
- `moon_shade.png`: the playable world's moon shadows, rebuilt by the separate Godot bake above.
  Both the terrain and Tower cast into it; its registration follows the actual sample spacing.

The pause map uses `map.png` with the composition's rectangular bounds. If those bounds change,
update `WorldMap.sheet_size` and `sheet_middle` in `interface/world/map.gd` with them. The existing
grass fields and scatter use the generated region/life/rock/damp controls. Rocky pieces use
`life_patches` to keep golden grass sparse and tied to exported erosion hollows. Forest trees
occur only toward forest regions, leaving the rolling hills open. A persistent canopy keeps
the grass visible to the horizon while nearby blades supply detail. Trees are
drawn from their actual meshes in 128 m chunks with imported LODs, blending into eight-view
captures over 128–256 m. The larger world's shader uniform capacity is 262144 slots.

Tree captures live in `world/terrain/tree_lods/`. They preserve each original mesh's colour,
alpha-cut silhouette and object normals over eight azimuths. To regenerate them after changing
tree models or tints, run `Godot --path . --script res://world/terrain/authoring/bake_trees.gd`
windowed with `BSWS_USER_ROOT` set to a scratch directory, then import. These are derived from
the existing CC0 models; no hand-drawn substitute is used.

Keep the checked-in `.import` sidecars. Heights use uncompressed float import with HDR-as-sRGB
disabled and no imported mipmaps; the renderer creates its own mip chain. Control maps are
lossless, with mipmaps and alpha-border correction disabled. Colour uses lossless import and
mipmaps. The separate color sampler handles sRGB decoding; data maps are sampled as linear data.

The baker rejects an output grid coarser than any transformed source's native spacing. Increase
the footprint or decrease `pixel_size` when bringing in finer exports; `allow_downsample: true`
explicitly permits deliberate reduction. A finer output grid interpolates existing data and does
not manufacture erosion detail.

## Verification

```sh
/tmp/bsws-terrain-env/bin/python tests/terrain_bake_test.py
tests/run.sh terrain landscape foliage riding world tower menus
SHOT_LIST='canyon@120,80,2872@0,0,2752' tests/look.sh
```

The Python checks cover blend continuity, source-interior preservation, rotation registration,
linear-light colour, boundary tapering, the plaza, precision, invalid inputs and repeatability.
The terrain probe checks collision, registration, colour replacement, the Gaea fallback,
canyon and coast. The landscape probe exercises the actual overworld, Tower, sea, shore field,
reflected sky, shadows, map coordinates, sparse golden canyon growth, open hills and forest
coverage. The riding, world and Tower probes run on this continent. There is no separate
preview or legacy procedural fixture; `tests/look.sh` captures the actual overworld.
