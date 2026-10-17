# Black Skies White Sands — Terrain

**Playable Gaea terrain, October 2026:** `world/overworld.tscn` now uses Roberto's seven separate
height/colour exports, composed across 4608 × 10240 m at 2 m spacing. The Tower stands at the
white desert's centre. The existing sea, shore effects, reflections, grass and placeholder trees
use the new terrain, with rebaked moon shadows and a registered rectangular pause map. No lakes
or rivers are placed in this world. `world/terrain/gaea/preview.tscn` remains available for
terrain-only inspection (open it and press F6).
`world/terrain/gaea/layout.json` controls positions, elevations and overlap masks;
`world/terrain/gaea/bake.py` writes the registered height, colour and control maps and their
terrain scene into `world/terrain/gaea/baked/`. The source archive excludes the combination
draft from build inputs. See `world/terrain/gaea/README.md` for controls, rebuilding and the
pipeline. The guide below describes the archived procedural map and the shared terrain format;
its old dimensions, paths, water courses and walkability caps do not describe the playable Gaea map.

How to make the overworld's ground and bring it into the game. The ground is **one heightmap
file**, `world/terrain/height.exr`, and beside it **one ground map**, `world/terrain/ground.png`,
saying what covers the ground, and round the volcano **one lava map**, `world/terrain/lava.png`,
saying where the lava runs. Everything else — the drawn sand and rock, the sea, its shore and its
waves, what the party walks on, the map sheet, where fights can be staged — is built from those two
files when the world loads. The continent in the game today is a placeholder written by a script
(`world/terrain/placeholder_world.gd`) into exactly these files, the three rivers' courses
(`world/terrain/river.tres`, `river_north.tres`, `river_west.tres`) and the list of rock meshes
standing on it (`world/terrain/outcrops.tres`) and where its lava lies (`world/terrain/lava.tres`),
so replacing it with a real one is replacing files and placing the pools and the rivers.

The placeholder is four regions laid out north up: **the white desert** round the tower, about
1.6 by 1.3 km, its dunes rising from a metre or so by the tower to fields of big dunes 30 m high;
**the mountains** to its west, rock cut by trails that open into round basins; **the forest**
wrapping round the mountains' far end; and **the volcano** north of the mountains, a black cone
about 115 m high with a lake of lava in its crater, flows down its flanks into two more lakes and
the sea, and nothing growing on it. The whole continent stands well over the sea (at −11 m) on
rocky sides, after the Amalfi Coast, and comes down to it only where sand meets it: all along the
desert, on beaches about 120 m wide, and in coves and at the rivers' mouths elsewhere. **Nowhere is
a fall the party cannot climb back up**: every slope on land is 39° or gentler, so every height is
walked up, never only fallen from. Which region a spot belongs to is the ground map's alpha
(below).

---

## The file

| | |
| --- | --- |
| **Format** | OpenEXR, float (32-bit best, 16-bit fine), one grey channel |
| **Values** | Height in **metres**. `0` is the tower's floor; the sea stands at −11 |
| **Size** | Any, square or not. W × H pixels cover (W − 1) × (H − 1) × Pixel Size metres |
| **Centre** | The middle pixel stands wherever the `Terrain` node stands; the tower stays at the world's origin |
| **Orientation** | The top of the image is north (−Z in Godot); its right edge is east (+X) |

Today's file is 6657 × 4289 pixels at **0.5 m a pixel**: 3328 m east to west and 2144 m north to
south, a continent about 2.9 km from the forest's far coast to the desert's with deep water all
round it. The file's middle is not the tower: the `Terrain` node stands at (−512, 0, −144), so the
file covers the continent rather than a square round the tower. A bigger world is a bigger file; set **Pixel Size** on the
`Terrain` node in `world/overworld.tscn` to the metres one pixel covers. Finer pixels make sharper
cliffs and crisper dunes, and they cost memory and loading time rather than frame time: the game
draws far ground coarser by itself, however fine the file is. At this size the ground builds in
about a second (the game cuts what the party stands on into square tiles, which the physics
builds many times faster than one long rectangle); past about four kilometres a side it wants
cutting into cells loaded round the party (the roadmap's streaming).

Heights stored as 0–1 instead of metres (what many tools do by default) also work: set **Height
Scale** to the tool's height range and **Height Offset** so the tower's plaza lands on 0.

**Why EXR and not PNG:** Godot reads a 16-bit PNG as 8-bit, which cuts every height into 256
terraces. EXR keeps the exact value.

---

## What the game relies on

1. **A flat plaza at 0 around the tower.** The tower, its door, the steps its mounts wait beside
   and the spot the party walks out to all stand there. Today it is flat for 40 m around the
   middle, easing into the dunes over 60 m more.
2. **Up to 45° is walkable; steeper is a wall — and no wall may be reached from above.** The
   party walks along a steep face, never up it, and the game never lets them fall where they
   could not climb or jump back up (Roberto, October 2026): the terrain probe walks the map from
   the tower's door on a 2 m grid, up anything to 45° or a jump's height (about 1.2 m), down
   anything, swimming short of the deep, and fails on any spot they reach that drops to a
   neighbour too far down to climb back, or any pit they cannot leave. So a cliff meant to stop
   them must be unreachable from above too (or carry a way back down beside it). The placeholder
   simply brings every slope on land down to 39° or less. A cliff should be over 55° for at least
   2 m of its height, and should **rise across at least four pixels** (2 m at half a metre) —
   squeezed into one or two, wherever its edge runs diagonally to the pixels it saws into a
   staircase of teeth.
3. **The sea is the edge of the world, and it is open.** The water stands at −11 m everywhere. The
   party wades in, slower the deeper it gets, and swims once it is past chest deep; out over sea
   deeper than 17 m something vast rises against them, so no one swims off the map, and there are
   no walls to place anywhere. The coast reads best as a gentle low beach where the waves run up
   (a few degrees), carrying on **under the water** as a **shelf** that eases down to about a
   metre deep — so the land never just ends at the waterline — then the seabed falling into deep
   water, where it turns dark. **Vary it along the coast** so it never reads as a ring: the
   placeholder's shelf runs from a few steps to 30 m wide and eases down to 0.9 m, falls away to
   8 m over a sharp 12 m drop in places and a long 40 m slope in others, and reaches −22 m 45 m
   further out; the deep must pass 17 m within easy swimming of the shore. The waves
   read the shape you give it by themselves: they break where the water grows too shallow for them,
   on a reef edge where the drop is sharp and gradually over a long slope. Take the ground well
   under the sea toward the edges of the file — today −22 m — so the water is deep all round; the
   sea carries on to the horizon past the file's edge. Any hollow that dips below −11 m fills with
   the same water, so keep inland hollows, river beds included, above it.
4. **Pools are placed, not painted.** A pool is a `Pool` node (`world/terrain/pool.tscn`) in
   `world/overworld.tscn` under `Inland`: set its **level** (the height its water stands at, in
   metres) and its **size** (the width and depth of the oval patch it may fill). Its water shows
   wherever the ground in that oval is below its level, so the basin you dig is the pool's shape —
   make it as irregular as you like — with the ground a little above the water everywhere else in
   the oval, or the water shows through the gaps. Wading and the knee-deep stop work in pools as
   they do in the sea: a pool deeper than 1.45 m in the middle is swum.
5. **A river is a course along its water.** The `River` node (`world/terrain/river.tscn`) under
   `Inland` lays its water along a **course**, a `Curve3D` whose points sit on the surface of the
   water, from its spring down to the sea (`mouth_level`, −11 m, where it gives way to the sea);
   the placeholder's is `world/terrain/river.tres`, which a `Path3D` can share to edit it in the
   editor. Its **width** is the strip it may fill, wider than the water. Dig the channel in the
   heightmap under that course, with banks above the water all along the strip. It flows at
   `current` metres a second, quicker over shallows. Keep it under 1.45 m deep if it should be
   waded across everywhere (the placeholder's is 1.3 m in its middle, head and shoulders on a
   wader); deeper, and it is swum.
6. **Props are placed by x and z only.** Roamers, relics and buildings are set down on the
   ground wherever they stand on the map; their height in the scene is ignored.
7. **Fights need room.** A fight is staged near where a pack is met, on ground 60 × 32 m (the
   court and the lanes the sides march in along), **all of it on dry land** and out of every water. Nothing is levelled:
   the court lies over the ground as it is, so a fight on a gentle dune looks like one. The world
   prefers ground where the court stays within 1.5 m of level and nothing under it is steeper than
   35°, and looks up to 48 m away for it. Leave gentle stretches where packs roam.
8. **The camera looks down at 24° and turns.** It starts from the south-east and the player can
   turn it all the way round, and it is low enough to show the land almost to the horizon, so
   anything more than about 2 m tall can hide the party from some side. The ground opens a
   see-through hole when that happens, and trees and rock meshes open one round the party too, so
   it is never game-breaking, but paths read best with gentle ground either side. In the mountains
   the placeholder keeps the walls beside a valley to about 7 m over its floor, ramping up over
   26 m and rising no steeper than about 29° beyond.
9. **Mountain valleys and basins.** The placeholder cuts each trail as a valley with a flat floor
   22 m wide, a path 3.6 m wide down its middle and grass either side, opening every hundred metres
   or so into a round basin 60 to 68 m across — the best ground in the mountains for a fight, so
   the packs lying in wait there (the golems) stand in basins. The path is only paint: its life
   (1.0, the top of the scale, see the ground map below) is what draws it as packed dirt. Keep
   crags and cliffs well back from a path (the placeholder keeps them 36 m off), and keep a path's
   ground free of steps: where two paths meet, their beds must meet at one height.
10. **Rivers run in the land's low ground.** The placeholder works each river's water out from
   the land along its course — a little under the ground, never rising on the way down — so a
   river never runs on a bank of its own; do the same when you dig yours.

---

## Making it in Blender

Sculpt or model the landscape as a plane in metres, the tower at the origin, Blender's +Y as north.
Then render its height straight down into an EXR:

1. **Camera:** Orthographic, pointing straight down (rotation 0, 0, 0), above the highest point.
   **Orthographic Scale = the image size in pixels × metres per pixel** (320.5 for a 641-pixel map
   at 0.5 m), so pixel centres land on whole half-metres.
2. **Material** on the terrain: *Geometry → Position → Separate XYZ → Z* into an *Emission* shader
   of strength 1. The emitted value is the height in metres. Blender may not emit below zero, and
   the seabed lies well below it, so add a constant first (*Math → Add*, say 20) and set **Height
   Offset** to −20 on the `Terrain` node.
3. **Colour management:** View Transform *Standard*, Look *None*, exposure 0, gamma 1 — anything
   else bends the numbers. In Cycles, also set *Film → Pixel Filter* to its smallest width, so no
   pixel borrows its neighbours' heights.
4. **Output:** resolution N × N, file format *OpenEXR*, colour *BW*, depth *Float (Full)*. Render
   one frame and save it as `height.exr`.

Dedicated terrain tools (Gaea, World Machine, World Creator, Instant Terra) export a float EXR
heightmap directly; pick metres if the tool offers it, otherwise use Height Scale and Offset.

**Rock meshes stand on it already.** The placeholder's desert formations, the mountains' crags on
their steep faces and the rocks at the foot of the sea cliffs are scanned rock meshes
(`assets/models/nature/scans/`, CC0, see its `SOURCE.md`) listed in `world/terrain/outcrops.tres`
— each a spot, a turn, a kind, a size and whether its stone is violet or the forest's white — and
stood by the **Outcrops** node, sized to what is asked and sunk into the lowest ground under them.
Yours replace them file by file: change the Outcrops node's list of kinds to your meshes, or write
your own list. **Trees, bushes, weeds, roots, fallen wood and boulders** are strewn by the
**Scatter** node, one file a kind in `world/terrain/scatter/` saying which models (today CC0 ones
from Quaternius and Poly Haven), which region, how alive or rocky the ground must be, how thick,
how big and how far they are drawn; your trees are a change to those files' models.

**A Gaea mountain comes through well — as a mass.** Its ridges, gullies, erosion and talus
arrive exactly as made, and the game adds the rock's grain in the shading wherever the ground map
or the slope says rock: joints, grit and chips a few centimetres across, laid on from all three
sides so a steep face never smears. What a heightmap cannot do well is a **sheer face**: a
wall rising many metres over a pixel or two is drawn by long, thin triangles that tooth along its
edges and stretch its shading, and it cannot lean out at all. So keep the heightmap's cliffs to
about 75° at most (rising across four pixels or more), give every formation a steep foot (over
55° for at least 2 m of height) so nobody can walk up it, and let **rock meshes** carry what must
be sheerer. **Mountains and trees are your meshes**: model them in Blender, export glTF, and
stand them in `world/overworld.tscn` like the tower — as a `StaticBody3D` on the World layer, so
the camera fades them out when they block the party — along with whatever no heightmap can hold
at any size (overhangs, arches, caves, ruins, buildings). The formations in the placeholder
heightmap and the boulders round them hold their places until yours arrive; a mesh can wear the
same rock shading laid on in the world, or bring its own textures.

---

## Dropping it in

1. Replace `world/terrain/height.exr` and `world/terrain/ground.png` with the new files, keeping
   the names. Keep their `.import` files: the heightmap imports as a texture, *VRAM Uncompressed*,
   without mipmaps, which is what lets an exported game read the heights; the ground map imports
   *Lossless*, with mipmaps, so its edges do not bleed.
2. Open the editor. The terrain, the sea, the pools and the river in `world/overworld.tscn`
   rebuild from them.
3. Move roamers and relics where they belong, the pools onto their basins and the river's
   course along its channel; only x and z matter for props, and a pool's level and the river's
   course are their own.
4. Run `tests/run.sh terrain world`. The terrain probe checks the heights against the ground the
   party stands on, the flat plaza, the regions, the rim under the sea, that the shore closes all
   the way round the continent, that nowhere is a fall the party cannot climb back up, that every
   pool's water stays inside its oval, that every river runs downhill inside its banks, that every
   prop stands on the sand, that rock turns the party away and that fights find dry, gentle
   ground. A few of its checks name places on today's map
   (a basin, a dune field, the oasis, a spot in the forest); those move to the new map's
   equivalents — ask for it.
5. The moon's shadows are baked over the ground (`world/terrain/gaea/baked/moon_shade.png`): run
   `Godot --headless --path . res://world/terrain/bake_moon_shade.tscn` after the ground or the
   rocks change, then import.
6. The pause map uses the Gaea baker's `world/terrain/gaea/baked/map.png`, north up, covering
   `WorldMap.sheet_size` (4608 × 10240 m) round `WorldMap.sheet_middle` (0, 3072). The baker writes
   it with the heights and colours; keep those bounds in step when changing the composition.

---

## The ground map

`ground.png`, the same size and orientation as the heightmap, 8 bits a channel:

**Imported colours are separate.** `Terrain.colour_map` accepts a registered sRGB texture such
as the Gaea assembly's `colour.png`. It supplies the ground's albedo while the controls below
keep their gameplay meanings, and `Terrain.colour_at()` supplies matching colours to CPU
readers (`dust_at()` uses them). With no colour map, the existing procedural material is used.

| Channel | Means | Today |
| --- | --- | --- |
| Red | **Rock**, whatever the slope. Paint the whole formation, crest to foot; a soft edge becomes scree, and stones lie strewn for about 11 m round it | Every formation, fading out over 4 m |
| Green | **Damp sand**, darker and a little glossy; where it is strongest, a silty bed | The river's bed and every pool, fading up their banks over 3 m |
| Blue | **How alive the ground is**. In the desert: under 0.1, sand; round 0.3, dry dirt and gravel; from about 0.75, dark, lush soil. **Outside the desert it is bands**: under 0.1 beach sand, about 0.46 bare earth, **0.5 to 0.88 a green floor** with grass growing on it, **from 0.9 a path** (packed dirt; nothing grows on it) | In the desert, the river's bed and 2.5 m up its banks at 0.5, soil but no grass; in the mountains earth at 0.46, valley floors at 0.66, paths at 1.0; the forest about 0.78 with its paths at 1.0 |
| Alpha | **The region**: 1 the white desert, 0.5 the mountains, 0 the forest. Its edges blend over a few tens of metres and are broken up by noise when drawn | The desert round the tower, the mountains to its left, the forest beyond; the sea counts as desert, the volcano as mountains (the lava map says it is volcanic) |

Steep ground turns to rock on its own; red is for rock that is not steep — the tops and feet of
formations, flat rock shelves. **The region changes what everything else means**: in the desert
sand is white and a faint green (0.06–0.4) is a dry lake's crust of salt; outside it the ground is
kept plain by the life bands above — light limestone earth in the mountains, warm earth in the
forest, a green floor under the grass (so the grass never shows soil between its blades),
packed-dirt paths — the rock is a white limestone like a Mediterranean coast's everywhere
outside the desert (the desert's stays violet), and sand (life under 0.1) is the forest's
beaches' warmer, smoother sand. **Paint paths at the top of the life scale**: a path sits above
every grass, so grass fading into it passes through nothing but grass; a path painted lower
would draw a band of earth or grass along its edges. Regions blend over several tens of metres,
so a border reads as a gradual change, not a line. The grass, the trees, the ambience and the footfalls all follow it too. Gaea and World Machine export such masks directly (a slope or flow
mask into red, a wetness mask into green, a narrow blur of it into blue); in Blender, paint them
as vertex colours or a texture and render it straight down like the heightmap. When your map
brings other kinds of ground, alpha takes them, blended in the ground's shader; send the draft
and it gets built around what the map needs.

---

## The lava map

`lava.png` covers only the square round the volcano, a pixel a metre, 8 bits a channel; where it
lies is `area` in `lava.tres` (its corner on the map, x and z, and its size in metres), beside the
lakes, the points along the flows a light stands over, the vents and the mouths, which the game
lights and steams from.

| Channel | Means | Today |
| --- | --- | --- |
| Red | **Lava**. Where it is over a half the ground is drawn as lava and the party is set back off it. Lay it on ground that is flat across and gently sloping along, a little under the banks: the lava's crust drifts down the slope of the heightmap under it | Three flows 8 m wide and three lakes |
| Green | **Its glow on the ground round it**, which gives off light in the lava's colour | 1 at the lava, falling away over 30 m |
| Blue | **How volcanic the ground is**: black ash, and dark basalt where it is rock; nothing grows on it | The volcano's cone, blended over 80 m |
| Alpha | **How hot the lava runs**: the cracks in its crust wider and its colour hotter | 1 at a vent, cooling down a flow to 0.45; the lakes 0.9 |

Keep its edges blue-free (zero) so no seam shows where it ends. A volcano made in a terrain tool
brings its flows as a mask (a flow or erosion mask into red, blurred into green, the volcano's own
mask into blue); send it and the lights and steam get laid along it.

---

## Painting the ground

The ground map can be painted straight onto the ground in the editor, the way the painterly
terrain you found works:

1. Open `world/overworld.tscn` and select the **Terrain** node. A bar appears in the 3D view's
   toolbar.
2. Switch **Paint ground** on and pick a layer: **Rock**, **Damp**, **Life** or **Region** (the
   fourth channel: painting raises it toward the desert, erasing lowers it toward the forest, and
   the mountains lie at half).
3. Set the brush: **Size** (its radius in metres), **Strength** (how much each dab lays on) and
   **Hardness** (how far out from its middle it lays on fully before fading to its rim). Its rim is
   ragged, so a patch has the edge of a brush stroke, not of a circle.
4. Drag over the ground with the left button. **Erase** takes the layer off instead. The ground
   shows it at once; when a stroke ends, green grass springs up wherever life is painted past 0.6.
   Every stroke is one step of undo.
5. **Save**, or save the scene, to write the map back to `world/terrain/ground.png`.

Life lays soil first and grass once it is thick; rock lays stone and scree with strewn stones round
it; damp darkens the sand. Painting does not change the shape of the ground: that is still the
heightmap. Running the placeholder generator again writes over everything painted, so once you
paint, the map is yours.

---

## The ground's look

**The brushwork** (off for now, kept to come back to): the sand brushed with a brush's bristle
marks along the dunes' form. Switch it on with the **Brushwork** look toggle to compare; its
sizes are its own group in the sand's material.

The sand, the ripples, the rock and the glints are one material, `world/terrain/sand.tres`, and
every value in it is a placeholder to tune in the inspector: tone, ripple size and depth, the
grain, where sand turns to rock (by slope, today above about 48°), how the rock is bedded, fluted,
jointed and chipped (its own group, shared with the boulders' material), how many stones lie
strewn round it, how many grains glint, how fast the wind creeps the ripples, how deep feet press their prints,
and how far the wet band reaches up the beach. The flat sand a battle stands on when it runs alone uses the same material. The water is
`world/terrain/water.tres`: how clear it is (how fast it swallows each colour), the glow of its
deep and the colour of its foam, how much it bends what lies under it and how strongly it gives
back what stands over it and the sky, the moon's caustics, glitter and sheen, the swell, the
wind's chop and the rings walkers leave. How
the sea's waves come in (their height, how often, how their timing wanders along the shore, how
far they run up the beach) is set on the Sea node itself. **The wind** — which way it blows, how
fast and how gusty — is one setting for the whole world, in Project Settings under Shader Globals
(`wind_heading`, `wind_speed`, `wind_gusts`); the lakes, the sea, the sand's ripples and the grass
all follow it. **The plants** are one file a kind in `world/terrain/flora/` — grass, river weed,
seagrass — each saying which ground it grows on, how thick, and how its blades are shaped, tinted
and moved; a new underwater kind is a new file added to the Vegetation node's list. **The blue
grass spreading from the Tower** is the Growth node (how many channels, how long and wide, how
much they curl round it) with its look in `tower_grass.tres`; it lies on the sand wherever your
map puts the Tower, whatever the blue says; it is the only grass the desert has. The green grass
(`woods_grass.tres`, on the Meadow node) is one field over the mountains and the forest, growing
wherever the life is 0.6 to 0.88 (below that the mountains' scrub, 0.49 to 0.6, carries the
maquis instead), blended so its blades read as one mass the way Breath of the
Wild's do (`blend` on the Meadow node); paint life there and it grows, paint it in the desert and
it does not.

---

## The Amalfi look, and what it was drawn from

Roberto asked (September 2026) for the mountains and the coastline rocks to feel like **the Amalfi
Coast**, and the forest like a classical Mediterranean one, and not like ice or sandstone. What the
placeholder does comes from looking, and is worth keeping in mind for the real map:

- **The rock is grey limestone and dolomite, not white.** The Lattari mountains are Mesozoic
  limestone and dolomite, karstic, falling straight into the sea in cliffs cut by deep gorges
  (the *valloni*, Furore's fjord) and sea caves. In photographs the rock reads a warm light grey,
  weathered darker in vertical streaks, broken into ledges, with scrub and even trees clinging to
  every ledge; bare, it is closer to a pale grey-beige than to white. The placeholder lays a CC0
  photograph of such a cliff (Poly Haven's *Marble Cliff 04*) triplanar on every rock, desaturated,
  tinted that grey, streaked with weathering and greened on its ledges.
- **The slopes are scrub, not bare rock and not lawn.** From the satellite, the Amalfi hills are
  dark green maquis (holm oak, myrtle, lentisk, broom, strawberry tree) broken by grey rock and
  cut into terraces of lemons and olives, and bare only on the steepest faces; higher up come
  chestnut and holm oak woods. The placeholder gives the mountains a band of scrub (life 0.49 to
  0.6: dark olive ground, maquis bushes, stone pines and cypresses) with the rock showing through.
- **The coast stands high.** The land ends in cliffs tens of metres over deep water, softened by
  scrub and pines on every ledge, and comes down to the sea only in small coves of grey pebbles
  and dark sand (Positano, Amalfi, Furore's beach under the bridge). The placeholder's continent
  stands 8 m higher than it did over the sea, its coast a rocky side that rounds over into scrub
  and rock before it drops, with limestone faces along it and a pebble cove wherever sand meets
  the sea.
- **The forest is the classical Mediterranean wood**: holm oak (*lecceta*) as the dark evergreen
  canopy, umbrella-crowned stone pines, tall dark cypresses, silver-green olives, and under them the
  maquis and garrigue — myrtle, lentisk, rosemary, lavender, cistus, broom — with little of the
  lush fern-and-broadleaf floor of a northern or tropical wood. The placeholder's kinds follow that
  (stone pine, cypress, holm oak, olive, maquis, rosemary); the kit's ferns and big-leaved plants
  were taken out.
- **At night** (Positano at dusk and after dark): a cool blue-grey world, the sea a deep steel-navy
  with a sheen, the vegetation nearly black-green, the rock a cold grey, colours muted but present
  — and the towns' lights warm and gold against it. The night here takes the cool, muted palette
  without going dark; the warm lights would come with Roberto's towns.

**A palette to start the real map from** (linear, as the materials take them; night light
changes them on screen): limestone (0.84, 0.82, 0.78) weathering to (0.46, 0.46, 0.44); ledge
scrub (0.22, 0.29, 0.14); maquis ground (0.18, 0.24, 0.11) to (0.36, 0.4, 0.24); terra rossa
(0.5, 0.32, 0.22); bare earth (0.44, 0.4, 0.34); pebble beach (0.64, 0.61, 0.56); grass from
(0.26, 0.38, 0.13) at the root to (0.5, 0.63, 0.27) at the tip; holm oak (0.13, 0.23, 0.09); stone
pine (0.15, 0.25, 0.11); cypress (0.08, 0.16, 0.08); olive (0.42, 0.48, 0.36).

**Making it in Godot, and with other tools.** A heightmap draws cliffs as stretched triangles, so
the placeholder stands rock meshes along its steep faces; Roberto's map can do the same with his
own cliff meshes, or carve the cliffs in the heightmap and let the limestone's triplanar shading
carry them. Terraces (the lemon terraces are the Amalfi signature) are best modelled as meshes or
stamped into the heightmap as steps with a dry-stone wall mesh along each riser. For painting
ground and scattering trees in the editor, Godot's Terrain3D and Spatial Gardener plugins do what
this project does in code; World Creator, Gaea and Houdini can make the heightmap, the ground map
and the placement lists this project reads (see the roadmap).

**Sources**:
[Monti Lattari](https://en.wikipedia.org/wiki/Monti_Lattari);
[UNESCO Amalfi Coast — rocks, cliffs and geomorphology](https://www.unescoamalficoast.it/the-territory-and-its-people/the-masterpieces-of-nature-rocks-cliffs-and-other-geomorphological-features/?lang=en);
[UNESCO Amalfi Coast — vegetation](https://www.unescoamalficoast.it/the-territory-and-its-people/vegetation/?lang=en);
[UNESCO Amalfi Coast — emerged nature](https://www.unescoamalficoast.it/the-amalfi-coast/emerged-nature/?lang=en);
[FAO GIAHS — the Amalfi Coast's terraced system](https://www.fao.org/giahs/giahs-around-the-world/italy-amalfi-coast-system/en);
[Garrigue](https://en.wikipedia.org/wiki/Garrigue);
[Mediterranean conifer and mixed forests](https://en.wikipedia.org/wiki/Mediterranean_conifer_and_mixed_forests);
Wikimedia Commons photographs of the coast by day and night
([Positano di notte](https://commons.wikimedia.org/wiki/File:Positano_di_notte.JPG),
[Positano 7297](https://commons.wikimedia.org/wiki/File:Positano_-_7297.jpg),
[Fiordo di Furore](https://commons.wikimedia.org/wiki/File:Fiordo_di_Furore.jpg));
Esri World Imagery for the satellite views (reference only);
[Poly Haven — Marble Cliff 04](https://polyhaven.com/a/marble_cliff_04) (CC0, in the game).
