# Terrain authoring

## The placeholder world

The playable world is a placeholder of the developer's (Roberto, November 2026: "a rectangular
plane of half the size of what we have now as terrain", the biomes on it, mountains and
buildings made of blocks; "it will be a placeholder blocky world for simulation purposes"). It
replaces the composition of seven Gaea exports that stood here until then, whose sources, baker
and layout are in the repository's history (the commit before `[Effects] A Flat World`).

The terrain is a flat plane at height 0, 1 km wide and 2 km long, with the sea all round it. It
is laid out in `world/layout.tres` (`WorldLayout`, `world/world_layout.gd`): the plane's
rectangle, the sea's levels and margin, and the biomes painted on it in order (`WorldBiome`,
`world/world_biome.gd`), each a rectangle with what the ground map holds there and its colour:

| Biome | Where (X east, Z south, metres) | Region | Life | What grows |
| --- | --- | --- | --- | --- |
| Desert | -500 to 500, -400 to 400 | 1 | 0 | The Tower's blue grass, around the Tower |
| Canyon | -500 to 500, 400 to 700 | 0.5 | 0.6 | Golden grass, a few canyon pines |
| Hills | -500 to 60, 700 to 1600 | 0.25 | 0.72 | Green grass, no trees |
| Forest | 60 to 500, 700 to 1600 | 0 | 0.66 ± 0.14 | Green grass and the forest's trees |
| City | -480 to -260, 1250 to 1470 | 0.25 | 0, rock 0.6 | Nothing: its floor is stone, and sounds so |

What grows where follows from the region and life the grass fields and the scatter already read
(`GrassField.regions`, `ScatterKind.regions` and `life`); nothing about the biomes is written
into the code. Mountains, mesas and buildings are blocks standing on the plane, not terrain.

`world/terrain/plain_maker.gd` reads the layout and writes the terrain's maps under
`world/terrain/maps/`:

- `height.exr`: the ground's height, one float a sample, in metres (2 m apart).
- `ground.png`: data, not colour: rock red, damp green, life blue, region alpha.
- `colour.png`: the ground's colour seen from above, sRGB.
- `map.png`: the pause map's sheet, that colour with the sea darkened by its depth. The map lays
  it over `WorldLayout.canvas()`, so it follows the layout by itself.
- `terrain.tscn`: the terrain placed at the canvas's middle, with a marker at the middle of every
  biome, named for it (the probes find the forest's coast by the `Forest` marker).

`moon_shade.png` is baked after them by `world/terrain/bake_moon_shade.tscn`, from the heights
and the Tower.

## Rebuilding

```sh
"$GODOT" --headless --path . --script res://world/terrain/plain_maker.gd
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . res://world/terrain/bake_moon_shade.tscn
"$GODOT" --headless --path . --import
```

Keep the checked-in `.import` sidecars. Heights use uncompressed float import with HDR-as-sRGB
disabled and no imported mipmaps; control maps are lossless with mipmaps and alpha-border
correction disabled; colour uses lossless import with mipmaps.

Roberto's own terrain, when there is one, replaces these files as a drop-in: the same names and
meanings, the terrain scene placed at the middle of what the maps cover.

## Tree captures

Tree captures live in `world/terrain/tree_lods/`. They preserve each original mesh's colour,
alpha-cut silhouette and object normals over eight azimuths. To regenerate them after changing
tree models or tints, run `Godot --path . --script res://world/terrain/authoring/bake_trees.gd`
windowed with `BSWS_USER_ROOT` set to a scratch directory, then import. These are derived from
the existing CC0 models; no hand-drawn substitute is used. This folder holds a `.gdignore`, so
nothing in it is imported or scanned by the editor.
