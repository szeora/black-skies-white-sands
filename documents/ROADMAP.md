# Black Skies White Sands — Roadmap

What I think we should build next, and why. This is an engineering proposal, not a design decision:
Roberto picks what happens and in what order, and his design document, `documents/SOURCE.md`,
overrides anything here. GAME.md, KITS.md and CHARACTERS.md, cited below, were merged into SOURCE.md
and deleted in October 2026, and SOURCE.md then remade the fight and progression (one Action a turn,
pools spent across fights, no Classes or Archetypes, a web of principia), which the `progression`
branch built (below). Items further down that speak of classes, archetypes or Skills are history.

**Sizes** are my estimate of build cost: **S** a sitting, **M** a slice, **L** a phase of its own.
**Cheap** marks work that mostly reuses systems that already exist.

---

## Already built

**Movement, November 2026: the first step to an action RPG.** Roberto's call: combat is to be
remodelled into an action RPG, starting with how characters move. Built on the `[Movement]`
branch, after his `soulslike-rpg` project's state machine and Deadlock's movement: every walker
(the leader and the two companions, a party being three now) moves by one state machine
(`world/motion/`), on three charges of stamina that pay for the bursts (dash, air dash, air
jump, dash-jump) while the jump, the wall kick and the slide (its own key now, on slopes and
stairs alike) are free; a Base Attack whose swing depends on the movement it comes out of
(a chain of three, a lunge, a running, a sliding and a jump attack); hit and hurt boxes; packs
that are fought where they stand. Since then, the same month: two machines a walker (legs
and torso), a combo of three, lock-on, crouch, a camera over the shoulder, the party's rows on
the HUD with Energy for Guard; foes that leave the wedge to strike, a few at a time, with a
wind-up; the party's Life, reeling and falls; companions that fight and sometimes dodge;
experience, Sora, loot, scars and defeat folded into the run by the battle's own
`apply_result()`. **Then, on the `[Action]` branch**: bands whose foes are bodies with minds of
their own (a temper each, choosing among blows, circling, retreating), that see along a line of
sight and hear how the party moves; a sword in the leader's hand, and equipment for the leader
alone; Energy as a bar of charges, with Power and Essence gone from what the player reads; and
**the spells**: the leader writes them in a Grimoire from the ten Principia, up to four in
succession, and casts four of them on the D-pad, on cooldowns (architecture §13a). **Not built
yet**, and next: the other three natures (Defensive, Control, Summon: ten rules each on the
pipeline that is there), Roberto's rewrite of the Offensive rules and numbers, looks and sounds
for spells, spells for foes, a blow of its own for each Nightmare, clips for circling a foe. The
turn-based battle is switched off behind `Overworld.turn_based` and still passes its probes.
SOURCE.md is unchanged and is Roberto's to rewrite.

**Current overworld update, October 2026.** The Gaea assembly replaces the old procedural
continent and its preview: 4.608 × 10.240 km, original Gaea ground colours, sparse golden canyon
growth, open rolling hills and trees concentrated toward the forest. There are no inland lakes,
rivers or volcanic overlays in this world. H/Sony Square summons or dismisses spectral horses
for all party members at 2.25× speed. The sea, reflections, shore effects and footprints remain.
Grass now retains a low-detail canopy to the horizon, and trees retain their actual textured
meshes with screen-space LODs and distant captures of the same models. Shrubs and small plant clutter are removed for this initial world.
The old generator and its lava, water and rock-formation placements are retired; references to
them in the earlier graphics-pass history below describe past builds. Current paths and the
rebuilding workflow are in TERRAIN.md and ARCHITECTURE.md §15a.

**Version 0.0.2, Mechanics Rework, closed in October 2026.** It is everything since
`[Version 0.0.1] Functional Gameplay`: the `rework` branch (the game rebuilt on GAME.md), the
`world` branch (the continent, the camera, the water and the night) and the `combat` branch (the
battle as it plays now, the kits' shape, the four ways of playing, the menus and the graphics
options), each merged into `main`. **Combat is done for now**: what it still lacks is written
under §3, §4 and §7b, and most of it waits on Roberto's review of the kits.

The list below runs in the order things were built, and a later entry overrules an earlier one:
the first rework's Spells, Defiances, Energy and reaction table, the eight-area court before it
and the command ring after it are all gone, each replaced further down. `ARCHITECTURE.md`
describes only what stands today.

The rework (September 2026) rebuilt the game on GAME.md (now merged into `documents/SOURCE.md`), which replaced the RPG
document (kept as `documents/RPG (Obsolete).md`):

- **A battle in two lineups, laid out where the mockup places things.** The eight-area court,
  reach, positioning, hazards, field reactions, Move, battlefield events and escape are gone; the
  party stands in a line facing its enemies, the camera over the acting character's shoulder with
  the Spell / Action / Defiance diamond beside them (keys 2, 1, 3 until the button icons arrive),
  the portrait turn order and round across the top, plates over the enemies and the sliding
  portrait cards for the party — all in the project's own Godot look.
- **Actions, Spells and Defiances**, paid from Energy, Power and Essence. A Defiance is held as a
  turn and enacted just before an enemy's move — striking first, cancelling it, or taking the blow
  for an ally — with the player asked and the AI weighing it.
- **Elements as stacks** with GAME.md's ten effects, and the reaction table: three pairs cancel,
  three double, three burst. **Fracture** replaces Break; **scars** now fall on the attribute of the
  blow and are healed by an NPC; checks fail on a natural 1 and never show their numbers.
- **One authored action type, `Ability`**, and **placeholder kits** on it for 7 races and 24
  archetypes, three actions each, and the four class passives, written out in KITS.md (now deleted).
  Roberto is remaking the kits; each action is one `.tres`, so his replace them file by file.
  Guard, armaments, armors, amulets and throwing are gone; a **ring** is the one thing worn, its
  tier raised by a smith.
- **The roster GAME.md names**: 24 companions over six races (Drakes and Colossi new), the Dreamer
  starting alone, recruits met in the sands (the stranger omen was taken out in October 2026).
- **Packs that roam**: they wander or patrol, see in a cone, chase, and touching them starts the
  fight where it happens (the ambush that once opened it was dropped, September 2026).
- **Levelling as GAME.md asks**: a point into an attribute each level, any second archetype at the
  fifth, and a Tonic of Rebirth that re-picks the class and archetype.
- **NPCs with a trade**: a Healer in the sands, a Smith and a Merchant on the tower's upper floor,
  through one talk flow shared by every place; the Inventory in GAME.md's pockets.
- **The save carried forward** (v7): a pre-rework save keeps its run, its companions under their new
  names, their scars and wounds, and takes its levels again.
- **A new probe suite** — eleven probes, 721 checks, every one of the 93 actions exercised.

The RPG pass (September 2026) delivered, from the earlier version of this roadmap:

- **Reactions and interrupts** — the Runner's job stack carries rule reactions (Opportunity,
  Tenacity, thorns, Contract) and chosen ones the player is asked about mid-turn (Valor,
  Convergence).
- **Position that pushes and pulls** — forced steps, swaps and teleports (Roar, Palm, Rift, the
  Warrior's Repel and Dash, the Air element), with steadfastness to resist them.
- **Enemy variety** — `caster` and `warden` brains beside `brute` and `stalker`; Nightmares with
  resistances, weaknesses, immunities and loot.
- **Consumables** — potions, elixirs, tonics and grenades, used and thrown in battle, potions and
  tonics used from the pause menu.
- **Death as a choice** — the Permanent Death option, companions lost on a fourth fall, the Dreamer
  sent home instead.
- **Levelling machinery** — party experience, owed levels, the Level Up page, traits two to a level,
  a second archetype at 5, the Tonic of Rebirth.
- **A committed test harness** — `tests/run.sh` and twelve probes, 710 checks.

The move to 3D (September 2026) delivered:

- **The battle in 3D** on stand-in bodies: eight areas on the sand under the real sky, a camera the
  player can orbit and zoom, picking by ray, the same Runner, Rules and HUD underneath.
- **The world in 3D** on a flat plane, seen through a fixed, angled camera in the manner of Hades,
  with screen-relative movement, the party walking the leader's trail, roamers, relics and rocks.
- **Battles in place**: touching a roamer stages the fight where it was met, on clear ground found
  nearby, and walking resumes on the same spot after a win.
- **The tower** as its own 3D hall behind a fade.
- **One stand-in body**, `Avatar`, worn by everything — the seam the real models plug into.
- **A tennis-court battlefield** of rectangular areas, seen first from the party's side, with WASD
  panning and mouse rotation.
- **Three difficulties** — Dawn, Twilight and Dusk — replacing the Permanent Death switch, with a
  real Game Over on Dusk.
- **A battle you watch over a shoulder**: the camera rides the acting character, who turns to face
  the middle of the enemies (an enemy is seen from the party's side), widens to the court to choose a
  target, and cuts in on each action. Q and E walk the camera along the party without giving away the
  turn. A two-level command menu on the left, the party's cards along the bottom, an upright mini-map
  court on the right, and Escape to leave a fight.
- **Room to fight**: a court of 32 × 32 m — middle areas as wide as a flank is deep — and Nightmares
  that fill an area on their own.
- **A fixed battle camera** that never leaves the characters: over the acting ally's shoulder, in
  front of the acting enemy with the party still in frame, leaning toward whatever is aimed at.
  Targets come from a list and the mini-map, orders are refused while watching someone else, and the
  party's cards reorder behind whoever the camera follows.
- **One Party page** in the pause menu, replacing Sheet, Party and Levels: a portrait grid of the
  roster, the sheet beside it, and level-ups taken in place. The Inventory gained pockets and a live
  character preview, the SaveData page became a **Journal** waiting for quests, and every menu in the
  game is walkable with a controller.
- **The first cut of dialogue**: every Character waits at the tower and talks to the Dreamer in a
  Hades-style conversation with live 3D sitters, on one shared placeholder greeting.

The staging, sound, persistence and depth pass (September 2026) delivered:

- **A fight that opens and closes.** Both sides march on from the wings under a wide shot before the
  first turn, and the field holds a beat — camera wide on the winners, music fading, survivors
  turned to camera — before the result screen. The camera pushes in on whoever goes down. All of it is exported
  beats on `TurnCycle`, and `TurnCycle.rush()` skips the lot.
- **Sound with a second layer.** Music and ambience crossfade instead of cutting, every place runs
  an ambience bed under its track, and every walker lays down footfalls chosen by the ground it rays
  under itself (sand, stone), heard in 3D where the walker is.
- **Saves that carry forward.** A ladder migrates an older save one version at a time instead of
  refusing it; older than the ladder reaches, or newer than the game, is still refused outright.
- **Fields that react.** Two area effects that meet now react — fire and water into steam, fire into
  a thicket as a wildfire, fire and miasma into a blast that takes the ground bare — from one
  authored table (`battle/hazard_reactions.tres`) read by the preview, the brain and the applier alike.
- **Brains worth the name.** The AI no longer counts damage to its own side as a gain, values damage
  past what a target can take at a fraction, backs off as it gets hurt, reads a healing field as
  somewhere worth standing, and **weighs its own reactions** rather than taking every one offered.
  Two more brains (`skirmisher`, `mender`) sit ready for authored foes.

The naming, cleanup and structure pass (September 2026) delivered:

- **Conventional names.** 30 classes and 2 autoloads renamed, then the variables holding them: the
  save is `SaveData`, the audio autoload is `AudioManager`, the mini-map is a `BattleMinimap`, the
  brain is `Tactics`. Four words that each meant three different things — `settle`, `keep`, `paint`,
  `sort` — resolved into one name apiece. Player-facing fiction is untouched: Nightmare, Dreamer,
  Sora, Tower and Omen are still what the player reads.
- **A tree grouped by layer.** `core/ actions/ battle/ characters/ items/ world/ interface/
  assets/`, 536 files moved, and a save-format step (v5) that carries a pre-move save across the
  regroup so nobody loses a run to it.
- **A line above every function.** All 1,277 of them, public API and private helper alike, and an
  audit check that keeps it that way. The audit runs six checks now, up from three.
- **Less duplication.** One `Palette` for the colours twelve screens each declared for themselves,
  one `Widgets` for the two idioms that were copy-pasted 22 and 4 times, and three searches folded
  into one.

The graphics pass and the first terrain (September 2026) delivered:

- **Ground from a heightmap.** The world stands on a float EXR in metres centred on the tower
  (`world/terrain/maps/height.exr`), the one file Roberto's terrain replaces; `documents/TERRAIN.md`
  says how to make it in Blender or a terrain tool. The placeholder desert — dunes growing away from
  the tower, a dry lake, three mesas nobody can climb and four more beyond the fence — is written
  into that file by a script. Props are markers set down on the ground by x and z, fights are staged
  on level ground near where a pack is met and the ground is levelled under them while they last,
  and a mesa that hides the party opens a see-through hole. The battle code did not change.
- **A ground worth the name.** One sand shader for every ground: wind ripples, a swell and grain as
  normal detail, rock on the steep faces in horizontal strata, and grains that glint at the moon
  up close, all fading by pixel size so nothing shimmers.
- **Light that is not flat.** The moon moved from behind the camera to the screen's upper left, so
  shadows fall across the view and the dunes have a lit and a dark side; a faint violet fill, less
  flat ambient, and depth fog that greys the horizon but not the play area.
- **Atmosphere and glow.** Drifting motes around the party, a vignette per place, and bloom on
  relics, hit flashes and the tower's plinths.
- **Measured, not guessed.** At 1080p on this Mac the world frame went from 8.5 to 10.6 ms and a
  battle alone from 9.9 to 10.2 ms. The sand first cost 4 ms; working its slow noise out once a
  vertex instead of once a pixel took it to 1.5 ms over a plain material.

The second graphics pass (September 2026) delivered:

- **Smooth walking.** Physics interpolation, a camera that eases toward the leader as drawn rather
  than as stepped, and the 3D drawn at 1080 lines on any screen, upscaled with FSR. The stutter was
  a 60 Hz physics step on a 120 Hz screen and a 19.9 ms frame at the default window of a Retina Mac;
  the world at home now costs 10.5 ms a frame with every look on.
- **An island in a sea, and no walls.** The placeholder is an island about 210 m across in a 320 m
  heightmap at half a metre a pixel. The sea round it is what stops the party — they wade in to knee
  depth and no further — and its shallows, foam and glitter are drawn from the terrain's own heights,
  so whatever coast Roberto draws is the edge of the world. The fence is gone.
- **Sharper ground.** Dunes with sharp crests, two fields of big dunes with deep slip-face shadows,
  mesas with clean cliffs, and four sea stacks. The ground is drawn with CDLOD — detail by distance,
  morphing between levels — and normals worked out per pixel, so a cliff stays sharp at any
  distance; about 60 patches are drawn in the exploration view.
- **Battlefields that follow the ground**, the first step of *Battlefields that differ* (§4):
  nothing is levelled any more. The court's borders and the hazards drape over the dunes, units walk
  on the ground under them and their rings tilt to the slope, the battle camera keeps above the
  ground, and the arena search wants the whole stage on dry land.
- **A painted look.** An anisotropic Kuwahara filter turned the 3D into brushwork at 0.55 ms a frame
  (retired in the grass and rock pass), and every body wears a hard, painted rim of light on the
  side opposite its shadow.

The third graphics pass (September 2026) delivered, from Roberto's notes on the second:

- **A bigger island that was once something.** Twice the radius, in a 600 m heightmap: the dunes
  he liked, clusters of jagged rock formations with their siblings round them instead of mesas and
  sea stacks, pools in clearings among the dunes and along an old riverbed, and a ground map
  (`ground.png`) so a formation is rock from crest to foot and the sand round a pool is damp.
- **A sea that behaves like water.** A wadeable shelf, a drop-off into dark water, waves running up
  the beach and dragging their foam back, surf over the drop, and the night sky — stars and all —
  given back by the sea and every pool.
- **Cheaper than it looked.** The lag near the water was the reflected stars (1.3 ms, now 0.16) and
  one shore wall round the whole island that every body checked every tick (now cut into pieces);
  the physics moved to Jolt, 40% cheaper again.
- **A corner map that follows the party**, the leader always at its middle (let go on
  2026-10-08: the continent is too large for it to say much, and the map is a key away).
- **Mixamo mannequins** — X Bot for women, Y Bot for men once it is downloaded — on a shared
  humanoid skeleton, walking, running and idling by how fast they move, with a folder where Mixamo
  clips drop in by name. Characters gained a gender (guessed for the roster), and saves keep the
  Dreamer's.
- **One closer camera for every place** (`world/framing.tres`), and a rim that only the moon casts,
  thin and on the lit side, instead of a glassy outline all round.

The water pass (September 2026) delivered, from Roberto's notes on the third:

- **Waves that come in from the deep.** Crests run parallel to the shore, slow and bunch up as the
  water shallows and break where they grow too tall for it — the big waves of a set at the
  drop-off, the small ones near the beach — leaving lace that thins behind them, in place of a
  line of foam sliding across the shelf and a white fence along the drop.
- **A coast that is not a fence.** The shelf and the drop-off vary along the shore, and the colour
  is the depth seen through the water, softened as water blurs it, with the deep lit faintly.
- **One wind for the world** (shader globals): gusts ripple the lakes in passing patches, the lulls
  lie like mirrors, and blowing sand streams over the dunes, after Journey's.
- **Stars that sit still in the water**, going out in the gusts and coming back in the lulls.
- **Rings where anyone wades** — the party and the roamers — from a wave-equation simulation that
  follows the leader on the GPU.
- **A river** from a spring to the sea, wadeable but for its deep reaches, and **pools of their own
  shapes**, dark at night.
- **What it costs:** 0.35 ms a frame inland, 1.1 ms at the coast, measured at 1080p.

The open water pass (September 2026) delivered, from Roberto's notes on the water pass:

- **Clear water that reflects.** Every water now shows what lies under it, bent and dimmed with its
  depth, with caustics on a shallow bed, and gives back whoever wades in it, traced through the
  image already drawn, over the sky's own reflection.
- **No walls.** The party wades, slower the deeper, and swims past chest deep, afloat at the
  surface; the river is deepest in its middle and can be waded across anywhere; out over the deep
  sea a vast shape circles closer and strikes, and the Leviathan fight is staged on the water.
- **Prints in the sand**, pressed where every figure's feet land — walking or fighting — with a
  puff of sand, filling in over half a minute.
- **Wind seen only in what it moves:** an uneven chop on the water, ripples creeping over the sand.
- **Followers that go round things**, by context steering, instead of pressing into cliffs.
- **The rock props are gone**; the rock formations of the terrain replace them.
- **What it costs:** about 1.4 ms a frame where a big pool of water fills the view, under 1 ms
  elsewhere.

The combat planner pass (September 2026) delivered:

- **Characters that think inside a frame.** A Character under the AI took 16–18 ms to plan a turn —
  a dropped frame every time one did — for two reasons that had nothing to do with tactics: a
  dice-odds loop that asked for a skill 400 times per check, and an element lookup that went through
  `load()` on every outcome. With both fixed a Character plans in 0.8–7.6 ms and a foe in 0.3–0.45
  ms; planning all eight units of the test battle went from 54 to 12 ms, and the field probe fails
  if any unit takes 12 ms.

The combat pass (September 2026) delivered, as Roberto chose from a list of ten and then refined:

- **Intents** — every foe declares its next action and its mark at the end of its turn, shown over it,
  under its target, inside a marked area and on the mini-map, and holds to it (RPG.md, Intents).
- **Positioning** — Engagement, Screening and Flanking, one rule every unit fights under.
- **Break** — Nightmare poise worn by weakness, Flanks and criticals, a lost turn when it runs out.
- **Battlefield events** — for bosses and special places only; the Leviathan's wave is the first.
- **Reserve** — the light version of tempo, as an amulet passive (the Hourglass Charm).
- **Packs that stand their ground** — every foe visible in the world, the fight triggered by
  distance on the pack's own spot, the court turned to the party's approach; the roamers are gone.
- **Foes that think together** — the Wraith's own strike, and every foe planning around what its
  allies have declared.
- **Positions as tags** — Engaged, Screened and Flanked are Conditions, shown on every plate.

The grass and rock pass (September 2026) delivered, from Roberto's notes on the open water:

- **Waves that break in pieces.** A second train of waves crosses the first at an angle, so crests
  heap and break where they meet; the roller rides only the crest, torn ragged; foam is grainy
  blotches instead of white curving lines, and never cracked like ice.
- **A beach the sea has touched.** Where a wave drained the sand stays dark and soaked for seconds,
  with a thin line of foam left at the top of its run.
- **Grass made of blades**, after Ghost of Tsushima and Breath of the Wild: every blade a curve
  bent in the shader, gathered into clumps and meadows, rolling in the wind, pushed aside by
  every body's legs and springing back; weed on the river's bed, lying with the current, and
  seagrass on the shelf, swaying with the waves. Far fewer pebbles in the river.
- **A coast that slopes away.** The beach runs on under the sea as a shelf easing down to 0.9 m
  before the drop, so the land does not just end.
- **Sand that reads as sand.** Grain in three sizes instead of combed lines; prints with a narrow
  rim, barely darker than the sand round them, and grains kicked up that fall back and settle.
- **Rock that reads as rock.** Mesas and buttes with a talus, a bench and ledges, cliffs no longer
  toothed along their edges, bedded and fluted sandstone with only some joints open, boulders
  fallen round every formation (solid when big), and no more self-shadowing blotches on a cliff.
- **The painted look retired**, at Roberto's word: it smeared the detail this pass adds.
- **What it costs:** medians of 10.1–10.5 ms a frame on the dunes and at home, 12.3 on a grassy
  bank or among the boulders, 13.9 on the coast.

The colour and life pass (September 2026) delivered, from Roberto's notes on the grass and rock:

- **Grass that is a field, not tufts**, laid the way Breath of the Wild and Ghost of Tsushima lay
  theirs: tiles of blades kept round the camera, each blade deciding on the GPU from the ground
  map whether it grows, so the grass is one carpet as thick as the ground says, rolling in the
  wind with a sheen, for 1.1–2.3 ms where it fills the view. Root shade and sky-facing tips after
  hexaquo's Godot grass series.
- **Life that branches out from the water**: a lush band by every bank, veins forking out from it
  through a band of dirt and gravel that the sand swallows, and the right of the island left to
  bigger dunes and sand, one rock cluster moved off it.
- **Grass spreading from the Tower** in forking channels, the shape lightning leaves on the sea.
- **Trees** along the river and by the oasis, swaying in the wind (placeholders).
- **Pillars of stone**, square columns at different heights packed together, in two clusters.
- **Rock without stripes**: no bedding lines or ledges, one crack where there were eight, grit and
  lichen, back in the dark violet Roberto liked, and the soil and dirt the same violet. Brighter,
  more saturated grass, and a little more saturation overall.

Declined in that pass: nothing. Tried and dropped along the way: warm, ochre rock (Roberto
preferred the dark violet) and a Voronoi of clumps in the grass shader (half a millisecond for
what two noises give).

The brushwork pass (September 2026) delivered, from Roberto's references (a Godot user's painterly
terrain, Maxime Heckel's painterly shaders, cyn-prod's stylized paint shader):

- **Brushwork, shelved**: several tries at painterly sand — strokes, raised impasto, the desert
  laid in giant strokes, dashes, and last the dunes brushed with bristle marks. Roberto found the
  plain, grainy sand looked better; the last try stays in the code, off by default, behind the
  Brushwork look toggle, to come back to.
- **The ground painter**: rock, damp and life painted straight onto the ground in the editor,
  shown at once, one undo a stroke, saved to the ground map; green grass springs up wherever life
  is painted on thick.
- **The river weed and seagrass are blue**, like the Tower's grass.
- **Where the white desert lies**: dead centre of Roberto's continent map, a region of it; the
  full map is a later pass.

The desert pass (September 2026) delivered, from Roberto's notes on the colour and life:

- **This island is a desert again**: white sand, lakes, the river and the formations, with soil
  only in the river's bed and on its immediate banks. The green meadow and its soil were not the
  look here; both stay in the code for a greener part of the map.
- **The procedural trees and pillars are gone**: mountains and trees will be Roberto's own
  meshes from Blender.
- **The Tower's grass is blue** and lies on the sand, not on soil: its channels curl round the
  Tower, half encircling it, and are half buried where the sand has drifted over them.
- **No flashing when moving**: the camera's veil now looks along five rays and waits a moment
  before bringing a faded body back, so walking round the Tower no longer fades it in and out;
  and the grass field's tiles are never physics-interpolated.
- **What it costs:** 9.9–11.0 ms a frame everywhere inland, the Tower's grass 0.7 ms of it; 14.1
  on the coast.

The continent pass (September 2026) delivered, from Roberto's brief for two new biomes:

- **A continent of three regions** on one 2 km heightmap, the ground map's alpha saying which:
  **the white desert**, twice the old island's width, with dune fields, crescent dunes, four dry
  lakes crusted with salt, seven pools, a river and six clusters of rock; **the mountains** off to
  its left, rock cut by three trails that open into seven basins, two with tarns, the walls
  beside a trail kept low enough for the camera to see over; and **the forest** wrapping round
  their far end, lush hills and two rivers falling to the sea in white cliffs with coves of sand.
  The retired generator ran as ten processes, about 45 s.
- **More sand in the desert**, after Journey, Uncharted 3 and Assassin's Creed Origins: sand
  streaming off the dunes' crests in the gusts, veils driven over the flat, dust devils wandering
  the open sand, and slip faces giving way underfoot.
- **Golems lying in wait**, after the reference project's: packs in the mountains' basins lie as
  boulders among the rocks, off the map and breathing, and rise to run the party down when it
  comes near.
- **Rock meshes for the rock**: CC0 photoscans from Poly Haven stand as the desert's formations,
  the mountains' crags and the rocks under the sea cliffs, wearing the project's own stone.
- **A Mediterranean forest**, CC0 models from Quaternius tinted by kind — stone pines, holm oaks,
  olives, maquis — its floor covered in grass, ferns, weeds, clover, flowers, mushrooms, roots and
  fallen wood, all placed by rules in cells round the party (Horizon Zero Dawn's way), trees
  casting dappled stand-in shadows and thinning between the camera and the party.
- **Each region sounds its own**: an ambience bed each, and footfalls on stone and grass read from
  the ground map.
- **What it costs:** the desert about 14 ms a frame as before, the mountains 15–17, the forest's
  cliffs 17.6, **the forest about 23 ms** — over a 60 Hz frame, and the first thing to fix (§7a);
  2.7 s from load to the first frame.

The world pass (September 2026, the `world` branch) delivered, from Roberto's notes on the
continent:

- **A camera he can turn**, lower, showing the land almost to the horizon (Z/C, L1/R1, a
  right-mouse drag, the right stick); walking and the corner map turn with it.
- **A lighter night**: brighter ambient, softer shadows, less contrast, more colour, ambient
  occlusion off by default; the forest bright and its floor all grass, BotW-style, the flowers and
  shrubs smaller; the rock lighter and blended into the ground at its foot; the water purple.
- **Mountains worth walking**: wide valleys with a visible path and grassy verges, gentle walls,
  big basins for the golems, crags kept off the paths; the ground everywhere outside the desert
  kept plain (earth, a green floor, packed-dirt paths), the trail stones gone.
- **Water that leaves you wet**: bodies darken and gloss below the waterline, carry it onto the
  sand as wet prints and drips, and dry in time; reflections give back only what stands above the
  water, and what is under it wavers.
- **Everyone at the tower**: a new run marches the Dreamer with three of the Humans (Aeron,
  Elinor, Idris), the ones with kits of their own; the other 21 wait in the hall with the Healer.
- **Maps**: the corner map round, 400 m across and turning with the camera; the pause map zoomed
  and dragged like an image program's hand tool.
- **The pause menu muffles the music** instead of stopping it.
- **Steadier moon shadows**: the dunes' self-shadowing no longer crawls with the camera.
- **What it costs** (vsync and occlusion off): the desert and the trails 15.4–15.9 ms, the coast 18,
  a grassy basin 19, the meadows toward the forest 23, **the forest 26–29 ms**.

Then, from Roberto's second round of notes on the same branch:

- **No blown sand**: the dust devils, plumes, veils, the sand's streamers and the dust motes are
  gone; the sand kicked up by a step starts on the ground and stays low and soft.
- **Rock meshes are solid and whole**: closed convex collision (nobody walks into one) and drawn
  from both sides (no holes when the turned camera sees a scan's back).
- **Blue grass only in the desert**: the river weed and seagrass turn green outside it.
- **White mountains**: limestone rock and a light earth, like a Mediterranean coast.
- **Breath of the Wild grass**: one blended field over the mountains and the forest, blades lit as
  the ground and coloured in drifts, over a floor of the same green.
- **The camera is the mouse's and the right stick's**, turning and tilting; the pointer hides while
  exploring, and the pause button is gone (Escape or Start opens the menu).
- **Smoother borders** between the regions, in the land, its colours, its grass and its plants.
- **No wall across a path**: trail beds join at their meeting points and blend where they lie
  near each other; the probe walks every path.
- **What it costs**: the desert 12.2 ms, the mountain trails 13.1, the coast 13.8, a basin 15, the
  meadows 18.8, **the forest 23.7 ms** (with the old, higher camera).

The Amalfi pass (September 2026, Roberto's notes after the second round):

- **The Amalfi Coast and a classical Mediterranean wood**: grey, weathered limestone laid from a
  photograph on every rock, scrub over the mountains' slopes, stone pines, cypresses, holm oaks and
  olives over maquis and rosemary, the tropical-looking plants and the dead trees dropped, pale
  pebble beaches; researched from photographs, satellite views and the UNESCO site's notes
  (TERRAIN.md).
- **A higher continent on rocky sides**: the sea 8 m lower, the coast a rocky side rounding over
  into scrub and rock with limestone faces along it, coming down to the sea only at beaches.
- **Grass whose every tip ends light**, parting only in the wind or where something walks.
- **An Elden Ring camera**: low behind the party, the leader low on the screen, tilting down to the
  feet to show the sky, its arm kept out of the ground; the see-through only when something solid
  hides most of the party, which also ended the half-drawn, ghostly rocks.
- **Jump, slide, swim**: Quaternius's CC0 animation libraries retargeted onto every humanoid;
  sliding outruns walking down a slope; bodies lean into climbs and back on descents.
- **A lingering party** that stays put when the leader idles, runs after them when left behind, and
  can be talked to (placeholder banter).
- **An ethereal night**: a little darker and cooler, bloom, a moon, volumetric haze, fireflies,
  polished armour; TAA as a look (Smooth edges), since replaced (below).
- **Life**: flocks, fish, frogs and fireflies; owls calling from the trees; a forest bed with no
  birds on a loop; the sea heard from its breakers.
- **Battles with cards and no ambush**: each action a card saying plainly what it does, its keywords
  explained beside it; the party in a gentle arc, the enemies 12 m off.
- **What it costs** (1600 × 900, TAA on, a noisy measure on a Mac that throttles windows it is not
  showing): the open desert about 17 ms, a salt pan about 30 (its crust shading), the forest about
  45–50 ms; the lower camera sees far more of the land, most of all of the forest (§7a).

The closing pass of the world phase (September 2026, Roberto's last notes on it):

- **Solid rock**: every scanned formation was an open shell, one face of a rock with no back or
  bottom, so from behind it showed as a half-drawn sheet that seemed to let walkers inside; each
  is now sealed by domed, smooth caps in its own stone (`PropMesh.caps_of()`).
- **Stars that stay**: TAA put the stars out whenever the camera turned (it clamps each pixel to
  its neighbours, and a star has none of its colour) and let them creep back once it stopped;
  Smooth edges is SMAA now, which keeps them and costs less.
- **A moon with a face**, tried and taken back: the craters cost the moonshine half its glow.
- **Idling in character**: a lingering companion no longer talks or turns to the others; each
  works through looping poses of their own (a placeholder set per vocation, overridable per
  Character: guard, shield, squat, a crouch ready to spring, a spell held, a torch or a lantern,
  kneeling, arms folded), on a clock of their own, looking their own way.

The combat branch, first round (September 2026, the `combat` branch), from Roberto's notes after
the world phase:

- **Commands round the character**, after Clair Obscur and Persona: Spell, Action, Defiance and
  Item in a ring round the acting ally, following them on screen, with End Turn beside it; a
  command opens a **column of wide cards** down the left, one action each, its keywords explained
  beside it, and nothing the player reads covers an enemy or its Life bar.
- **A camera that moves with the choosing**: over the shoulder for the ring, turned aside and
  drawn back while a page is open or an action is aimed so the enemies stand clear of the cards, back
  over the shoulder leaning at the target as the action plays.
- **Readying and aiming**: a picked action is held in a looping pose (crouched for an Action, a hand
  out for a Spell, a shield up for a Defiance), the actor turns to face the target, a red mark sits
  on the target's chest (blue on a friend), and every direction walks the aim while the menus let
  go of the focus; WASD now walk every menu in the game.
- **End Turn ends a turn**, and nothing else: a turn with nothing left to spend waits for it.
- **Defiances like any action**: readied at any point of a turn, one at a time, leaving the turn
  going; still paid only when enacted. The AI plays by the same rule.
- **Intents without the arrow**: the words over the foe, and an alert over the card of whoever
  it names; the line on the ground and the red ring are gone.
- **Moving about**: jumps a little higher (about 1.3 m); **a dash** on Shift / Circle, in mid-air
  too, dropping into a slide on a descent; **holding it runs** half again as fast, sprinting; the
  jump, the landing, the dash and the slide heard as themselves, not as footfalls.
- **Swimming**: shoulders always over the water; a swimming companion never lingers or talks.
- **The corner map** flush in the top-right corner, with a setting to hold it still, north up, an
  N on its rim and the party drawn as an arrow.
- **Tidied**: the `ends_turn` flag nobody used, `Battle.can_act()`, the `acted` note, the intent
  line and the threat ring are gone; the `poise` pose no longer floats (its clip was a mid-air
  idle, which lifted a lingering rogue off the ground too).

Declined in the grass and rock pass, with the reasoning written down: **sand as geometry** — a blank terrain
with clumps of sand laid over it for the texture. At the game's 30 m camera a grain, or a clump,
is far smaller than a pixel, so geometry would cost a great deal to draw what the shading already
draws; Journey's sand, the reference for it, is all shading (grain normals, specks, glints,
ripples). The heightmap stays the shape, and the look stays in the ground's shader.

Declined there, by Roberto: abilities tied to where the caster stands (too much taken from the
player's freedom) and objectives beyond the fight for ordinary battles (kept for gimmick fights
and special bosses).

Declined in that pass, with the numbers written down: caching the per-frame work. The whole script
side of a frame measures 0.14–0.34 ms against a 16.7 ms budget, so the caches would have bought
hundredths of a millisecond in exchange for cache-invalidation bugs. **`Tactics.plan()` at 414 µs a
call is the one real hot spot** and wants its own pass with before-and-after timings.

**The best-practices pass** (September 2026, on the `combat` branch), a review of the whole
codebase against the engine's own guidance: GDScript warnings at zero with typing enforced by
the engine; saves and settings written so a crash cannot tear them; every hold on the player
owned by whoever took it; a controller coming loose pauses the game; the walker's states typed;
one sound a key a frame; scenes loaded on a worker thread behind the fade; the battle's site a
class of its own; what a combatant is kept apart from how it looks; monitors of the game's own
in the debugger; denser grass for what it cost before; the ground's cells streamed ahead of the
party; **a string table** for every word a player reads, rules text built as whole sentences,
and a language setting; and the companions under their final names.

**The mechanics rework** (September and October 2026, GAME.md as Roberto rewrote it): Energy,
Spells and Defiances gone; every action paid in **Power**, refilled each turn, with **Essence**
turning one into its empowered form and **Guard** taking a share off every blow; nothing rolled
but criticals; elements that do nothing until a fourth stack **bursts** them into a blow and a
Condition, in place of the reaction table; **enemies declaring their whole turn**, each step
worked out on the field the one before leaves. Round it: the pause menu as an overlay over the
running world, pages chosen from it; a title that is the world itself, the last party standing
on a ledge; the battle's commands on **a screen standing in the scene beside the acting ally**,
the camera finding by search the shot that keeps every enemy clear of it; aiming with nothing
else on screen, Empower a toggle on the menu; Nightmares on the mannequin in black; heads that
turn to what matters; a Party page of portraits, flip cards and five ring slots, an Inventory
with a reel of Characters; **actions acted out** by how they are delivered (a run in and a
swing, or a cast and a bolt), staged as marks on a clock; and the four Humans' own Actions as
CHARACTERS.md writes them.

**The kit rework** (October 2026, Roberto's shape): no Attack; a Character's own Actions (four at
most), Skills on a page of their own (two from the class, one from each archetype), and Passives
(two from the race, one from each archetype), so a full character has four of each; the races'
Passives and the classes' Skills built as KITS.md drafts them, the archetypes' Skills as stand-ins
under their drafted names; the Conditions cut to the ten the bursts leave, Broken and the
characters' own; elements laid on enemies only, a burst's Condition going by its nature (a boon to
the burster, a harm to the target) and Light healing its burster; a battle menu of three pages of
four, taken with 1 2 3 4 or Square Triangle Circle Cross, the same key again committing, Q and E
(L1, R1) walking the aim, every key named for the device in hand, a keyboard and a controller able
to do exactly the same. With it, a pass over the combat code: a unit's scores, passives and worn
totals worked out once and kept instead of walked a thousand times a plan; the allies' claims
worked out once per sitting; a typed `EntityState` for the planner's play-out; Conditions landed
through one function by the runner and the planner alike; the per-frame preview, the body hover,
the missed blow, the never-won reward, the unused rule hooks and the turn notes gone; the enemy's
turn capped; the hit-stop always undone.

**The ways of playing** (October 2026): the four archetypes whose Passive is a creature or a
shape, in the fight and in the world, each on a placeholder every Character is to replace — a
Knight's mount (a horse) with Life of its own and a charge, ridden in the world with a horse's
turns; a Hunter's companion (a lion, on a wolf's model) biting whoever she strikes and set on an
enemy by Sic; a Summoner's creature (the mannequin in magenta) as a fifth in the line with its
own turns, called back by Call; a Druid's shape (a stag) taken by Shift and, in the world, at the
feature key. With them: a `Beast` and a `Creature` for anything four-legged, riding as a pose
over every clip, a third kind of combatant, a record for a state changed, and the line that
stands closer for five.

**The feel pass** (October 2026): a jump back from a melee blow and faster runs, hit-stop on
every blow, everyone facing their enemies as the fight opens, the camera further back, packs that
run on their legs, a sprint that steps quicker than a walk; a sound for every press on every
screen and unique ones for unique buttons; an antialiasing picker, an Ultra tier with global
illumination, indirect light and reflections; and "deed" gone from the game and the code.

**The last of the combat pass** (October 2026): riders sit on the horse's back, and mounts,
shapes and a Hunter's animal swim instead of vanishing or walking on the water; the acting ally
stands at the bottom left of the frame; an answer to a Mark made from beside the enemy is a
second swing, not a bolt from an empty seat. **The graphics page is the options a large game
offers**, one picker each (render resolution, upscaling, antialiasing, texture filtering,
shadows and their filtering, ambient occlusion, global illumination, indirect light,
reflections, fog, draw distance, bloom, brushwork, vertical sync, a frame-rate limit), the four
tiers presets over them and Custom once one is moved; **Ultra costs 16.7 ms on the M4 where it
cost 26.1**; and temporal antialiasing is gone, with a floor on how narrow a star is drawn, so
the stars neither go out nor blink.

**Progression, to SOURCE.md** (the `progression` branch, October 2026): the fight and the sheet
rebuilt to SOURCE.md. **The turn** is one Action, Defend or an item, and an Action that bursts an
element or Breaks a Nightmare earns a follow-up; bosses act twice. **The pools** — Life, Guard,
Power and Essence — are spent across fights, half of what a fight cost coming back after it, Defend
winning a barrier and a Power back, rest all of it; any Action may be empowered, in its own form or
the default way. **Identities** in place of classes, archetypes, Skills and race Passives: twenty
Characters and the Dreamer, each with two affinities, starting attributes, a Passive and four
Actions, written from SOURCE.md with their numbers mine where it gives none, and fifteen Conditions
of their own. **The web of principia**: 323 nodes laid out in code from a template a wedge, ten
principia with their gifts, notables and keystones and the bridges between them, two Trait points
a level from 0 to 20, taken on a page of its own in the pause menu. **Bodies and stances**: the
beast (and the mount), the creature (with Brood, Titan, Exoskeleton, Soul Bound and Regrowth), the
shape (with Second Skin) and the decoy, each a gift's. Falls scar a random attribute. The
Nightmares' numbers set again for the new economy. Saves go to version 12, carrying a version 11
Character to an Identity.

**Godot 4.8** (the `update` branch, October 2026, on 4.8 dev 7): what the new engine gives a
3D game, taken where it improves this one. Contact shadows as a graphics option (Short at High and
Ultra), the forest's crowns and grass shading themselves; multi-bounce ambient occlusion, so the
white sand and the limestone no longer darken like black in a crease; leaf sheets whose mips keep
their coverage, so a crown no longer thins to sticks as it draws away; the battle's bolt drawing a
`Trail3D` streak; footsteps kicking up the ground's own colour; every physics query through
`SpaceQuery`, into reused results with typed answers; and the platform's fullscreen key through
the saved setting rather than behind it.

Retired by design changes: classes, archetypes, Skills, race Passives and trait trees (SOURCE.md's
Identities and web, October 2026); End Turn (one Action a turn); Power refilled every turn; scars
that heal into traits (scars are permanent now), fragments as a
currency (Sora replaced them), tower facilities bought with the tower level (the Merchant and the
Smith join through quests), and sprite animation (the game is 3D now).

---

## 1. The rest of the move to 3D

1. **The model pipeline** — M now, waiting on the first model. The groundwork is in: `Avatar`
   wears a Character's `model`, every model imports onto Godot's humanoid skeleton through a bone
   map, and one shared set of clips plays on all of them (`assets/models/mixamo/SOURCE.md`). What
   is left is Roberto's first rigged character from Blender (glTF), a Mixamo-style export guide for
   it, the battle clips (`strike`, `cast`, `fall`, `cheer`) from Mixamo or his own hand, and models
   for the Nightmares, who wear the mannequin in black until they have their own, and for the
   mounts, companions and shapes (a horse, a wolf and a stag stand in).
2. **Roberto's terrain, then streaming.** The pipeline exists (architecture §15a): his terrain is a
   drop-in replacement of `world/terrain/maps/height.exr`, `ground.png` (its alpha the region), the
   rivers' courses and the rock meshes' layout — S, whenever he has one, plus re-rendering the map
   sheet and moving the few probe checks that name places on today's map. The sea follows
   whatever coast it has. **Streaming** — L — waits until the world outgrows one file: today's
   2 km a side loads in 2.7 s and holds 16 million heights, so the line is about 4 km a side. Then
   the heightmap is split into cells loaded around the party, with packs, relics and buildings as
   spawn markers per cell and their state kept in the save by key, as today; the trees and plants
   already stream (the Scatter).
3. **The Tower's own meshes, and furnishing its floors** — M, Roberto's: the Tower now stands in
   the world as a round building of eleven floors, a Greek ground floor of columns and four
   doorways and ten storeys over it, walked up by stairs winding round its wall and a lift, with no
   scene changing (architecture §16). It is generated in code as a placeholder (`TowerBuilding`),
   its halls bare stone. Roberto's own building replaces it, keeping its plan's numbers
   (`floor_height()`, `stair_span()`, `walkable()`) or giving new ones. KayKit's dungeon kit holds
   furniture for the floors (`assets/models/buildings/SOURCE.md`); a **decorating feature** —
   placing objects floor by floor — would need a placement mode, a catalogue of props and their
   places on the save, and the residents' posts would then step round them (`Tower._posts()`). The
   **mirror** on Floor 1 waits on changing how the Dreamer looks.
4. **Sound** — the `AudioManager` boots with CC0 placeholders for every key it calls, crossfades its
   music, runs an ambience bed per place and plays per-material footfalls
   (`assets/audio/SOURCE.md`); what is left is **real audio and a mix**, which is Roberto's.
5. **Battle staging** — built on the mannequins: the walk-on, the victory beat, the run in, the
   swing, the hit-stop, the jump back, the cast and its bolt. What remains is the real models and
   their clips. The **timing seam** is in place — the runner asks `EntityView.action_time()` for
   the length of the action's animation and sets every moment of the action by it as marks on the
   job's clock (the run in, the blow part of the way through the swing, the jump back;
   ARCHITECTURE.md §8), so a real clip only has to be as long as it is. The placeholder moods
   live in `Avatar.play_mood()`.

## 2. Dialogue, NPCs and quests — M–L

The presentation, linear lines, NPCs with a trade and recruiting by a talk exist (architecture §15,
§17a). GAME.md's NPCs also **hand out quests**, which do not exist yet: still to port from
`vanquish-all-evil` are choices, flags that gate them, quests with steps (the Journal page is waiting
for them), key items that open things, and a first line per Character written by Roberto. The
**Merchant** and the **Smith** were to arrive through their questlines; until quests exist they
stand on the Tower's Floor 1, over the ground floor. Recruiting is a talk today; with choices it can ask first.

## 3. Balance review — M, requested, **waiting on Roberto**

Now due: SOURCE.md's kits and web are in, and most of their numbers are mine (the Identity Actions'
damage, the minors, the bridges, the Nightmares' new Life and Power). The economy changed under
them: with pools that last across fights, how far a party walks between rests is the real budget,
and nothing has measured it yet. The difficulty of a fight still comes from **which foes are in
it**, never from scaling.

When it runs: a full pass over the Identities, the web's Traits, rings, elements and their bursts,
empowered forms, the pools between rests, Nightmares and encounters, with simulated fights (the probes can autoplay hundreds of battles headless) and a
written proposal for Roberto: expected damage per turn, time-to-kill, pool budgets per rest, and the
outliers.

## 4. Make the battle deep before making it big

**Combat is combat** — Roberto's call: no objectives beyond the fight itself for ordinary battles.
`ObjectiveEliminate` and `ObjectiveWipe` are all the goals there are. The depth now comes from the
kits, the elements and their bursts, and what the enemies declare, rather than from where anyone
stands.

- **Harder foes further out** — M, and **authored, not scaled**: new Nightmares and new encounters
  placed deeper in the sands, each with its own Actions. The brains are ready.
- **Elites and affixes** — M, the cheapest content multiplier: a modifier rolled onto a pack
  (Scorched, Warded, Swift, Hollow), chosen per encounter rather than per metre.
- **Pack leaders** — S, on top of the brains: a foe whose fall rattles the rest of its encounter.
- **What the bodies still lack** — S to M each: a mount that waits where its rider left it, and a
  glide; a beast that digs and bristles at a pack lying in wait; a creature sent ahead; a shape
  that climbs or glides; a kit of its own for a creature, in place of its owner's dependable
  Action; a decoy with a body of its own in the world; hooves' prints in the sand (a mounted or shifted body leaves none); a swimming clip
  for each animal (they paddle with their walk, slowed).
- **Models and animations for every body** — L, Roberto's and an artist's: every character who can
  take a gift needs its beast, creature, shape or decoy (a horse, a wolf, a stag and the magenta
  mannequin stand in).
- **Effects as parts** — M: `Ability` is a fixed pipeline of some seventy optional verbs, and the
  web's Traits that act at other moments live in rule hooks. If SOURCE.md keeps adding verbs, an
  action composed of small effect resources, each writing into the Outcome, would pay for itself.
- **Questline Actions** — S each: SOURCE.md gives a Character Actions past their Identity's four
  through their questline (`Character.gained_actions`, eight at most, a second page in the menu);
  none is written yet.
- **Outfits** — M, with the models: GAME.md makes armament and armor part of a Character's outfit;
  today an outfit is a name (`Character.outfit`).
- **Battlefield events for bosses** — S: retired with the areas; a boss that acts on its own is a
  rule on a Nightmare now, not a marked area.

## 5. A world worth walking

- **Landmarks with choice cards** — M: small events with two or three outcomes, reusing the omen
  pattern.
- **Regions** — M–L: the desert, the mountains and the forest exist, each with its own ground,
  dressing and sounds, and the golems are the mountains' own Nightmare. What is left is each
  region's own Nightmares, loot and hazards, danger rising with distance from the tower.
- **Pack ecology** — S–M: the packs wander, patrol and chase now; next is migrating, fighting each
  other and respawning.
- **Map fragments** — S–M: the aerial sheet and its pins exist and show everything; the Elden Ring
  version hands out map pieces as items and only reveals the bands the player has found, which is a
  `SaveData.mapped` set and a mask over `WorldMap`.
- **Legibility** — S: compass markers, fast travel between cleared landmarks.
- **The day as pressure** — M, a design call: growing packs, sandstorm days, a threat that
  advances on the tower.

## 6. Characters and gear

- **Roberto's review of the Identities and the web** — the twenty kits and the Dreamer's are
  SOURCE.md's in what they do and mine in their numbers, and so are the web's minors and bridges;
  the ones where I read SOURCE.md one way of two are listed in the report of the `progression`
  branch. Every action is one `.tres` on `Ability`, every Trait one `WebTrait`.
- **Portraits for the new Characters** — Roberto's; those without art wear the blank face.
- **The starting rings** — SOURCE.md gives some Characters a ring to start with; most are not
  placed yet.
- **Bonds and banter** — M: companions who fight together gain small battle benefits and lines.
- **More rings** — S: three placeholders today; a ring is a passive and a tier.

## 7. Feel, sound and readability

- **Sound** — M: placeholders play for every key, the plumbing (crossfades, beds, footfalls) is
  done; real sound design and a mix are open, and the three ambience beds are synthesized stand-ins.
- **A proper theme and tooltips** — S: the `Theme` resource exists (`interface/skin.tres`); hover
  help everywhere does not.
- **Accessibility** — S: a page of its own is built (architecture §17: colour vision corrected
  over the whole screen, screen shake, hit stop, running kept up after a dash, the camera
  inverted, the language). Left: text size (the layouts are fixed to 1080p and would need
  checking at every size), shapes or patterns beside the pool colours, faster battle beats.
- **A conlang and an alphabet of glyphs** — L, **optional, and near the end** (Roberto, October
  2026: a heavy to-do that gives the game more flair, and will not come round for some time). A
  language of the world's own and a script to write it in, for inscriptions, the Tower's
  carvings, ornament in the drawn layer and perhaps names. The language and the glyphs are
  Roberto's to make; the engineering is small once they exist: the alphabet built into a font,
  so any label or carving takes it as a face of its own, and the places that would show it.
  Nothing waits on it, and nothing built meanwhile needs to leave room for it.

## 7a. Graphics — Roberto's, and wanted generally

**Eleven passes are done** (see *Already built*; the last, the Amalfi pass): the ground, the sea, the light, the fog, glow on
purpose, dust, a vignette and the rim, on a placeholder island, and then a
pass on Roberto's notes: water that fades into the deep instead of going black, foam that looks
like foam, waves crashing on whoever stands in the surf, reflections that read, the water
answering each limb, soft sand that caves and is kicked up, fertile soil by the water and stones
strewn by the rock, grass by the water, waves crashing on any rock at the waterline, and the
Leviathan pushed out past 17 m; and then the grass and rock pass (blade grass, weed and seagrass,
waves that break in pieces, a soaked beach, granular sand, bedded rock and boulders, the painted
look retired); and then the colour and life pass (a grass field laid on the GPU, veins of life
off the banks, the Tower's lightning grass, trees, pillars of stone, dark violet rock and soil);
and then the desert pass (the meadow, trees, pillars and soil taken back off this island, only
the Tower's blue grass kept); and then the brushwork pass (the ground painter and blue weed; the
painterly sand shelved); and then the continent pass (the mountains, the forest, the rock meshes,
the scatter and the desert's blowing sand). Every value is a
placeholder in an inspector — the ground in `world/terrain/surface.tres`, the water in
`world/terrain/water.tres`, the lights and fog in `world/night.tscn`, the vignette on each place's
environment, the plants in `world/terrain/flora/`, the rock in `rock.gdshaderinc`'s uniforms (on
the sand, copied to every rock mesh), the Tower's growth on `Growth`, the rim in `characters/rim.tres`, the
trees and plants in `world/terrain/scatter/` — and the taste is his. **Still open**:

- **The frame under the Elden Ring camera** — M–L, first: the camera that looks toward the horizon
  sees several times the land the high one did. The forest runs about 45–50 ms a frame at
  1600 × 900, the open desert about 17 (a salt pan 30), against 16.7. Measured by hiding one layer
  at a time: the terrain's shading is the largest single cost (about 17 ms of the desert's frame;
  a flat material there draws it in 15), then the scatter (about 14 ms in the forest), then the
  terrain's shadow pass in the forest; the cascades (four or two) cost about 3 ms, as TAA did before
SMAA replaced it. **The graphics options pass re-measured the Tower's frame only** (architecture
§4, Settings): there the cost is the lines drawn, the shadow map's size and the screen-space
lighting, and drawing the ground last, a depth-only ground in the shadow pass and a slower
light update saved nothing; the forest was not measured again. In
  order of what they would give: **a far path for the ground's shader** (past a few tens of
  metres skip the ripples, grain, specks, stones and salt plates, which are finer than a pixel
  there anyway, and the limestone photograph); **impostors**, a tree past about 40 m drawn as a card
  baked from its model; the terrain casting shadows only near the camera; and Roberto's own trees
  built to a vertex budget. Entering a region first time also stalls for its pipelines; warming
  them at load (a hidden frame of every material) would hide it.
- **Ambient occlusion is off under Ultra** — it darkened what the lighter night was meant to
  lift, and alone it pays for the normal prepass (2 to 5 ms at High; beside Ultra's other
  lighting, a quarter of a millisecond). It is an option of its own on the Graphics page.
- **Left from the graphics options pass** — S each: whether the faint stars still blink in play
  now that each is at least a pixel wide (Roberto's eye; the floor is one number, `STAR_FLOOR`);
  the same floor for the stars the water gives back; motion blur, film grain and depth of field,
  which were not added; and ideas read off the code and never measured — hiding the sea's sheet
  inland (it copies the screen every frame), choosing the grass's tiles a block at a time when
  the camera turns, and idling the ripple and print simulations when nothing has touched them.
  **The depth prepass stays on**: the one run with it off ended with the Mac restarting.
- **A fight starts dry** — S: a wet walker's battle unit is a fresh body; carrying `wetness` over
  into the fight is a copy at staging.
- **The regions' looks and numbers** — Roberto's: every colour, density and size in the scatter's
  kinds, the region colours in `sand.tres` and the salt are first guesses, tuned only so each
  reads at the game's distance.
- **Placeholder names** — Roberto's: the Golem, its Stone Fist and Rockslide, the Golem Ambush,
  and the ambience beds (synthesized; the forest's with CC0 crickets), the owls' calls and the
  frog's croak (synthesized) and grass footfalls (Kenney, CC0). The tree species are
  what the models are tinted to suggest, not names in the fiction.
- **The continent's layout** — Roberto's: where the regions, trails, basins, rivers and pools lie
  is a placeholder for his map; the generator prints where it put everything, and the golems and
  pools are placed from it. Recruits, NPCs, relics and the other packs still stand in the desert.
- **More than four kinds of ground** — S–M, waiting on Roberto's map draft: the ground map's four
  channels are spoken for (rock, damp, life, the region), and the region changes what the other
  three mean. A fourth region is one more band of the alpha; a new kind of ground within a region
  is ground layers as data (below).
- **Painterly sand, again** — M: the brushwork is shelved behind its toggle; the plain, grainy
  sand stays until a painterly look beats it.
- **The continent** — L, Roberto's map: a placeholder continent stands now (the desert, the
  mountains, the forest); his map replaces it, grasslands and lakes included, each biome a region
  the ground map and the painter can lay; its scale is to be set for walking, not the map's km.
- **Ground layers as data** — M: today the painter's layers are the ground map's four channels,
  drawn by one shader. The painterly terrain it follows makes each layer a resource (its icon, its
  own material, its foliage), so adding a ground is adding a file; worth doing when the map brings
  more grounds than four.
- **Mountains and trees as Roberto's meshes** — M, his: they replace the CC0 stand-ins file by
  file through a `world/terrain/scatter/` kind, or as an authored placed mesh — and may wear the rock shading laid on in the world or bring
  their own textures. A tree wants a few LODs and a vertex budget (the forest's frame, above).
- **Real water and splash audio** — S, Roberto's: the waves on the shore and on rock are CC0
  recordings; the splash on a body and the wading steps are still synthesized noise placeholders
  (`assets/audio/SOURCE.md`).
- **Camera feel on hits** — S: a flash, a colour shift or a slow beat on criticals.
- **A colour grade per place** — S: the hall is already warmer than the sands; a real grade is a
  lookup texture on each environment.
- **Footprints** — M: the party printing into the sand behind it.
- **The shore field on the GPU, or baked** — S–M, before streaming: the sea's distance from the
  shore is worked out on the CPU at load (the sea's whole setup takes 0.16 s on today's 2 km map,
  in 4 m cells), which grows with the map's area. A jump-flood pass on the GPU, or a file baked
  beside the heightmap, keeps it flat.
- **Rings that bounce off the banks** — S: the walkers' rings pass under the shore; feeding the
  ground's heights to the simulation would reflect them.
- **The camera and the canopy** — S: the Elden Ring camera's arm stops at the ground and nothing
  else, so tilted low in the forest it can sit inside a tree's crown; a sphere cast against the
  trunks' shapes, or crowns dithered near the lens, would keep it clear.
- **Sitting down** — S, Roberto's: a lingering party stands, squats or kneels in poses per
  leading attribute (`Character.RESTING_BY_LEAD`, or a Character's own `linger_pose`), one held on a loop; the free
  libraries' only sit is on a chair. A sit-on-the-ground clip added to `Avatar.CLIPS` and
  `Avatar.RESTING` as `sit` would seat them.
- **The wildlife's looks** — Roberto's: Quaternius's fish and frog, and flyers that are code-built
  silhouettes; birds with their own flying clips, and more kinds (dolphins far out, lizards on the
  rock, cicadas' noise), when he wants them.
- **Banter** — Roberto's: two placeholder exchanges alternate; the dialogue system takes any number,
  and choosing them by who talks, where and when is a small step.
- **The Leviathan's look and numbers** — Roberto's: today it is a dark capsule standing on the water
  with 999 Life and 40 Guard, and its lurking shape is a placeholder shadow.
- **A river mouth worth the name** — S, Roberto's: where a river hands over to the sea (there are
  three now) there is a short straight seam across the water, softened by the outfall easing its
  water into the sea's level; a sand bar or a delta in the heightmap would hide it.
- **Volumetric haze in battle** — declined for now: the froxel fog washes the exploration view at
  44 m, and the depth fog already separates the far dunes from the fight.

What follows is the list as it was written before the pass, kept for the reasoning.

**Asked for (September 2026): make it look better, across the board.** None of this is blocked on
anything; all of it is blocked on taste, which is his. What follows is what the engine can do that
the game is not yet asking it to, written from looking at real frames.

**The sand is the problem.** It is one flat near-white plane, so everything on it is low contrast —
white area lines had to be pushed past ALBEDO 1.0 to bloom before they could be seen at all
(§ battle borders). Nothing else will look expensive until the ground does:

- **A ground material worth the name** — S–M: a normal map and a little roughness variation so the
  sand catches the light and the shadows have something to fall on. Today it takes light perfectly
  evenly, which is why the whole court reads as paper.
- **Light that is not flat** — S: one directional light with shadows is all there is. A warmer key
  with a cool fill would separate bodies from ground without touching a single model.
- **The night sky is the best thing in the game** — a real shader with stars and a nebula, and the
  sand undersells it. Bringing some of that colour down into the ground and the fog would tie
  the two together.

**What the engine is already set up for and the game barely uses:**

- **Glow** is on (`glow_enabled`, `glow_bloom 0.05`) and only the area lines and hazard effects
  cross the threshold. Hits, criticals, pickups and the tower stations could all bloom.
- **SSAO** is on at radius 2.0 but there is almost no geometry for it to seat. It earns its cost
  the moment there are props and real models.
- **Volumetric fog** is enabled with density 0.0 — on, off, at no cost. A little depth haze in the
  battle would separate the ranks.
- **Screen shake** exists and is used for criticals and falls; there is no hit flash on the camera,
  no colour grade shift, no slow-motion beyond the 0.1 s hitstop.

**Cheap wins with no art at all** — S each: a drop shadow or rim light on the stand-in capsules so
they sit on the ground rather than float; a soft vignette; a colour grade per place (cold sands,
warm hall); dust motes in the world the way the hazards already do particles.

**Waiting on the model pipeline (§1):** everything above is deliberately chosen to survive the
capsules being replaced. None of it is work that gets thrown away when the first real model lands.

## 7b. Open threads as of the rework

Small, specific, and easy to lose track of otherwise:

- **The battle menu names its keys in words** ("1", "Square", "L2") until the button icons arrive
  as art (`Settings.prompt_for()`, which already switches with the device in hand).
- **The Merchant and the Smith stand open.** They are meant to be won through quests; quests are
  not built yet (§2), so for now both trade from the first visit.
- **The planner is timed every turn** (`Tactics.last_plan_ms`, the `plan_ms` monitor): a unit
  plans and declares its whole turn in a few milliseconds, and the combat probe fails over 12.
- **Three authored brains are unwired** — nothing references
  `battle/tactics/{caster,mender,skirmisher}.tres`. They are content waiting for the encounters
  that will use them, not dead code; they stay until Roberto says otherwise.
- **Pushing happens from GitHub Desktop**; the command line cannot reach the remote.
- **The battle's ready poses, the dash, the sprint and the victory pose are library
  placeholders** (Quaternius's clips: a sword block, a pistol aim, a raised shield, a shield dash,
  a sprint, a dance); a clip dropped in `assets/models/mixamo/moves/` under `poise`, `aim`,
  `shield`, `dash`, `sprint` or `victory` replaces each (Mixamo's "Victory" clips fit the last).
  The body turns to face its target; bending a Spell's outstretched arm up or down toward a tall
  or a low one (a look-at modifier on the arm) is a small step if the models want it.
- **Y Bot is not in the repository.** Only X Bot could be had without an Adobe login (the three.js
  examples carry it); Roberto downloads Y Bot from Mixamo (`SOURCE.md`) and the men wear it at once.
  Keep the repository private: Mixamo's terms forbid passing the raw files on.
- **The continent outgrew its props.** Packs and relics stand within about 120 m of the tower on
  a 2 km continent, only the golems out in the mountains; placing them is level layout, Roberto's.
  For this developmental phase no NPC stands in the world: every companion starts on the roster and
  the Healer stands in the tower hall. A pack must stand where a
  fight's footprint (`Battle.FOOTPRINT`) lies dry and gentle from every side, which the terrain
  probe checks for each one.
- **120 Hz screens.** A frame at High is about 9 to 10 ms, inside 60 Hz but not the 8.3 ms a
  120 Hz screen asks; the Graphics page's frame-rate limit (30, 60, 120) and vertical sync keep
  the pacing even there.
- **The map sheet is a photograph** of the ground from above, re-taken by a throwaway render
  whenever the ground changes (last re-taken for the continent pass, in one shot, with the forest
  tinted greener afterwards so the regions read). Once Roberto iterates on
  terrain it is worth a small tool.
- **The arena search costs 11–22 ms** (measured off the water's edge and in the big dunes), but it
  only runs for a pack standing somewhere wet, which the terrain probe keeps from happening. Its
  worst case — nothing gentle within 48 m, all 97 spots weighed — has not been timed.

## 8. Technical foundations

- **Autosave discipline** — built for crossing into another area (a door, or another region of
  the world), a night's rest and New Game, with quick saves on F5 and F9 (architecture §4,
  SaveManager). Left: after a won battle, which would need saving once the fade back has finished.
- **String table** — built (architecture §17b): text goes through `tr()`, `locale/messages.pot`
  is written by `tests/strings.py`, rules text is built as whole sentences, and the language is
  picked on the Accessibility page. Left: the first translation, whenever there is one.
- **Controller support** — built: every menu walks on the D-pad, the camera on the right stick,
  and the battle menu takes the same buttons a keyboard does. Left: rebinding a controller's
  buttons (only keys and mouse buttons rebind today), and button icons.
- **The engine** — Godot 4.8 dev 7, a snapshot at feature freeze: move to the beta and the
  stable release as they come, running the probes and `tests/look.sh` on each. Weighed on the
  `update` branch and left, each worth another look: **texture streaming** (experimental, a new
  import type for every texture, and the M4's memory is shared and not short); **sounds in the
  theme** (`BaseButton`'s `pressed_sound` and kin: they cannot yet say "a press's own sound takes
  the common one's place", nor sound a slider or a picker, and custom controls cannot play them
  until GH-123867 lands); **`resize_font_to_fit`** on labels (it picks any size where the cards
  step through authored ones, and scales `[font_size]` tags against the theme's size, which would
  move layouts already judged); **decals** under the battle's rings (a court stands on ground
  already checked to be near level); and the **Balloon** focus strategy, 4.8's default for
  controls with no neighbour set, which every menu probe passes under and which only a menu
  without explicit neighbours could feel.

---

## If I had to pick an order

Version 0.0.2 closed with the combat done for now (*Already built*). **Roberto's review of the
kit draft** is what the rest of the battle waits on: the other nineteen archetype Passives (§4)
and the balance review (§3) follow as soon as the kits and the numbers are his. **Dialogue and
quests** (§2) are the biggest pillar still unbuilt, and what gates the Merchant and the Smith. **Graphics** (§7a) whenever Roberto wants them, and the button icons with
them. The model pipeline the moment the first model arrives; Roberto's terrain whenever it exists,
since it is a drop-in now; streaming only when the world outgrows one file. The rest follows
whatever Roberto's design asks for first.
