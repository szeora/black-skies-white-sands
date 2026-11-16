# Black Skies White Sands — Terrain

The playable world is a flat placeholder plane (Roberto, November 2026: "a rectangular plane of
half the size of what we have now as terrain", with blocks for mountains and buildings, "a
placeholder blocky world for simulation purposes"). It is 1 km wide and 2 km long at height 0,
with the sea all round it: the white desert and the Tower to the north, the golden canyon south
of them, then the green hills to the west, with the city in their south-west corner, and the
forest to the east. It replaced the composition of seven Gaea exports (4.6 by 10.2 km), whose
sources, baker, layout and test are in the repository's history.

## The layout and the maker

`world/layout.tres` (`WorldLayout`) is the source: the plane's rectangle, the sea's levels, the
shore and shelf past the rim, the margin of sea mapped round it, the samples' spacing, and the
biomes painted in order (`WorldBiome`: an area, the ground map's region, life, rock and damp
there, a colour, and how much a slow noise stirs the life and the colour). Move or resize a
biome in the inspector, then rebuild:

```sh
"$GODOT" --headless --path . --script res://world/terrain/plain_maker.gd
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . res://world/terrain/bake_moon_shade.tscn
"$GODOT" --headless --path . --import
```

The maker writes `height.exr`, `ground.png`, `colour.png`, `map.png` and `terrain.tscn` under
`world/terrain/maps/` (`world/terrain/authoring/README.md` says what each holds); the moon's
shade is baked after them. Keep the `.import` sidecars: heights and controls must never take a
lossy or sRGB import.

## Colour and growth

`ground.png` is behaviour, not colour:

| Channel | Meaning |
| --- | --- |
| Red | Rock: footing and placement |
| Green | Dampness |
| Blue | Life: grass and vegetation suitability |
| Alpha | Region: desert 1, canyon 0.5, hills and city 0.25, forest 0 |

What grows follows from region and life alone, which the grass fields and the scatter already
read: the Tower's blue grass from its own mask in the desert, golden grass and a few canyon
pines in the canyon, green grass and no trees on the hills, green grass and the four kinds of
tree in the forest, nothing on the city's floor. Past the rim the beach has no life, grows damp
toward the water, and keeps the region of the biome beside it.

## Shared world systems

Rendering, collision, the sea and every placement read the same heights. The sea keeps its
night-sky and moon reflections, shore waves, foam, sounds, spray, ripples and wet beaches, all
round the plane. Mountains, mesas and buildings are blocks standing on it, not terrain; a probe
that needs a slope or a cliff builds its own.

## Verification

```sh
tests/run.sh terrain landscape foliage riding world tower
SHOT_HUD=0 SHOT_LIST='canyon@40,5,520@40,1,580;forest@280,6,790@280,2,880' tests/look.sh
```

The probes run the maps as written, the world, its registration, sea, vegetation, shadows,
mounts and Tower. The look is where the ground's colour and the grass are judged.
