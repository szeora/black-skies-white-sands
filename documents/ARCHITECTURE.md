# Black Skies White Sands — Architecture

The map of the game: every layer, every system, and the contracts between them. Read `CLAUDE.md` for
how we work and the `robertinho-developer:godot` skill for the house style; this document describes
what exists. **The design is `documents/SOURCE.md`** (Roberto's), the single source of truth for
gameplay since October 2026. `documents/ROADMAP.md` is what is built, in order, and what is not.

**The game is an action RPG, and the fight of turns is deleted, not switched off** (Roberto,
November 2026: scrapped for good; the `[Movement]` and `[Action]` branches). Fights are fought in
the world with blows, where a pack is met, and nothing is staged for them. A walker moves and
fights on two machines (§15: stamina, the Base Attack and its combo, the hit and hurt boxes,
lock-on) against packs whose foes strike back, with companions who fight beside the leader; the
leader alone has equipment, the tree of skills (§13) and spells written from the ten Principia in
a Grimoire (§13a). What a fight gives and costs is written into the run by `SaveData` (§14): a
foe's Sora as it falls, a band's reward, and a fall that leaves the Sora carried where the leader
fell.

**Nothing of the battle is left in the tree.** Its scene and phases, the action pipeline, the
formation, the Conditions and the elements, the rules and their runner, the player's control of a
turn, the enemies' tactics and the result screen are deleted, and with them on the sheet the
Identities with their Actions, their affinities and the Passive each carried (`Passive` itself
stays, a skill's and a ring's), the pools (Power, Essence, Guard), experience, scars and the
difficulty. A local branch, `turn-based`, keeps the last commit that had them. What the action
game took from the battle stands on its own now: `Encounter` (`world/encounter.gd`), a
Nightmare's `temper` (a `FoeTemper`), `WorldCamera.jolt()`, the
`Glossary` (`interface/widgets/glossary.gd`), and the calls of `SaveData` a fight ends in
(`reward()`, `fall()`, `reclaim()`).

**SOURCE.md is behind the code, and is Roberto's to rewrite.** It still describes turns and a
party of four; the `[Progression]` branch (October 2026) had rebuilt the fight and the sheet to
it, and that fight is the one deleted. **A party is three** (`SaveData.PARTY_SIZE`), the Dreamer
and two companions. Nothing in this document is taken from SOURCE.md as a fact about the code.
GAME.md, KITS.md and CHARACTERS.md were merged into SOURCE.md and deleted (they are in git
history before `e195335`); a citation of them left here or in a code comment ("GAME.md,
Encounters") marks a system those reworks did not touch, and points at the older design it was
built to.

**What belongs here, and what does not.** Every function in the project carries a brief comment line
directly above it, so what one function does is written beside it and cannot drift. This document is
for what no single function can say: the shape of the layers, the contracts between them, the
decisions and why, the flows that cross several files, the authored numbers, and the traps. A
paragraph that only restates one function belongs above that function instead. `python3
tests/doccheck.py` reports anything here the codebase no longer backs.

Godot 4.8 (dev 7, since the `[Update]` branch of October 2026), GDScript only. The world and the
tower in it are 3D (Forward+), measured in metres; every interface is a 2D `CanvasLayer` over
them, stretch mode `canvas_items` at a 1920×1080 reference.

---

## 1. The game

A fantasy RPG on a white-sand desert under a black sky.

- **Overworld.** The player walks the Dreamer across a 3D continent seen from a low camera behind
  the party that they turn and tilt, framed the way Elden Ring frames its rider: the white desert
  round the tower, rocky mountains off to its left cut by trails, and a Mediterranean forest beyond
  them, the whole continent standing over the sea on limestone sides the way the Amalfi Coast
  does, and coming down to it only where sand meets it. The party jumps, dashes (in the air
  too), runs, slides and swims, and lingers when the leader stands a while; the leader moves in
  more ways once they hold the skill for each (§13). The Dreamer sets out with two of the
  Humans; the other eighteen of the roster stand in the city on the hills to be met, and each
  joins once spoken to (§13; where they stand is a placeholder for Roberto to move). Packs of
  Nightmares wander or patrol, see the party in a cone and run it down, and on the hills some
  lie in wait disguised as boulders. Sites to rest at stand about the world, the Tower's Berth
  among them, after Elden Ring's Sites of Grace: a rest mends the party and brings back every
  band beaten but the bosses, and the Map travels between the sites found (§15).
- **Fighting.** A pack that reaches the party comes to blows where it stands, and from then each
  foe fights for itself: it strikes, staggers and falls (§15). The leader fights with the sword
  and the four spells set from the Grimoire (§13a), the companions on their own beside them. A
  foe that falls topples, lies a moment and goes in mist, leaving its Sora; the band's own Sora
  and its loot come with its last foe, and the party gets back half the Life each had lost. A
  companion who falls lies there until the fight is over. **The leader falling is the fight
  lost, as a soulslike has it** (Roberto, November 2026): the Sora carried stays where they
  fell, to be taken back there and lost for good if they fall again first, and the party wakes
  whole at the last site rested at (the Tower until another). No scene changes for any of it: while something is after the party the
  HUD comes up and the battle's music plays (§17).
- **Growth.** Levels are bought with Sora: the leader's level is the nodes they hold of the tree
  of skills, and everyone else stands at the leader's level (§13). There is no experience, no
  difficulty and no scar (Roberto, November 2026).
- **Tower.** A building of ten floors standing in the world, walked into and up by its stairs
  and a lift with no scene changing, after Elden Ring's (§16). Resting there makes everyone's
  Life whole; there are no days and no omens (Roberto, October 2026: companions are found in
  the world, their quests done and then recruited). The party is chosen here from those met,
  and a companion who gives up their place to someone just met comes here.

Everything drawn is a placeholder — Mixamo mannequins and capsules (`Avatar`, §18), boxes,
cylinders, a generated continent (§15a), and free (CC0) trees, plants and rock scans standing in
for Roberto's meshes (§15a, `assets/models/nature/SOURCE.md`) — except the night sky and the
title lettering. (The character portraits are his too, and are no longer shown: a face is drawn
from the model, §17.) Every number is a placeholder, and so is every name that is not in
SOURCE.md: the skills and the bridges of the tree, the spells' rules, the boss band, the
recruits' spots and the mist a body leaves in are all labelled so where they are made.

---

## 2. The shape of it

```
  core        GameState · SaveManager · SceneManager · AudioManager · Settings · PauseMenu
              SaveData (the save) · State/StateMachine
      |
  interface   Title ──▶ Overworld (the Tower stands in it, and a fight is fought in it)
              Layout ──▶ PanelLayout · MenuTab (the pause menu's pages) · PageFrame · WorldHud
      |
  world       Terrain · PartyRiding · Scatter · Walker (PlayerBody, Follower) · FollowerGroup
              motion: MotionState (legs) · ActionState (torso) · MotionInput · InputBuffer · Stamina
              damage: HitBox ──▶ HurtBox · AttackMove · HitStop
              magic: SpellBook ──▶ SpellBody · the shapes (ShapeBolt, ShapeCircle, …)
                     SpellBody ──signals──▶ SpellLook ──▶ Effect (the looks, in the element's colours)
              effects: Effect · EffectLayer · EffectLight · EffectWarmup
              EnemyGroup (Foe, FoeTemper) · Encounter · AggroWatch · SoraCache
              Npc · NpcHost · Pickup · MistPuff
  world/tower Tower · TowerBuilding · TowerLift · TowerStation · Resident, a building in the world
      |
  characters  Avatar (a body) · Character · Nightmare · Race · Vitals · Passive
              skills: SkillTree · Principium · SkillNode · Skill · SwordSkill
      |
  items       Article → Consumable, General, Mystic, KeyItem, Ring, Weapon · Item · Inventory
      |
  magic       Spell ──▶ SpellCompiler (SpellShape, StepRule, SpellModifier) ──▶ SpellPlan
              (its parts: SpellPart)
              SpellElement (what a spell is made of besides Rún: its colours and what it does)
```

**The dependency rule**: each layer knows only the layers below it. `characters/`, `items/` and
`magic/` are data and rules: none of them names an autoload, a save or a node of the world. One
name goes the other way among them: a ring's effect is a `Passive`, which `items/` takes from
`characters/passives/`. A spell's steps are Principia by their keys alone, so `magic/` names
nothing of `characters/`. `world/` knows `core/` and the autoloads: an area takes the run from
`GameState` as it enters the tree and from then on reads and writes `SaveData` itself, which is
where a fight's end is folded into the run (`SaveData.earn_bounty()`, `reward()`, `fall()`,
`reclaim()`). The save says what changed by signal (`party_changed`, `spells_changed`,
`step_opened`), and the world and the interface repaint from that. The interface a scene shows
(the HUD, the panels a station, a keeper or a recruit opens) is that scene's own nodes: the world
tells them what to show (`WorldHud.set_fighting()`, `NpcHost.set_offer()`) and listens for what
was chosen.

**Every scene runs standalone.** `overworld.tscn` calls `GameState.start_run(GameState.new_run())`
when no run exists, and a fresh run starts inside the Tower, so running the world is how the
Tower is run, and how a fight is: there is no scene of its own for one. This is how everything is
tested, and it is worth keeping.

**The loop.** Title → who you are → the Tower, where a journey begins → out into the world → walk
up to recruits and packs → the fight, where it was met → its Sora and loot, as notices → back to
walking (or waking at the last site rested at after the leader falls, the Sora left where they
fell; resting at a site, which brings the bands back) → Sora
spent on the tree of skills → through the Tower's door (party, rest, up its floors) → out again.
The pause menu sits over all of it.

---

## 3. The decisions everything is built to

| Decision | Choice |
| --- | --- |
| Design source | `documents/SOURCE.md`, Roberto's. It still describes turns and a party of four: where the code has gone ahead of it (the action game, a party of three, the tree of skills), the code is what was agreed in conversation and SOURCE.md is his to rewrite |
| Exploration view | An angled follow camera low enough to show almost to the horizon, which the player turns and tilts round the party with the mouse (its pointer hidden while exploring) or the right stick; movement is always screen-relative |
| Fighting | In the world, where a pack is met, with blows: nothing is staged, no scene changes and no turn is taken (Roberto, November 2026). The leader has the sword and four spells, companions fight for themselves, and every foe is a body of its own. The fight of turns is deleted, and kept on the local branch `turn-based` |
| Fundamentals | Life `30 + Strength × level`; Energy `1 + Dexterity`, which is a walker's charges of stamina, each paying for one burst and coming back by itself (§15). What a ring or a node of the tree gives adds to both. Half of the Life lost comes back when a band is beaten, rounded up; rest makes it whole. Power, Essence and Guard are gone. The numbers are placeholders (`Stats`) |
| Falls | As a soulslike has them (Roberto, November 2026). A companion who falls lies where they fell until the fight is over. The leader falling leaves the Sora carried where they fell (`SoraCache`), lost if they fall again before taking it back, and the party wakes whole at the last site rested at (the Tower until another). Nobody scars, nobody dies and no journey ends |
| Encounters | Packs wander or patrol, see in a cone, hear whoever moves loudly, and chase; one that reaches the party comes to blows, and gives up once the party has been out of sight and hearing a while or it has strayed too far from home. Some lie in wait as boulders. A band may be a boss, with a bar of its own (`EnemyGroup.boss`; the one there is is a placeholder). A rest at a site brings back every band beaten but the bosses (Roberto, November 2026, after Elden Ring) |
| Rewards | A foe leaves its Sora as it falls, and the counter ticking up is the only word of it (Roberto, November 2026); the band's own Sora and its loot come with its last foe, each thing a notice. There is no experience and no result screen |
| Party | The Dreamer and up to two companions (three companions until November 2026). A journey begins with the Dreamer and the two who set out with them (which two is a placeholder); the other eighteen stand in the world to be met, and each joins the party or goes on to the Tower (§13) |
| Growth | One tree of skills, the leader's alone: a node is bought with Sora, the nodes held are the level, and everyone else stands at the leader's (Roberto, November 2026; §13). Its paths lead toward attributes, movement, sword combat and spell casting. An attribute is a node's own and no skill; a skill gives what it gives through a mechanism the game already has: a movement state, a `SwordSkill`, a `SpellModifier`, or a `Passive` for what walks with its bearer. Every name, text and number of the tree is a placeholder |
| Magic | A spell is a recipe of Principia, none twice, and what it does is compiled each time and never stored (§13a). Up to ten steps, two open at first and the rest opened out in the world, each grant once (Roberto, November 2026). The rules, their lines and numbers are placeholders |
| Gear | Only the leader has equipment: a weapon and up to five rings. What a companion wore goes into the bag |
| Interface | Every screen stands on the same three panels (a left one, a centre one, a right one; the centre and right as one wider panel on some pages; the centre left out to see the leader) and no gradient lies anywhere (Roberto, November 2026; §17). Over the world nothing stands in a box or on a shade, and the party, the spells and the Sora show only while they are needed |
| Terrain | One heightmap in metres (a float EXR) and one ground map whose alpha is the region (desert, mountains, forest); a fight is fought on the ground as it is (§15a) |
| Dressing | Trees, plants, roots and boulders are placed by rules from the ground map in cells streamed round the party, each model one `MultiMesh` a cell, in the manner of Horizon Zero Dawn's procedural placement; nothing of it is saved (§15a) |

---

## 4. Autoloads

Registered in this order in `project.godot`; order matters because later ones use earlier ones.
The last, `TestHook` (`tests/hook.gd`), is not the game's: it adds the script a test run names,
makes a run that has a window deaf to whoever is at the keyboard or the controller, and does
nothing otherwise (§22).

### GameState — `core/game_state.gd`

The live run, and what every scene takes it from.

| Member | Meaning |
| --- | --- |
| `save_data: SaveData` | The run in progress (also the save payload) |

It starts runs (`start_run()`, `new_run()`, and `begin_journey()` from New Game, which saves at once
so the journey is listed from the start), rests everyone (`rest()`), and loads the authored
libraries the New Game page and the tower ask for. It holds nothing of a fight: a fight is the
world's, and what it ends in is written by `SaveData` (§14). **Saving**: `save_game(kind, picture)`,
`quick_save()`, `autosave(forced)` and `load_save(path)`; `can_save()` says whether the run may be
saved now (a run going, no scene loading, and somewhere to name), and `place_name()` names where the
party stands, from the scene's own `place()` (the overworld's region, `Overworld.PLACES`, or "The
Tower" while the party is inside it — placeholder names). It counts the run's **play time** while a
scene with a `place()` is up, under the pause menu too. **Crossing into another area saves on its
own**: walking over the Tower's threshold either way (`Overworld._cross_threshold()`) or from one
region of the world into another autosaves, no sooner than `AUTOSAVE_GAP` (30 s) after the last, and
so does a night's rest at the tower. Each call says what it does above itself in
`core/game_state.gd`.

**A run is taken up the same way wherever it comes from.** `start_run(run)` is the one door, for
a new journey, a loaded save and a scene opened on its own from the editor, and it brings the
run to the rules of today: the party no larger than a party is (`SaveData.trim_party()`),
equipment and nodes of the tree on the leader alone (`strip_companions()`), everyone at the
leader's level (`match_levels()`). A journey saved when four marched, or when companions wore
rings and held nodes, is taken up this way with no equipment lost (it goes into the bag); the
save's own migration (§14) carries only the shape of the file.

**Who a journey begins with.** `new_run()` copies the starting template
(`core/library/start.tres`) and keeps the first three of its roster, all marching: the Dreamer
and the two who set out with them. Everyone else is met out in the world (Roberto, November
2026). `new_run(true)` keeps the whole roster, for what must be tried with all of them (the
probes that need everyone ask for it), and `cast()` is everyone there is to meet, as the template
writes them, whether a journey has met them or not: the Tower's roster lists those still unmet
from it. The leader starts with a placeholder sword and, for this developmental phase, four
placeholder spells written in the Grimoire and set in its four slots.

### SaveManager — `core/save_manager.gd`

**Saves after Baldur's Gate 3** (Roberto, October 2026): any number of them, kept in **journeys**,
one for each journey begun from New Game and named on the lists by its Dreamer. A journey is a
folder, `user://saves/<journey>/`, the journey's name the moment it began in hexadecimal and a
random tail (`new_journey()`); a save is `<kind>-<unix ms>.json` in it, so how and when it was made
are both in its name (the moment never shared by two saves of any kind, `_stamp_taken()`, or two
made in the same millisecond list in no fixed order), with a picture of the moment beside it
(`<same>.jpg`, 384 px wide, taken by `capture()`; the pause menu takes it as it opens, so it shows
the world without the menu). The kinds are `SaveEntry.Kind`: **MANUAL** (made on the Saves page, all
kept), **QUICK** (the quick save key, the last `QUICK_KEPT` 3 kept) and **AUTO** (crossings, rests
and New Game, the last `AUTO_KEPT` 3 kept), the oldest let go as a new one lands (`_prune()`).
`VERSION = 18`, which gives a leader with no sword the start's; a save from `OLDEST` (10) on still loads.

`save(save_data, kind, place, picture) -> SaveEntry` (a run with no journey is given one),
`load_save(path) -> SaveData` (the run knows its journey by the folder), `delete(path)` (its backup
and picture too, and the folder once it is empty), `delete_journey(journey)`, and for the lists
`entries(journey)` (every save of one journey or of all, newest first), `journeys()` (the one played
last first), `latest(journey, kind)` and `describe(path) -> SaveEntry` (`core/save_entry.gd`:
journey, kind, when, play time, place, leader, level), read from the file's fields alone without
rebuilding a run, and remembered until the file changes (`_stamp_of()`: its time and length). **No
journey ends any more.** A fall costs the Sora carried and nothing else, so nothing marks a journey
as over: one that an older version had ended for good loads again, the marker file it wrote left
where it is, and a save is refused only when it will not read (`SaveEntry.playable()`).

Every write goes through **`AtomicFile`** (`core/atomic_file.gd`): the text goes to a `.tmp` file,
the file it replaces (if any) becomes the `.bak`, and only then does the new file take the name, so
a crash or a full disk mid-save leaves nothing half-written. A save whose file will not parse is
read from its `.bak`, with a warning; one refused for its version is not, since its backup would be
an older run. Settings are written the same way. Shape in §14.

### SceneManager — `core/scene_manager.tscn`

A `CanvasLayer` at layer 128 holding a black `ColorRect`. `go_to(path, fade)` fades out over a time
(`FADE_TIME` 0.25 s unless the caller asks for longer, as the title does), shows **the twin moons
glowing at the bottom right of the black** while the scene loads (`%Moons`, a `TwinMoons` with
`glow`, in place of the word "Loading…"; Roberto, October 2026; a first load compiles what the world
draws, three to five seconds on an M4, longer from the editor), swaps the scene, waits two frames,
fades back, and ignores calls while `busy()`. **The scene's files load on a worker thread**
(`ResourceLoader.load_threaded_request()`, polled a frame at a time), so the window keeps drawing
and answering while they do: the world takes about 3.6 s to arrive, of which 0.66 s is its files
(now off the main thread), 0.07 s instancing, 1.2 s its `_ready()` (the terrain, mostly) and 1.6 s
its first frame (shaders compiling); only the last three still hold the main thread; **a scene that
cannot be loaded says so** on the black ("Could not load …", `FAILED_HOLD` 3 s) and pushes the error
to the Output, rather than leaving the screen black. Routes: `TITLE` and `WORLD` (the Tower is in
the world, §16). **Going to the world again is how the party wakes, rests and travels**: a fall
sends the run to the last site rested at (`SaveData.fall()`), a rest that brings bands back and a
journey from the Map set where the party stands, and the world is loaded anew over it
(`Overworld._reload()`). `swap(rearrange)` fades out,
calls `rearrange`, and fades back without changing scene, waiting its turn instead of dropping when
a fade is already running; the world staged and struck its battles with it, and nothing calls it
now.

### AudioManager — `core/audio_manager.gd`

Creates the `Music` and `Sound` buses at runtime and plays through 8 voices. `play_sound(key)`
resolves a `Dictionary[StringName, AudioStream]`; an unmapped key is silently skipped, so every call
site can exist before its audio does. The voices go round-robin, so a ninth sound cuts the oldest,
and **a key asked for twice in one frame plays once** — a blow landing on four foes would otherwise
stack four copies louder and take half the voices. Keys in use: `hit` and `fell` (a blow landing, a
foe falling), `gather`, `raise`, `rest`, the moves' `jump`, `land`, `dash` and `slide` (a loop, one
of `LOOPING_STINGS`, which a walker plays on a 3D voice of its own for as long as it slides), the
interface's (below), plus `play_music(&"title")`.

**Every interface sounds, and no screen has to remember to.** The manager listens to the tree from
`_enter_tree()` (an autoload enters ahead of the pause menu and of every scene; from `_ready()` it
would miss the buttons those are born with) and wires every control that joins it
(`_on_node_added()`): a button sounds when pressed, a picker when an item is chosen, a row of tabs
when turned, a slider as it moves, and every viewport's focus as it moves (`gui_focus_changed`) —
only when the player's hand moved it (a key, a button or a stick within the last frame, `_input()`),
so a menu setting its own focus as it opens is silent, and a click, which moves the focus and
presses at once, sounds as the press. **A control is wired once**: one moved to another parent joins
the tree again, and a button so moved (the saves' panels) was wired twice and pressed twice in the
ear, so each carries a mark once wired (`WIRED_META`) and is passed over when it comes back. The
sounds: `move` (the focus, a look, a slider), `confirm` (the common press), `back`, `page` (a page
or a pocket turned), `open` and `close` (the pause menu, the settings, the title's menu), `refuse`
(anything that could not be done), and one each for what is unique: `equip` and `unequip` (a ring on
or off, a ring raised a tier, the weapon taken up or put away, a mount or a shape taken or let go, a
key bound), `use` (an item, the Tonic), `save`, `start` (a run loaded or begun), with `raise`,
`rest` and `gather` kept for a node of the tree bought or a floor raised, a rest or a heal, and a
purchase. **A press's own sound takes the common one's place**: a button may name its sound
(`give_sound(button, key)`, as every Shut and Back does), or its handler may play one
(`play_press(key)`); the common press waits for the end of the frame (`_common_press()`) and is
dropped when anything else of the interface has sounded by then. Whatever takes keys without a
button (the pause key, the conversation, the tree of skills walked with the arrows) calls
`play_press()` or `play_sound(MOVE_SOUND)` itself. `last_press` names the last one played, which the
probes read (a headless run has no audio clock, so a voice never stops "playing"). All twelve are
synthesized stand-ins (`assets/audio/SOURCE.md`).

**Music crossfades.** Two players take turns: `play_music(key)` hands the new track to the idle one,
raises it from silence over `FADE_TIME` (1.5 s) while the other falls, and stops the loser at the
end; a repeat of what is already playing is still ignored. `music_playing()` names the track that
is up, by its key, which is how a probe reads what a headless run cannot hear. `fade_music(seconds)`
takes the music down without replacing it and `stop_music()` cuts both at once; the battle's
victory beat used the first, and only a probe calls either now.

**Aggro sets the music** (Roberto, November 2026). Out in the world the track is the place's own
until something is after the party, the battle's while it is, and the place's again once nothing
has been for a moment: `AggroWatch` says when a fight begins and ends, and the overworld chooses
the track from that and from where the party stands (the Tower's inside it, where no fight
changes it).

**Ambience beds** run the same way on a second pair of players, on their own `Ambience` bus (sent
into `Sound`, so the Sound volume governs them) at `BED_LEVEL` (−12 dB) under everything else,
crossfading over 2.5 s: `play_ambience(&"sands")` in the world, `&"tower"` inside the Tower, and
`play_ambience(&"")` anywhere that wants silence (the title), which fades the bed out. The world
picks its bed by the region under the party (`Overworld.BEDS`: `sands`, `mountains`, `forest`),
checked every `BED_CHECK` (0.5 s) and changed only once the region is well past halfway, so a
walk along a border does not flicker. A fight has no bed of its own.

**The pause menu muffles, it does not stop.** The AudioManager runs through a pause
(`PROCESS_MODE_ALWAYS`), so the music and the bed play on behind the pause menu, and the menu's own
sounds are heard. `muffle(true)` (the pause menu calls it whenever it pauses the game, under a whole
page or a docked page's panel, and `muffle(false)` whenever it lets the game run again) eases a
low-pass (`MUFFLE_CUTOFF`, 520 Hz), a drop in level (`MUFFLE_DROP`, −5 dB) and a small room's echo
(`MUFFLE_ECHO`) onto the `Music` and `Ambience` buses over `MUFFLE_TIME` (0.35 s), as if heard
through a wall; the effects are switched off again once cleared, so they cost nothing unheard.

**Footfalls** are per material. `GROUNDS` names the surfaces (`sand`, `stone`, `grass`, `water`) and
`TREADS` how many variants each has; `get_footstep(ground, index)` hands back one, cycling by index
rather than rolling, so a walk sounds the same twice. `Walker` counts stride distance, and every
`STRIDE` (2 m) rays straight down, reads the collider's group against `GROUNDS` — the tower floors
are in `stone`, and on the terrain the ground map decides (`Terrain.footing_at()`: rock or the
mountains' scree is `stone`, thick life is `grass`, the rest `sand`) — and falls back to its own
exported `ground`; a walker wading more than 8 cm deep (`WADE_HEARD`) splashes instead (`water`),
before any ray. It plays through an `AudioStreamPlayer3D` it makes the first time it needs one, so
followers are heard where they are, and a walker never pays for the node until it takes a step.

**Placeholder audio is in the game.** `PLACEHOLDER_STINGS` / `PLACEHOLDER_TRACKS` name one file per
key under `assets/audio/`, loaded on `_ready` **only for keys nobody has filled**, so anything
Roberto sets in the inspector or in code wins. The stings are **CC0** cuts from Kenney's free packs;
the ambience beds are **synthesized placeholders** (a script, not a library: seamless by
construction, which is what a looping bed needs; the mountains' is a hollow wind, the forest's
leaves and crickets); the music is four **CC0** pieces from OpenGameArt, one per place — `title`
(*Fantasy: Rising Moon*), `hub` for the tower and its floors (*Tragic Ambient Main Menu*), `world`
for the sands (*Lonelyhood*) and `battle` (*Medieval: Battle*), which plays out in the world while
something is after the party — real compositions, not the looping jingle that had to be muted.
`AudioManager.play_music()` ignores a repeat of what is already playing, so moving between places
never restarts a track, and the world puts its own back when a fight is over.
`assets/audio/SOURCE.md` records every file's origin and the libraries worth raiding next.

### Fonts

Three voices, all under the SIL Open Font License 1.1 with their licence texts in `assets/fonts/`,
and every one of them reaches a control through the theme (§17, the interface's look), never a node:
**Cinzel** (the variable face at its plain weight, 400, spaced) for the few words a whole screen
turns on — a page's name, the news across the top of the world — and **Cinzel Black** for the title
lettering alone; **Zilla Slab**, bold and medium, for names, numbers, keys and every button, after
the class cards; and **Spectral**, regular, semibold and italic, for everything read. Swapping a
face is one line in `SkinMaker`. **Two things the engine does not do with a face as asked** (found
in October 2026, measuring candidates for the title): an axis named by its four letters as text,
`"wght"`, is silently not taken (its tag, `TextServer.name_to_tag()`, or its long name, `"weight"`,
is), so the display face was asked for 600 from the start and always drawn at 400;
`SkinMaker._varied()` now hands axes over by tag, and `DISPLAY_WEIGHT` says the 400 every page has
been seen and judged in, 600 being one number away should Roberto want it. And the slab's tabular
figures (`tnum` on `Kit.figures`) reach only text that holds a letter: the face registers them under
the Latin script alone, and a line of digits by themselves is not Latin to the shaper, so a number
standing alone keeps its proportional figures (its GSUB table, read directly: `tnum` under `latn`,
only `zero` under the default script).

### Settings — `core/settings.gd`

`user://settings.json`: three bus volumes, the language (§17b), fullscreen, window size, the
Accessibility page's (`colour_vision` and `vision_strength`, laid on by `apply_vision()`;
`screen_shake`, `hit_stop`, `keep_running`, `invert_turn`, `invert_tilt`, `reduce_motion` and
`hud_always`, the plain switches (`SWITCHES`) set by `set_switch()`), how fast the mouse and the
right stick turn the camera (`camera_sensitivity`, a share of the usual speed from a quarter to
double, set on the Controls page and read by `WorldCamera`), the **graphics options** (`graphics`,
an index for each of `Graphics.OPTIONS`; below) and the key bindings. Emits `changed()`.
`WorldCamera.jolt()` obeys `screen_shake`. **`hud_always`** ("Always Show the HUD", off) keeps the
party, the spells and the Sora on the screen where they would otherwise show only while they are
needed (§17): for whoever wants them up, and for testing. **A game run inside the editor's Game
view leaves its window to the editor** (`apply_display()` does nothing while
`Engine.is_embedded_in_editor()`): sizing and centring it there only made the engine say it
could not. Played that way the game runs far slower on this PC than in a window of its own
(Roberto, November 2026: everything lagged, the music too), which is the editor's embedding and
not the game; "Embed Game on Next Play", in the Game view's menu, turns it off.

**Bindings.** A binding saved under an action since renamed is read under its new name
(`RENAMED_ACTIONS`: `slide` became `dash`), and one saved under an action the game no longer has
is passed over as the file is applied, which is all that had to be done for the battle's: its
eight actions (the four slots, its Cancel and Confirm, Empower and Defend) are gone from the
project's input map and from `BINDABLE`. `rebind(action, event)` puts a key or a mouse button on
an action in place of the ones it had, and leaves what it answers to on a controller alone;
`reset_bindings()` reloads the project map. `USED_IN` says where each action is used, in the
world, in the menus or both (`IN_WORLD`, `IN_MENUS`, `EVERYWHERE`; a fight was a third place and
is not one any more), and `overlap_of(action)` reads it: two actions on one key only share it
when they are used in different places, and are in conflict when one press would mean two
things.

**The graphics page is data** (`core/graphics.gd`, `Graphics`): `OPTIONS` names every option
the player may set, `CHOICES` what each offers from cheapest to dearest, `NOTES` a line on what
it does, and `PRESETS` what each of the four tiers sets it to. `Settings.graphics` holds the
index chosen for each; `set_option(key, index)` sets one, `set_quality(tier)` sets every option a
tier has a say in, and `quality()` is derived — the tier whose column the options all match, or
Custom once one has been moved by hand. An option absent from `PRESETS` is a matter of taste no
tier touches (`TASTES`: bloom, brushwork, vertical sync, the frame-rate limit). `offered(key)`
leaves out what the renderer cannot do (MetalFX anywhere but on Apple's Metal driver) and
`fitted()` holds a tier's or a saved file's index to what is offered. The Graphics page
(`interface/settings/looks.gd`) builds one named picker an option from it, with the note of the
one in hand written underneath; adding an option is a row in each table and the lines that apply
it. **A screen that costs little may hold full quality** (`Settings.hold_full_quality()`, the
title while it stands): the picture is then drawn at the screen's own lines, with both smoothings
together and the sharpest filtering (`Settings.FINEST`, each option's last choice), the player's
own choices untouched and back in force as it goes. Ultra's own column is not it: Ultra draws
1296 lines and scales them up, which any taller screen shows.

| Option | Choices | Applied by |
|---|---|---|
| Render resolution | 648, 864, 1080, 1296, 1440, 1620 lines, Native | `fit_render_scale()`: `scaling_3d_scale`, never more lines than the screen has nor under `RENDER_LEAST` of them |
| Upscaling | Bilinear, FSR 1, MetalFX (spatial) | `fit_render_scale()`; a picture within `NATIVE` of the screen's own lines is not scaled |
| Antialiasing | Off, FXAA, SMAA, MSAA 2x, MSAA 4x, SMAA and MSAA 2x | `smooth(view)`, the main viewport or a portrait's |
| Texture filtering | Trilinear, anisotropic 2x to 16x | `Viewport.anisotropic_filtering_level` |
| Shadows | Off; Low (2 cascades, three quarters of the authored reach, a 2048 map); Medium (2 cascades, 4096); High (4 cascades, 4096); Ultra (4 cascades, half again the reach, 8192) | `GameEnvironment._apply_shadows()` |
| Shadow filtering | Hard, three grades of soft | `directional_soft_shadow_filter_set_quality()` |
| Contact shadows | Off, Short, Medium, Long | `GameEnvironment._apply_contact_shadows()`: the renderer's `contact_shadow` project settings, switched at run time |
| Ambient occlusion | Off, Low, Medium, High (full size) | `_apply_screen_light()`: `environment_set_ssao_quality()` |
| Global illumination | Off, Low (half resolution), High | `sdfgi_enabled`, `gi_set_use_half_resolution()` |
| Indirect light | Off, Low, Medium, High (full size) | `environment_set_ssil_quality()` |
| Reflections | Off, Low (half size), High | `ssr_enabled`, `environment_set_ssr_half_size()` |
| Fog | Off, Distance, Volumetric | `fog_enabled`, `volumetric_fog_enabled` |
| Draw distance | Low, Medium, High | `draw_reach()` (0.6, 0.8, all), read by `Scatter`, `GrassField` and `Wildlife` when they are laid, so it takes hold at the next load |
| Bloom, Brushwork | Off, On | `glow_enabled`; the `brushwork` shader global (§18) |
| Vertical sync, Frame rate limit | Off, On; Unlimited, 30, 60, 120, 144, 165, 240 | `apply_pacing()` |

**The tiers.** Low: 648 lines, FXAA, short shadows, distance fog, less drawn. Medium: 864 lines,
SMAA. High: 1080 lines, the volumetric haze, short contact shadows, everything drawn. Ultra: 1296
lines scaled with MetalFX where there is Metal, anisotropic 16x, and the engine's heaviest lighting
— **which is what "ray tracing" comes to in Godot 4.8**, whose renderer has no hardware ray tracing:
`sdfgi` (light bounced off the world — the moon off the white sand into what stands on it, and into
the haze), `ssil` (light bounced between near things on screen), `ssr` (the world mirrored in what
is glossy: the mannequins' steel) and ambient occlusion. Low is the default (Roberto's call, so the
game runs while he debugs).

**What a frame costs**, measured on the M4 by the Tower with vsync off, fullscreen on a
4502 × 2828 display, trials interleaved: Low 6.5 ms, Medium 8.2, High 9.3 to 9.9, Ultra 16.7.
Ultra as it first shipped (1620 lines with FSR 1, full-resolution global illumination, the 8192
shadow map) cost 26.1 ms; what it gave up for the difference is each still a choice on the page.
Where Ultra's time goes: drawing lines is about 1.7 ms a hundred over 1080 (the three screen
passes and the normal prepass they need are paid a pixel); the **8192 shadow map 2.8 ms over the
4096 one** (its reach costs nothing; the map's area does, and a depth-only twin of the ground in
the shadow pass saved nothing, so it is the fill, not the sand's shader); global illumination at
half resolution 1.9 ms and another 0.9 at full; indirect light 1.1; the volumetric haze 0.8;
ambient occlusion and reflections a quarter of a millisecond each once one of the others has
already paid for the prepass (all four off together saves 5.1). MSAA 2x over SMAA adds 2.6 ms.
MetalFX in FSR 1's place saves about half a millisecond at an output this large. Measured and
found to be nothing on this scene: drawing the ground last, taking the small dressing out of the
global illumination, a slower light update for it, a bilinear glow, and the vignette. **The
depth prepass is left alone**: the one run with `rendering/driver/depth_prepass/enable` off
ended with the machine restarting, and it has not been tried again.

**Contact shadows** (Godot 4.8's screen-space shadows for a directional light) march from each
pixel toward the moon through the depth buffer and darken what something on screen stands in
the way of: feet on the sand, grass blades on each other, the leaves of a crown, the fine
shadows the moon's 4096 map is too coarse for. They are the renderer's project setting
(`rendering/lights_and_shadows/contact_shadow/enabled` and `shadow_length`), which it reads as a
cached value and so takes at once when set at run time; while off it does not draw the normal
pass they would ask for, so Low pays nothing. Only a light with shadows casts them, which here
is the night's Moon; its `shadow_contact_shadows_blur` is 0, since the blur is noise that a
temporal pass would smooth and the game has none (a crawl, like the stars'). Measured with the
editor open on battery, so dearer than the tiers' figures below: on the sands 2 ms at Short, 3
at Medium and 5 at Long over Medium or High (the normal pass is most of it), 1.7 at Short over
Ultra, which pays for that pass already; in the forest twice that. They show most in the forest,
where crowns and grass gain the depth the shadow map's cascades blur away, and least on open
sand.

**Nothing in the picture works over time, so the stars never go out.** Temporal antialiasing
is not offered, and neither are the temporal upscalers (FSR 2, MetalFX temporal): each rebuilds
a pixel from the frames before it, clamped to its neighbours' colours as the view moves, and a
star a pixel wide has no neighbour of its colour, so every one of them is put out while the
camera turns and creeps back once it stops. The engine exposes no setting that spares the sky
(`use_taa` is the whole of it) and no stage after the resolve to draw stars in. A saved file
that chose it reads as SMAA. The stars also carry **a floor on their width** (`STAR_FLOOR` in
`night_sky.gdshaderinc`): a star narrower than about a drawn pixel gives a light that depends on
where it falls on the grid and blinks as it crosses, so one is never drawn narrower than 0.8 of
a pixel's angle, and is dimmed by as much as it is widened, which keeps its light the same at
every resolution. Turning the eye a sixth of a pixel a frame, the light of a patch of sky then
varies by 2 to 3% at Low to High where it varied by 5 to 7%.

**A file from before the options were kept one by one** gives its tier (`quality`), its
antialiasing and the effects it had switched by hand (`_read_graphics()`, `OLD_TOGGLES`: off is
off, on stands where its tier puts it or, failing that, where Ultra does); a stored index an
option does not offer is held to the nearest it does.

**The 3D is drawn at a fixed number of lines on any screen** and scaled up to it, refitted
whenever the window changes size; the interface keeps the screen's full resolution. A Retina or
4K display then costs what a 1080p one does. This was half of the walking stutter: the default
window on a Retina Mac drew the 3D at 3414 × 1920, 19.9 ms a frame, which missed every other
refresh.

**`GameEnvironment` (`world/game_environment.gd`) is the one place a graphics option reaches the
world.** It is the script on every `WorldEnvironment` (the shared night), holds an exported `lamp`
and `hazy`, and on `_ready` and on every `Settings.changed` pushes the options at the environment,
the moon and the renderer (`apply_settings()`, the table above). The shadows' reach is a share of
what the scene was authored with, and the haze is switched only where the scene had it (kept in the
environment's own meta, since every scene that wears the night shares the one resource). The
authored environments carry the richer look — SSAO, bloom, ACES tonemapping and a touch of contrast
and saturation — and the toggles only switch parts of it off. It also lays the place's **vignette**:
a `CanvasLayer` at layer −1 (over the 3D, under every interface) with a `ColorRect` running
`assets/shaders/vignette.gdshader`, its strength and tint exported per environment (`vignette`,
`vignette_tint`; 0 lays none). Its layer is `shade`. Nothing is painted over the picture: the
painted look (a Kuwahara filter) was retired in the graphics pass that brought the rock and the
grass up, because it smeared exactly the detail they add; the paint is laid on the surfaces instead
(the brushwork, §18).

### PauseMenu — `interface/pause/pause.tscn`

Layer 64, `PROCESS_MODE_ALWAYS`, so it runs while `get_tree().paused` is true. It says when it
opens and closes (`shown`), which every `PlayerBody` holds still on (`Hold.MENU`) and the
overworld holds every pack on: the overlay does not pause the tree, so the air of the world goes
on moving under it, and only a whole page or a docked page's panel pauses the game (and muffles
the music). **Everything it shows stands on three panels laid to one plan** (`Layout`, drawn by
the `PanelLayout` at `%Panels`; Roberto, November 2026): the list of pages on the left one, and
each page on the view it names (`MenuTab.view`: `LEFT`, `SIDES`, `THREE` or `WIDE`). A page whose
centre or right panel may be left out (`centre_optional`, `right_optional`) has it turned off
and on by the menu-view key, which the menu itself answers for whichever page is up. The quick
save and quick load keys answer here, the menu open or not, with a passing line at the top
(`say()`). Details in §17.

---

## 5 to 12. The fight of turns (deleted)

Chapters 5 to 12 described the turn-based battle: the action pipeline, the formation, Conditions
and elements, the rules and the runner, the turn flow, the player's control of it, the battle
scene and the enemies' tactics. Roberto, November 2026: the fight of turns is scrapped for good.
Commit e5ad73a first made the world stand without the battle, moving out of it what the action
world still took from it; commit 6474c27 then deleted it. None of its code is in the working tree.

It is kept whole on the local branch `turn-based`, at commit 1696363 (the last one before those
two), and the old chapters are read from there:

```bash
git show 1696363:documents/ARCHITECTURE.md
```

The numbers 5 to 12 stay reserved for it, so every later chapter keeps its number and every
reference by number written elsewhere still points where it did.

### What was carried over

| From the battle | Where it lives now | What it is today |
| --- | --- | --- |
| `Encounter` | `world/encounter.gd` | What a band is made of: its foes and villains, the Sora beating the whole of it is worth over what each foe leaves (`currency`) and whether beating it opens a step of the spells (`opens_step`). `EnemyGroup.encounter` holds one |
| The tactics profile of a kind of enemy | `Nightmare.temper`, a `FoeTemper` (`world/foes/foe_temper.gd`) | How a kind of foe fights. A Nightmare names its own: it used to be found by the file name of its battle tactics. Every temper is a placeholder |
| The battle camera's jolt | `WorldCamera.jolt()` | A blow on the leader shakes the camera, under `Settings.screen_shake` |
| `Glossary` | `interface/widgets/glossary.gd` | The keywords a card can name (Life, Energy, the four attributes), which `RulesText` and the Skills page mark in their text. Its texts are placeholders |
| A battle won, folded into the run | `SaveData.reward()` | A band beaten: its Sora and its foes' loot come into the run, it is recorded as cleared, and everyone in the party gets back half of the Life they had lost, rounded up |
| A battle lost | `SaveData.fall()`, `SaveData.reclaim()`, `SoraCache` (`world/sora_cache.gd`) | Defeat as a soulslike has it: the Sora carried stays where the leader fell, what an earlier fall left and was never taken back is lost, and the party wakes whole at the last site rested at. The cache's look is a placeholder |
| A rest at a site | `SaveData.rest_at()`, `RestSite`, `RestPanel` | Everyone whole, every band beaten back but the bosses (`bosses_beaten`), the site the one a fall wakes at; the world loaded anew for the bands that come back |
| The sounds of a blow landing and of a fall | `AudioManager.play_sound()`, from `Foe` and `Walker` | A blow that lands and a foe that falls are heard, on the placeholder sounds the battle played |

Save version 15 keeps the Sora left behind and where (`SaveData.dropped_sora`,
`SaveData.dropped_at`); versions 10 to 14 still load.

### What was left behind

Elements and their bursts, the Conditions, intents, empowered forms, the damage formula, the
planner that chose the enemies' turns and the result screen went with the battle, and with them
the pipeline they ran on, the formation, the turn cycle and the battle's controller. So did what
a Character carried only for it: the Identity and its Actions, affinities, Power, Essence, Guard
and initiative (`Vitals` is Life and Energy, §13). Nothing in the action game uses any of it.

### Where fighting lives now

- **§15**: the walkers and their two machines, the blows (`HitBox`, `HurtBox`, `AttackMove`,
  `HitStop`, in `world/damage/`), the foes (`Foe`, `world/foes/`) and their bands (`EnemyGroup`,
  `AggroWatch`).
- **§13a**: spells, compiled from a recipe and cast in the world.

---

## 13. Characters, Nightmares and units

A sheet, a monster, and the bodies that wear them, deliberately separate: what a run keeps is on
the sheet, and a body holds only what one stretch of the world needs. SOURCE.md still describes
turns and a party of four and is Roberto's to rewrite; this section is the code's.

| Object | Lives | Holds |
| --- | --- | --- |
| `Character` (`characters/character.gd`) | Authored in `characters/roster/` (and `characters/npcs/`), copied into the run | Name, cognomen, story, portrait, gender, model, outfit (a name only, today), race, `base` attributes, `taken` (the tree's node keys), level, the Life the last fights took (`life_lost`), `in_party`, a greeting and a lingering pose; a `mount`, `companion`, `summon` or `shape` of their own; and, for the leader alone, up to five `rings` (`RING_SLOTS`; `wear()`, `strip()`, `swap_ring()`, `ring_room()`) and one `weapon` |
| `Nightmare` (`characters/nightmare.gd`) | On disk, shared | Life and poise outright; how it fights (`temper`, a `FoeTemper`); the Sora (`currency`) and the `loot` it leaves; `stature`, tint and model |
| `Walker` (`world/walker.gd`: the leader's `PlayerBody`, a `Follower`) | One area | A party member's body. Its Life is its Character's own (`record`: a blow writes `life_lost`), so nothing is handed back when a fight ends; it holds what the sheet gave it to move and strike with (`skills`, `sword`, `weapon`, a mount, a shape) |
| `Foe` (`world/foe.gd`) | One band | The body of a Nightmare, or of a villain: a `life` and a `whole` of its own, set from the Nightmare as the band is made (`setup()`) and gone with it (§15) |

**Attributes** (`characters/attributes.gd`): Strength, Dexterity, Intellect and Psyche, red,
green, blue and yellow. `Character.attributes()` is their `base` (twelve points, each at
least 1), what the tree's nodes add (`SkillTree.boost_of()`) and what the rings worn add (the
`boost` of `gift()`). The Dreamer's `base` is what the player spread on the New Game page: 1
each and eight more (`Character.SPREAD`). What each raises is said in one place
(`Attributes.BLURBS`): Strength Life, Dexterity Energy, Intellect shortens the cooldowns of
spells and Psyche raises what spells do, the last two through `Character.plan_of()` (§13a).

**Vitals**, from `Stats.derive(character)`, placeholder numbers for Roberto to rewrite:

```
life   = (30 + Strength × level) × (1 + the passives' life share) + their vigour
energy = 1 + Dexterity + the passives' bonus        charges of stamina (Stamina, §15)
```

`Vitals` is these two and nothing else: Power, Essence, Guard and initiative went with the
turn-based battle. **Life is the one pool spent across fights**: the Character keeps what it
lost (`life_lost`, `life_left()`), a walker's blows and mending write it directly
(`Walker.take_blow()`, `Walker.mend()`), a band beaten gives everyone marching back half of
what they had lost, rounded up (`SaveData.reward()`, `recover_after_fight()`), and a rest or a
healer gives back everything (`rest()`, `SaveData.heal()`). Nobody scars and nobody dies
(Roberto, November 2026, as a soulslike has it: the Sora carried stays where the leader fell,
to be taken back there; `SaveData.fall()`, `SaveData.reclaim()`, §14). Energy is never kept:
the leader's body takes its charges from the sheet whenever the kit changes
(`PlayerBody.equip()`), and they come back by themselves.

**What a Character carries all the while is a `Passive`** (`characters/passives/passive.gd`):
plain numbers, off unless set, so one is authored in the inspector — what it adds to the
attributes (`boost`), to Life (`vigor`, `life_share`), to Energy (`energy_bonus`) and to every
blow of the weapon (`might`) — and what it brings to walk with its bearer (`mount`,
`companion`, `summon`, `shape`). `Character.passives()` is their skills'
(`SkillTree.passives_of()`), each once, and one from every ring worn, at its tier; `gift()` is
them merged (`Passive.merged()`: the numbers summed, and the first mount, beast, creature and
shape among them). **There is no kit on the sheet**: Identities, their Actions and Passives,
affinities, classes and archetypes are gone, the last of them with the turn-based battle
(Roberto, November 2026; a local branch, `turn-based`, keeps the last commit that had it). What
a Character can do is the walker's states (§15); what changes it is the tree's skills and the
rings.

**A race** (`characters/races/`) is now where a Character starts on the tree (`Race.principium`)
and the colour of its people's stars (`tint`, `shines`); the Dreamer's race has no principium and
starts at the Dream, `immortal`. The eleven are Dreamer, Human, Faerie, Daemon, Leshy, Dragon
(Drake until October 2026), Colossus, Revenant, Wyrm, Triton and Celestial.

### The tree of skills — `characters/skills/`

**One tree, and it is the leader's alone** (Roberto, November 2026: the web of principia
reformulated in its entirety, as a tree of skills whose paths lead toward four things:
attributes, movement, sword combat and spell casting). Its nodes are bought with Sora, each one a
level. The authored part is small: `tree.tres` (`SkillTree`) names the ten `Principium`s
(`principia/<key>.tres`: name, its Olrún, the two attributes it leads and seconds with, its
`place` round the ring, 0 at the top and clockwise, each across from its duality, its `order`
wherever the ten are listed, its tint, its three `skills` in the order they are reached and,
where it has one, its `bond` and that bond's `bond_skills`) and the ten bridges on the borders
between neighbours (`bridges[i]` between the principia at places i and i + 1). **Every node is
laid out in code**, from one template a wedge (`SkillTree._lay_wedge()`, `_lay_dream()`,
`_lay_bridge()`): a `SkillNode` has a key (`<principium>/<slot>` after the template's `SLOTS`,
`dream`, `dream/<attribute>`, `bridge/<principium>`), a `kind`, where it stands and what it
touches; 206 nodes, built once and kept (`SkillTree.tree()`). A save holds node keys only, so a
skill can change, or move, without touching a journey. **A bridge is keyed by its border, never
by its skill** (the principium on its left): keyed by its skill, a skill renamed would lose the
node from a save.

A wedge, from the centre out: two nodes joining the Dream to the entry, where a Character of the
race starts; two more, then the first skill; a row from border to border through it, with the
second and third skills on it and a bridge at each end; a column up from the first skill; and at
the column's head the principium's bond where it has one (an attribute node otherwise), with the
bond's own skills past it. The template's distances: three nodes from the entry to the first
skill, five to the others, six to the column's head, seven to a bridge. The Dream is its start
at the centre and four nodes in a ring round it, one an attribute, and each wedge joins the
Dream's nodes nearest it. The count is 5 for the Dream, 19 a wedge, one for the only bond's
skill authored today, and the 10 bridges.

| `SkillNode.Kind` | Which | What taking it gives |
| --- | --- | --- |
| `START` | `dream` | Nothing: where the Dreamer starts, never bought |
| `DREAM` | The four round the Dream | +1 to one attribute |
| `ENTRY` | One a wedge | +1 to each of the principium's two attributes; where a Character of the race starts, free to them |
| `MINOR` | The nodes between skills | +1 to the principium's lead or second attribute, or what that attribute raises where it raises something of its own: Strength a tenth more Life (`LIFE_SHARE`), Dexterity a charge of Energy. Intellect and Psyche raise nothing of their own, so theirs is a point |
| `SKILL` | Three a wedge, a bond and the bond's skills | A `Skill` |
| `BRIDGE` | One a border | A `Skill` blending its two neighbours |

`Kind` is never stored, so it may change freely.

**A `Skill` is data, and gives through a mechanism of its own, never a branch in someone
else's code** (`characters/skills/skill.gd`). An attribute is no Skill: the nodes between
skills give those of themselves. The four kinds:

| `Skill.Kind` | What the Skill holds | Who reads it |
| --- | --- | --- |
| `MOVEMENT` | Nothing but its `key` | A `MotionState` node of `world/walker.tscn` names that key (`MotionState.skill`), and no press table goes to it until the walker knows it (`Walker.knows()`): a way of moving learnt is a state node, never a switch on the walker (§15) |
| `SWORD` | A `SwordSkill` (`sword`) | `ActionAttack` (`world/motion/actions/attack.gd`) reads the sum of every one the walker knows (`Walker.sword`, `SwordSkill.merged()`) |
| `SPELL` | A `SpellModifier` (`spell_modifier`), as a ring's | `SpellCompiler.compile()`, through `Character.spell_modifiers()` (the rings' first, then the skills'): compiled into the plan and never branched on (§13a) |
| `BOND` | A `Passive` (`passive`) naming a creature, a beast, a mount or a shape | `Character.ridden()`, `kept()`, `summoned()` and `worn_shape()` (Bodies and stances, below) |

**What a `SwordSkill` can change** (`characters/skills/sword_skill.gd`) is a fixed list, each a
field: swings added to the combo's end (`extra`); a spell loosed by a swing, the last of the
combo or every one (`loose_on_every`), a spell of its own (`looses`) or the one set in a slot of
the Grimoire (`looses_slot`), at a share of what it does (`loose_share`,
`SpellBook.loose_from_swing()`); a swing out of a dash landing harder (`opener_scale`); the
combo's count kept through a dash (`keeps_chain`); blows too light to stop a swing (`poise`,
which `Walker.take_blow()` reads); the combo's last swing breaking a wind-up (`breaks_on_last`);
every swing striking a second time, lighter (`echo_share`); and a heavy swing that ends the
combo when attack is held through a swing (`charged`). Merged, the swings are added one after
another, every one that looses a spell is kept to be asked in its turn, the scales multiply, a
switch is on when any turns it on, and the largest poise and second strike and the first heavy
swing win.

**The rules** are `SkillTree.may_take()`: a node the tree has, not held, touching one held (the
start is held), and no form of a feature against another form held. A bond may bring a feature
(`brings`: `creature`, `beast`, `shape`); a skill that `needs` a feature does nothing until the
skill that brings it is held (`SkillTree.working()`, which every reader of the tree asks), and
forms of one feature (`form_of`) exclude each other. Mounted is the one form authored: it needs
the beast and is a form of it.

**Cost and levels** (Roberto, November 2026: levels are bought with Sora on the tree, and
experience is scrapped). `SaveData.buy_node()` is the one way a node is taken in play: it asks
`may_take()`, pays `node_cost()`, which is `SkillTree.cost_of()` at the leader's level (8 Sora
and 4 more for every node already taken, `COST_BASE` and `COST_STEP`, placeholders), and only
then `Character.take_node()`. **The level is the nodes taken** (`SkillTree.spent_by()`), and
nothing else raises it. The Tonic of Rebirth (`SaveData.rebirth()`, `Character.reborn()`) gives
every node back with the Sora they cost (`SkillTree.paid_by()`); the start stays. The Sora
itself comes from the foes (Nightmares, below).

**Companions have no tree and stand at the leader's level**: `SaveData.match_levels()` sets
everyone's level to the leader's after every purchase, rebirth and recruitment and as a run is
taken up (a placeholder rule), and `strip_companions()` clears the nodes a companion kept from
an older journey, with their equipment. A companion still holds their start: `SkillTree.held_by()`
counts their race's entry, so their attributes have its +1 to each of the principium's two. The
Dreamer starts at the Dream and buys an entry as any other node. As a save loads
(`CharacterProgress`, §14), nodes the tree no longer has are dropped and the level follows what
is left; nothing is given back for them, since a journey from before the tree was rebuilt never
paid Sora for its nodes.

**How the tree reaches the body.** `PlayerBody.equip()`, asked again whenever the party, what
it wears or its spells change (`ExplorationArea`, on `SaveData.party_changed` and
`spells_changed`), takes up the weapon, sets the charges of stamina and hands the walker what it
knows (`Walker.learn()`, from `Character.skills()` and `Character.sword_skill()`). Only one
dressed as the leader ever knows any. The page the nodes are bought on is
`interface/pause/tabs/skills.gd`, drawn by `SkillChart` (§17).

**The thirty skills, three a path**, in the order the ten are always listed (`Principium.order`)
and, within a path, the order they are reached. **Every name, text and number is a placeholder
of mine for Roberto to rewrite.** Each is a file, `characters/skills/library/<principium>/`
and its name in snake case; a spell skill's modifier is the file of the same name in
`magic/modifiers/`.

| Path (leads, seconds) | Skill | Kind | What it does, in its placeholder words |
| --- | --- | --- | --- |
| Creation (Psyche, Strength) | Echoes | Spell | A spell that begins with Creation travels with two lesser copies of itself |
| | Seed | Spell | A spell leaves a small field where it ends, striking on for a moment |
| | Fourth Swing | Sword | The combo has a fourth swing, heavier than the third (`extra`) |
| Calamity (Strength, Dexterity) | Slam | Movement | Crouch in the air dives at the ground for a charge of Energy, and the landing bursts |
| | Ruin | Sword | The combo's last swing looses a burst of Calamity, at half (`looses`) |
| | Aftershock | Spell | Every burst of a spell breaks out a second time, at half |
| Regression (Psyche, Dexterity) | Siphon | Spell | A fifth of what a spell's blows take comes back as Life |
| | Riposte | Sword | A swing made out of a dash lands half again as hard (`opener_scale`) |
| | Rewind | Spell | A spell that struck gives back a quarter of the cooldown it has left |
| Perpetuity (Intellect, Psyche) | Linger | Spell | The fields a spell leaves last half again as long |
| | Momentum | Movement | A slide runs on over level ground for as long as the Energy lasts |
| | Unbroken | Sword | A dash no longer breaks the combo (`keeps_chain`) |
| Change (Dexterity, Strength) | Wall Run | Movement | Going fast beside a wall in the air, a run along it, once before landing |
| | Shifting Edge | Sword | Every swing throws a short wave of Change, at a quarter (`looses`, `loose_on_every`) |
| | Transmute | Spell | A spell passes through what it strikes and goes on |
| Equilibrium (Intellect, Dexterity) | Glide | Movement | Jump held while falling falls slowly |
| | Balance | Spell | A spell lands a little more for every foe it has already struck |
| | Poise | Sword | A light blow no longer breaks a swing (`poise`) |
| Revocation (Strength, Psyche) | Flight | Movement | Jump held on in the air flies, spending Energy all the while |
| | Sunder | Sword | The combo's last swing cuts a foe's wind-up short (`breaks_on_last`) |
| | Silence | Spell | A foe a spell strikes can make no blow for two seconds |
| Domination (Strength, Intellect) | Homing | Spell | A spell in flight turns toward its foe |
| | Charged Swing | Sword | Attack held through a swing follows it with a heavy blow that ends the combo (`charged`) |
| | Overbear | Movement | A dash on the ground strikes what it passes, and sends it reeling |
| Divergence (Dexterity, Intellect) | Blink | Movement | A dash in the air is faster, and no blow reaches the walker while it lasts |
| | Fork | Spell | A spell that splits splits into one part more |
| | Twin Cut | Sword | Every swing strikes a second time, lighter (`echo_share`) |
| Convergence (Psyche, Intellect) | Water Stride | Movement | Coming to water at a run, a run on over it for as long as the Energy lasts |
| | Gather | Spell | A spell that draws foes in reaches half again as far |
| | Spellblade | Sword | The combo's last swing looses the spell set in the Down slot, at half, on no cooldown (`looses_slot`) |

Eight are of movement, ten of the sword and twelve of spells. The eight ways of moving are the
state nodes Fly (Flight), Glide, Slam, WallRun, Stride (Water Stride), Charge (Overbear), Blink
and LongSlide (Momentum) of `world/walker.tscn`; Charge and Blink are the dash's script and
LongSlide the slide's with other exports, the rest scripts of their own in
`world/motion/states/`.

**The ten bridges** (`characters/skills/library/bridges/`), each blending what its two
neighbours do, placeholders as the rest:

| Border | Bridge | Kind | What it does, in its placeholder words |
| --- | --- | --- | --- |
| Creation and Change | Mutation | Spell | A spell travels with a lesser copy of itself, and passes through what it strikes |
| Change and Divergence | Prism | Spell | A spell arcs to a foe near the one it strikes, and splits into one part more |
| Divergence and Domination | Hunt | Spell | A spell in flight turns toward its foe, and lands a little more for every foe already struck |
| Domination and Perpetuity | Dominion | Sword | A light blow no longer breaks a swing, and a dash no longer breaks the combo |
| Perpetuity and Calamity | Embers | Spell | A spell's bursts break out a second time, lighter, and its fields last longer |
| Calamity and Equilibrium | Reckoning | Sword | Every swing strikes a second time, lightly, and the last cuts a wind-up short |
| Equilibrium and Convergence | Tide | Spell | A spell lands a little more for every foe already struck, and draws foes in from further |
| Convergence and Revocation | Undertow | Spell | A spell draws foes in from further, and a foe it strikes can make no blow for a second |
| Revocation and Regression | Reversal | Spell | A foe a spell strikes can make no blow for a second, and a spell that struck gives back some of its cooldown |
| Regression and Creation | Renewal | Spell | A tenth of what a spell's blows take comes back as Life, and it travels with a lesser copy of itself |

### The roster

`characters/roster/<id>.tres` holds the twenty and the Dreamer, two of each race —
Humans Aeron and Gwendolyn, Faeries Sharona and Illyas, Daemons Danteros and Lunarica, Leshy
Velyar and Amora, Dragons Eldryn and Nyrun, Colossi Ur and Dorn, Revenants Amphelise and Etheldred,
Wyrms Ozydias and Neserettia, Tritons Mitros and Melodia, Celestials Astraros and Qinoa — each
with their name, cognomen, story, race and twelve starting attribute points, and nothing of a
kit. `Character.template(id)` loads one; a run always holds a `copied()` one, and a save keeps
only what a run changes on it (`CharacterProgress`, §14), so an edit to a template reaches every
journey. Three templates still wear a ring (Aeron, Gwendolyn and Lunarica): it goes to the bag
as the run is taken up (`SaveData.strip_companions()`, from `GameState.start_run()`), since
only the leader has equipment. `SaveData.recruit()` does not strip: Lunarica, met in the world,
keeps her ring on until the journey is next taken up.
`characters/npcs/` holds the NPCs' sheets (the Healer, the Smith, the Merchant), races only.

**A face is drawn from the model.** The interface no longer shows the portrait picture
(`Character.portrait_image()`, the blank face for a Character without one): `PortraitStudio`
and `Face` (`interface/widgets/`, §17) draw a face from the Character's model, hear
`Character.look_changed` and draw it again. The picture is still what New Game's body is chosen
by and what a save keeps.

### Bodies and stances — the beast, the mount, the creature, the shape

A **bond** is a skill of the tree that brings something to walk with its bearer, at the head of
its principium's column: **Summon** (Creation), **Shift** (Change) and **Beast** (Domination),
with **Mounted** past the Beast as a form of it. The thing itself (a beast, a creature, a
shape) is a placeholder **that belongs to the skill, not the Character**, until a Character has
their own. Divergence's Image and its decoy went with the turn-based battle, where alone they
did anything.

| Bond | Brings | World | Placeholder |
| --- | --- | --- | --- |
| **Beast** (Domination's bond; the feature `beast`) | A `companion` | A beast keeps beside its owner, a step to one side (`Companion`) | A lion (a wolf's model, tinted) |
| **Mounted** (past the Beast; needs it and is a form of it) | A `mount` | Its bearer rides: faster, jumping higher, steered like a horse, never dashing or sliding. A rider keeps no beast at their side | A horse |
| **Summon** (Creation's bond; the feature `creature`) | A `summon` | The creature follows behind the party's people | The characters' model in magenta |
| **Shift** (Change's bond; the feature `shape`) | A `shape` | The leader shifts at the feature key; one who follows shifts when the party runs | A stag |

The spectral travel horses the entire party can summon at H/Square are no bond and nobody's
own: they are `PartyRiding`'s (§16).

**The data.** A `Beast` (`characters/beasts/beast.gd`) is a creature that is not a person: its
model, its length in metres, which of its clips is which, how fast its walk and its run carry
it, how deep it swims, the prints its feet leave, and where a rider sits. A `Shape`
(`shape.gd`) is the Beast worn and the pace it gives (`pace_scale`). A `Summon`
(`characters/summon.gd`) is a name, a tint and a stature. The bond's
`Passive` names one (`mount`, `companion`, `summon`, `shape`: the first
of each kept by `merged()`), and **a Character's own takes its place** when they have one
(`Character.mount`, `companion`, `summon`, `shape`; read through `ridden()`, `kept()`,
`summoned()`, `worn_shape()`, which answer null for anyone whose skills bring none, and `kept()`
null for a rider). Since the tree is the leader's alone, a companion brings only what is their
own, and no sheet of the roster has one today.

**The bodies.** A `Creature` (`characters/creature.gd`) wears a Beast: fitted to its length,
turned to face -z, walking or running by the pace it measures itself at (as an Avatar does), with
`act()` (a strike, a flinch; asked again while it plays, the clip starts over), `fall()` and
`rise()`, tinted, faded and flashed like the bodies
beside it, and `seat_point()`, the saddle, read off the bone that carries it and raised by the
Beast's `seat_rise` to its back. **It swims** (`afloat`): its feet hang `Beast.swim_sunk` under
the surface (`swim_depth()`), it paddles with its `swim` clip (the walk, slowed, until an animal
has one of its own) and bobs; `Avatar._float()` sinks a mount or a shape to that depth under its
rider, who stays in the saddle above the water, and a `Companion` does the same for itself. An
`Avatar` rides one (`ride()`, `dismount()`; `alight()` and `board()` climb down and up over a
time, for the travel horses): its hips
are kept on the seat as the gait moves it (`_sit()`), it plays the library's seated `Driving`
loop, hands out as on reins, and `RideModifier` (`characters/ride_modifier.gd`) turns its thighs
and shins astride over whatever clip plays, so a rider strikes and casts from the saddle with the
clips everyone has. It becomes one (`shift()`, `unshift()`): the model hidden, the Creature
moving, striking and falling for it. A mounted or shifted body leaves no prints
(`feet()`, `limbs()` are empty). A summoned creature is the mannequin painted `flat`.
`Avatar.unhorse()`, which left a fallen mount where it fell, is still there and nothing calls
it since the battle went.

**In the world** a `Walker` is told what its Character's skills and their own give it
(`ways(mount, shape)`, from `ExplorationArea._muster()` for the leader and
`FollowerGroup.form(leader, party, afield)` for the others). Inside the Tower it is `indoors`:
it keeps its mount for later rather
than sitting on it, and the feature key changes only its shape, so indoors nobody rides (§16,
where `PartyRiding` dismisses travel mounts before the steps); a shape, a beast and a
creature come in with the party (Roberto, October 2026: only mounts wait
outside). A beast stands on whatever floor is under it near its keeper's height
(`Companion._floor_under()`), even at rest, so it climbs the Tower and rides the lift beside them.
Told the same again it stays as it is, so a leader who got down, or took their shape, is not put
back when the trail re-forms after a fight; and `form()` keeps the body of whoever already
follows where they stand, making only newcomers at their places (`FollowerGroup.regroup()` stands
everyone at their places at once). `saddle()` puts it on a mount: `gait()` a quarter
faster (not while swimming, when the mount swims under its rider no faster than a person), the
jump a quarter higher, no slide, bursts of its own (below), and `reined()` in place of the grip
(the legs' own state, `MotionRide`) —
its way comes round toward where it is asked to go at `MOUNT_STEER` and its pace gathers and is
given up over a moment, so it turns in an arc as a horse does (a follower's mount answers the
rein more readily, `rein()`, since it has a place to keep). `take_shape()` changes it into its
beast: faster, and as fast in the water as out. The leader switches at the **feature** action
(`PlayerBody.change_way()`: F, or Square); a follower with a shape shifts once the leader has run a
moment and back a while after they stop (`Follower._keep_pace()`). `FollowerGroup.form()` adds,
after the people, a `Follower` for every creature summoned (`call_as()`: nobody to talk with, in
a second row of the diamond) and a `Companion` (`world/companion.gd`) beside every beast's owner: a
Creature that keeps a step to one side of its keeper, on the ground or at the surface of deep
water. `walkers()` is still the party's people; `summoned()` and `companions()` the rest.
**Nobody twitches round** (Roberto, October 2026: mounts, animals and sometimes people flicked
back and forth): a walker turns to the way it moves only at something like a walk
(`Walker.TURN_FROM`, 0.75 m/s), never to a shove from the crowd or a shuffle into place; a
`Companion` **walks through no wall**: it keeps its keeper's last steps (`_trail`, one every
`TRAIL_STEP`), and wherever a wall stands between it and its place — tested across a strip as wide
as its body (`_clear()`, three rays `BODY_HALF` apart on the World layer) — it heads for the newest
of them it can reach instead, its place falling back to its keeper's heels where the place itself
lies past a wall (`_place()`); stuck for `STUCK_TIME` it is stood beside them (Roberto, October
2026: it clipped through the lift's wall). A
`Companion` sets off only once its place is `SET_OFF` away and stops within `REST`, so it never
flicks between walking and resting, and turns toward its place only from `FACE_FROM` (0.5 m) out,
so its place passing close by never swings it round.
The world probe counts the flicks of everyone as the party walks, stops and turns.

### Items — `items/`

| Class | Category | What it is |
| --- | --- | --- |
| `Consumable` | Consumable | A potion, which gives Life back (`amount` × the item's tier), or a tonic; `rebirth` marks the Tonic of Rebirth. `calm_use()` says whether it can be taken at all |
| `General` | General | Simple goods, which only sit in the bag |
| `Mystic` | Mystic | Things that bear on how the story goes |
| `KeyItem` | Key | A quest's own, named by its `key` |
| `Ring` | Ring | Worn, five at most: a `passive` multiplied by the ring's tier (`effect_at()`), a `spell_modifier` that changes the spells its bearer casts (Roberto, November 2026), or both; `raise_cost(tier)` is what a smith asks |
| `Weapon` | Sword | Wielded in the right hand: its `model`, the `size` and `turn` that set it in the fist, the `might` its swings land with and how much further they `reach`. One today, a placeholder sword on a CC0 model (`assets/models/weapons/SOURCE.md`); the Inventory's Swords pocket lists it (Roberto, November 2026: the sword has a section of its own) |

**An `Item` is an article at a `tier`, with a `count`**; rings never stack, everything else stacks
by article and tier. The `Inventory` is the party's: `currency` (Sora) and `items`.

**Equipment is the leader's alone** (Roberto, November 2026: "companions shouldn't have
equipment", which keeps the Inventory simple). What an article is put on with is its
`Article.slot()` (`Slot.NONE`, `RING`, `WEAPON`); a Character keeps `rings` and one `weapon`
(`Character.armed()` gives the `Weapon` wielded, or none), and `SaveData` refuses to put either
on anyone but the leader (§14).

**A potion is drunk from the Inventory page, by anyone**: the page mends the Character shown
(`Character.mend()`) and takes the potion from the bag; there is no item used in the middle of a
fight. The Tonic of Rebirth is the leader's alone, as the tree is (`SaveData.rebirth()`). In
the world the same Life is written through the body (`Walker.mend()`, which says so for the HUD:
a spell's Life given back).

**The rings are placeholders, and what they give is what is left to give**: the weapon's
`might` on every blow (Ring of Might, Beloved Nightsbane; `ActionAttack` adds the `might` of
`gift()` to a swing), Life (Ring of Vigor, Elk Signet), Dexterity (Eagle Talisman), Intellect
(Hourglass Ring), each a `Passive` growing with the tier (`per_tier`), and a spell modifier
(Lightning Bolt Ring: spells arc to the foes near the one they strike, §13a). The rings that
gave Power or critical hits give Intellect and Dexterity since the battle went.

### Nightmares

**A Nightmare is its Life, its poise and its temper**, and what it leaves. Its `temper` is a
`FoeTemper` (`world/foes/tempers/`: the blows it has and how it likes to fight, §15), and a
Nightmare with none, or a villain, fights with the plain one (`FoeTemper.of()`). Poise is what a
blow must match to cut its wind-up short (`Foe`, §15). All are authored placeholders, every
number mine for Roberto's balance pass:

| Nightmare | Life | Poise | Temper | Sora | Stature | Loot |
| --- | --- | --- | --- | --- | --- | --- |
| Wisp | 32 | 1 | brute | 2 | 0.8 | |
| Wraith | 48 | 3 | skirmisher | 4 | 1 | A Life Potion |
| Husk | 64 | 3 | brute | 4 | 1 | |
| Golem | 96 | 4 | brute | 10 | 1.4 | |
| Behemoth | 200 | 6 | brute | 8 | 2 | |
| Leviathan | 480 | 8 | warden | 32 | 3 | |
| Great Golem | 480 | 8 | brute | 48 | 2.4 | |

An `Encounter` (`world/encounter.gd`, carried over from the battle) is one band: its Nightmares
and any **villains** (full Characters on the foes' side, who fight with their own Life and the
plain temper and leave no Sora), the Sora beating the whole of it is worth over what each of its
foes leaves, and whether beating it opens a step for the Grimoire's spells (`opens_step`, §13a).
Six are authored in `world/library/`, placeholders: a Lone Wisp (the easy one near the tower), a
Husk Pack and a Wraith Coven of two, a Warband (a Behemoth, a Husk and a Wraith), the
`Golem Ambush` (`world/library/golems.tres`: three Golems, who lie in wait as boulders in the
mountains' basins) and the Great Golem. No band of the Leviathan stands in the world today.

**The Great Golem is the placeholder boss**: one Nightmare in a band of its own
(`world/library/great_golem.tres`, worth 64 Sora and opening a step), set in
`world/overworld.tscn` with `EnemyGroup.boss` on, which is all that makes a band a boss's: the
HUD draws its Life as a `BossBar` at the foot of the screen (§17). Its name, numbers and spot
are placeholders.

**What a fallen foe leaves crosses three files.** Each foe leaves its Nightmare's Sora as it
falls (`Foe.bounty()`, `EnemyGroup.foe_fell`, `SaveData.earn_bounty()`), and the counter ticking
up is the only word of it (Roberto, November 2026: no headline says a foe fell). When the last
foe of a band has fallen (`EnemyGroup.fallen`), `Overworld` hands the band's own Sora and every
Nightmare's `loot` to `SaveData.reward()`, a notice for each thing taken, and opens a step where
the encounter says so. There is no experience: Sora is what buys levels (the tree, above). The
foe itself topples, lies a moment and goes in mist (`Avatar.vanish()`, §15).

### Who the game starts with

**Three set out, and the other eighteen are met out in the world** (Roberto, November 2026).
`core/library/start.tres` lists the Dreamer, every one of the twenty and two potions, and
`GameState.new_run()` takes the first three of that list, all marching — the Dreamer with
**Aeron** and **Gwendolyn** (reordering the list changes it) — because a party is three
(`SaveData.PARTY_SIZE`, four until November 2026; a journey saved with four is taken up with its
first three, `SaveData.trim_party()`). `new_run(true)` is the whole roster, for what must be
tried with all of them, and `GameState.cast()` is everyone there is to meet, whether a journey
has met them or not. A journey saved before this keeps whoever it had. Everyone starts at
level 0 with their start on the tree and nothing taken. `GameState.start_run()` is where every
run, new or loaded, is made to keep the rules: the party trimmed, the companions' equipment and
nodes stripped, the levels matched.

**The eighteen stand in the city as `Npc`s with `Role.RECRUIT`**, nodes of
`world/overworld.tscn` in a ring round its plaza, placeholder spots for Roberto to move. Their bodies sleep far from
the camera (`Npc.AWAKE`), as packs do: eighteen more animated bodies made every frame several
times as dear. `NpcHost.adopt()` frees at once a recruit the run already has. After the talk
(§15), with room in the party the recruit joins it; with three marching, `RecruitPanel` (a page
as every panel is, given to the host by `NpcHost.set_offer()`) offers either companion's place
or the Tower, and going back sends them to the Tower. `SaveData.recruit(one, in_place_of)` does
it: a copy of the sheet joins the roster, marching when there is room, at the leader's level.
Whoever goes to the Tower leaves in mist: the recruit from where they stood
(`Npc.leave_in_mist()`), a companion who gives up their place from where they walk
(`NpcHost.sent_home`, which `Overworld` answers with `Avatar.vanish()`). At the Tower the
PartyPanel swaps who marches (`SaveData.enlist()`) and lists, after those met, everyone still to
meet: a black shape, "Not met yet", with nothing to press or to put the focus on.

`NewGamePanel` asks for a name, a body and how the Dreamer's eight points are spread over their
attributes; `Character.dreamer()` makes the player — race Dreamer (immortal, starting at the
Dream), cognomen **"Vanquisher of the Night"** (`Character.DREAMER_COGNOMEN`). **The leader is
locked into the party**, and starts with the placeholder sword in hand
(`GameState.START_WEAPON`) and, for this developmental phase, four placeholder spells written in
the Grimoire and set in its four slots (`GameState.START_SPELLS`, §13a). **New Game's Dreamer
takes up what the start's carried** (`SaveData.lead()`: the weapon and the rings, equipment being
the leader's alone): until November 2026 the page's Dreamer took the start's place without them,
so a journey begun from New Game had no sword (Roberto: the player starts with it), and save
version 18 gives one back (§14).

---

## 13a. Spells — `magic/`, `world/magic/`

**The leader is a mage, and writes their own spells** (Roberto, November 2026; SOURCE.md does
not hold this yet and is his to write). **A spell is a base the mage sets and the Principia
applied to it.** The base is its name (theirs to give), its nature (Offensive, Defensive,
Control, Summon), its **Shape**, which is how it is cast (a bolt, a beam, a wave, a circle
round the caster, a glyph set on the ground; after the forms of his prototype,
`vanquish-all-evil`), and its element, when it has one. On that base **the ten Principia of
Thaumaturgy are applied in succession, none twice, as many of them as the journey has steps
open for: two at first, ten at most** (`Spell.STEPS_FIRST`, `Spell.STEPS_MOST`); a spell of no
step is its shape alone and can be cast. What it does depends on the shape, the steps and
their order, the rings worn and the skills held. The ten are always listed Creation, Calamity,
Regression, Perpetuity, Change, Equilibrium, Revocation, Domination, Divergence, Convergence
(`Principium.order`, `SkillTree.listed()`), which is not where they stand round the tree's
ring (`place`, each across from its duality; left as it was). Power and Essence are gone with
this: a spell costs nothing but its cooldown.

```
Spell (saved)        name, nature, shape, element, steps    magic/spell.gd
SpellShape           how it is cast, one a shape            magic/shapes/<key>.tres
StepRule             one a nature and Principium            magic/library/<nature>/<key>.tres
SpellModifier        what a ring or a skill changes         magic/modifiers/*.tres
SpellCompiler        Spell + modifiers + Intellect + Psyche ──▶ SpellPlan      (pure)
SpellPlan            its parts (SpellPart), the damage of a blow, the cooldown, the lines
SpellElement         its colours, and what it does          magic/elements/<key>.tres
SpellBook ──▶ SpellBody.cast() ──▶ SpellShape.arrange / begin / advance      world/magic/
SpellBody ──signals──▶ SpellLook ──▶ Effect (SpellLookSet: a key ▶ a scene)  world/magic/looks/
```

- **Compute, preview, apply.** `SpellCompiler.compile()` is the only place a spell's behaviour is
  decided, and it is pure (the magic probe compiles twice and compares). The Grimoire prints the
  plan's lines and the cast runs the plan's parts (`Character.plan_of()` gives both), so what is
  read is what is cast; and since only the recipe is saved, a rule rewritten or a ring put on
  changes every spell already written.
- **A step changes the spell as it stands, which is why steps blend and their order
  matters** (Roberto, November 2026, on the model before this one, where each Principium
  appended a phase of its own and the first decided the spell's form: "each modifier should
  talk with one another and blend together, not just spawn different compositions"; his
  example, a circle with Divergence, was "a field, then a shot that splits"). The plan is
  **parts**: a `SpellPart` (`magic/spell_part.gd`) is one stage of the spell, in numbers every
  shape reads (its shape, how many of it, and shares of that shape's own size, reach and
  speed; what a blow lands; whether it passes through, seeks, draws foes in, comes back,
  stays; how many times it is made again a beat later, `again`; what is made where it ends,
  `after`; and the one, larger, its several become where they meet, `joins`). The compiler
  gives the plan a first part from the spell's shape and hands it to each step's rule in turn:
  `StepRule.apply(plan, part)` changes that part and **hands back the part the next step is to
  change**. Most hand back the one they were given. One that gives the spell a new stage hands
  that stage on: after Calamity, what follows changes the burst and not what burst; after
  Convergence joins several, it changes the one they became.

  **Every step after builds on all of what is there** (Roberto, November 2026: "everything
  should build on top of what's already there"; a beam split by Divergence and then
  Convergence was to rejoin as a larger beam, and stayed three). Creation's second making is
  no copy taken at its step: it is the spell as it ends up (`SpellPart.again`, the same part
  made again), so every step after Creation changes both makings. Convergence joins the
  several of the part in hand into one, larger, however they came to be several
  (`SpellPlan.many_of()`: three bolts are several, and so are the bursts three bolts end in).
  And a step means to a shape what the shape is: a beam bursts at its tip, stays where it was
  laid, comes back by being drawn into the hand, and shares its blow among the foes along it.
  So:

  | Spell | What is cast |
  | --- | --- |
  | Circle, Divergence | Three circles standing round the caster at its radius |
  | Circle, Divergence, Calamity | Those three, each ending in a burst |
  | Circle, Calamity, Divergence | One circle, whose burst is three bursts round it |
  | Bolt, Creation, Divergence | Three bolts, made again a beat later as three |
  | Bolt, Divergence, Creation | The same: the spell made again is the spell as it ends up |
  | Bolt, Creation, Calamity | A bolt and a second a beat later, each ending in a burst |
  | Bolt, Calamity, Creation | One bolt, whose burst breaks out twice |
  | Beam, Divergence, Convergence | Three beams that fan out, bend back and rejoin, and from where they meet one larger beam, held as they are |
  | Beam, Divergence, Convergence, Calamity | Those, the larger beam bursting at its tip |
  | Bolt, Divergence, Convergence | Three bolts that curve in and fly on as one, larger, their blow together |
  | Circle, Divergence, Convergence | Three circles that strike nothing, slide onto their caster and strike as one, larger |
  | Bolt, Divergence, Calamity, Convergence | Three bolts whose bursts flare and draw together into one larger burst |

  A rule is a script of its own (`magic/rules/`, ten today) named by its nature's file, its
  numbers as exports there; none knows a shape, and nothing branches on a Principium's key.
  What the ten mean is a placeholder of mine, a file each, for Roberto to rewrite:

  | Principium | Rule | What it does to the part |
  | --- | --- | --- |
  | Creation | `RuleEcho` | It is made again a moment later, lesser, as it ends up (`again`) |
  | Calamity | `RuleBurst` | It ends in a burst, and the burst is handed on |
  | Regression | `RuleReturn` | It comes back, striking again, and gives Life back |
  | Perpetuity | `RuleLinger` | It stays where it is or ends and strikes on in beats |
  | Change | `RuleWiden` | It widens, and passes through what it strikes |
  | Equilibrium | `RuleEven` | Its blow is shared evenly among all it reaches, greater in sum |
  | Revocation | `RuleQuicken` | It is quicker, and cuts a wind-up short |
  | Domination | `RuleWeigh` | It is larger, heavier and slower, and seeks |
  | Divergence | `RuleMultiply` | It is three, set as its shape sets several of itself |
  | Convergence | `RuleDraw` | Several of it close on one point and become one, larger, their blow together (`joins`), which is handed on; it draws foes toward itself |

  The probe compiles all fifty of a shape and one Principium and refuses any that left the
  plan as the bare shape's, casts each at a foe and counts a blow from it, and asserts the
  table above and his example out in a yard.
- **Shapes.** A `SpellShape` (`magic/spell_shape.gd`; a file a shape in `magic/shapes/`, its
  script in `world/magic/shapes/`) says what each step means to it, each a hook its script
  overrides. **How several of it stand** (`arrange()`): bolts and beams fan from the hand,
  circles stand round the caster, glyphs lie in a row across the aim, bursts stand round the
  point; this is all Divergence is to each. **Where several close on one point**
  (`meeting_point()`, `meeting_ahead()`; `meet` of their reach): bolts on the way to what they
  were cast at, beams that far ahead of the hand, circles and bursts on the middle they stand
  round, glyphs on the aim; this is what Convergence is to each. **What one of it does**
  (`begin()`, `advance()`, `on_hit()`, `end()`) and **where it ends** (`end_point()`: a beam's
  tip). **How it comes back** when a step has it do so (`turn_back()`, `come_back()`); a shape
  with no way of its own strikes once more where it is. **How it stays** when a step has it do
  so (`stays_as_itself()`, `stay()`, `strike_on()`); one with no way of its own stays as a
  field. **What it is drawn as** in the spell's picture (`pieces()`: a beam that bends is two).
  Five a mage may choose (`SpellShape.ORDER`) and one a spell ends in:

  | Shape | Script | By itself |
  | --- | --- | --- |
  | Bolt | `ShapeBolt` | Flies from the hand and stops at the first foe it strikes |
  | Beam | `ShapeBeam` | Held from the hand for its time (3 s), striking on along its length, as far as the first wall; its caster stands rooted while it lasts and turns it with the camera, 60° a second at most (`held`, `turn`) |
  | Wave | `ShapeWave` | A wide crescent that sweeps ahead through everything |
  | Circle | `ShapeCircle` | Strikes all round the caster at once, and stands a moment |
  | Glyph | `ShapeGlyph` | Set on the ground at the aim, strikes a moment later |
  | Burst | `ShapeBurst` | A blow all round where the spell is; what Calamity ends a spell in |

  **A new shape is a file, its script and a line of `ORDER`; nothing in the body, the
  compiler or a rule is edited for it.** Every shape and number is a placeholder of mine.
- **Steps are opened, a journey at a time.** `SaveData.steps_open` is how many steps a spell of
  this journey may have, and `SaveData.open_step(grant)` opens one more (Roberto, November 2026:
  two at first, the rest unlocked by exploring, quests and bosses). A grant is a name, given
  once: it is kept in `step_grants`, so the same band or find never opens two, and nothing
  opens past the ten. The run says so (`step_opened`), which the world answers with a headline
  across the top (`WorldHud.announce()`). Three things hold the count to the recipe:
  `Spell.can_take()` and `take()` are told how many are open, which is what the Grimoire's page
  asks as a Principium is pressed; `SaveData.write_spell()` refuses a spell of more steps than
  are open; and `Spell.sound()` knows only the ten there can ever be, so a spell written stays
  sound whatever is open. The grants wired today, both placeholders of mine:

  | Grant | Given when | The placeholder that has it |
  | --- | --- | --- |
  | `band/<key>` | a band whose `Encounter.opens_step` is set falls | `great_golem.tres` |
  | `find/<key>` | a `Pickup` whose `opens_step` is set is taken | a torn page out in the desert |
  | `quest/<key>` | a quest whose `opens_step` is set is done (`QuestWatch`, §15) | the Canyon Warband |

  A journey saved before steps were opened has as many open as its longest written
  spell, and keeps every spell (§14, the save file).
- **The body.** `SpellBody` (`world/magic/spell_body.tscn`) is one of the things a part makes,
  out in the world. `SpellBody.cast()` makes them: as many bodies as the part has of itself,
  each stood where its shape stands the nth of several, and for a part made again as many again
  a beat later and lesser (`again_after()`, `again_strength()`; a held beam is made again once
  the first is out), which wait their moment. A body lives through what its part says: it
  **acts** (its shape moves it, opens its hit box and says when it is done), **returns** if
  its part comes back, **lingers** if its part stays, striking on in beats, and is over, when
  what its part ends in is cast where its shape says it ended; all the while it draws foes
  in, if its part does (`Foe.draw_toward()`). The steps of a spell are therefore what one body
  does, never things set off one after another. What leaves the caster is stood anew by where
  they are when its moment comes (`reseat()`), so a second making leaves the hand where the
  hand then is and a beam stays with it. **Several that join** come to one `SpellGathering`
  (`world/magic/spell_gathering.gd`, one a part and a making in the casting,
  `SpellCasting.gathering_for()`), each saying where its shape would have them meet; they
  meet at the middle of those, each going there its own way (a bolt curves in, a circle,
  glyph or burst strikes nothing and slides there once all have come, `close_in()`; a beam is
  laid bent at once, its second leg a body of its own, `bend()`), and **end there**: what the
  part would do after, the one they become does, made once all have come
  (`SpellBody.cast_joined()`: held from the hand for a beam, from as far ahead as they met,
  `SpellPart.ahead`; else at the point, facing on toward what the spell was cast at). One
  still to come is waited for 1.5 s at most. A copy's several and a second making's join apart
  (`lineage`). It **strikes through the game's own `HitBox`** on the layer the foes are
  hurt on, so a spell's blow is taken like any other (`Foe.take_hit()`); a blow that `breaks`
  cuts a wind-up short whatever its weight. Every body of one cast shares one tally of the
  foes struck. A blow shared evenly (Equilibrium) is divided among the foes it reaches: round
  the body (`strike_round()`), along a beam at every beat (`strike_along()`), or in the path a
  bolt or a wave is cast along (`ShapeBolt.path_share()`; `foes_in_box()`). The body knows
  nothing of Principia, and nothing of what it looks like (next).
- **Looks.** A body says what happens to it and draws nothing. A shape names what the spell
  looks like by key (its `look`), through two calls of the body's: `take_form()` for what the
  spell is from then on (`bolt`, `beam`, `wave`, `field`, `glyph`; no key for none, as a
  burst spends what burst), and `display()` for what happens once where it is (`burst`,
  `beat`). The body emits these (`formed`, `displayed`) and four of its own: `drew`, when it
  draws foes in (a `vortex` is carried under it), `landed`, wherever a blow of its lands,
  `arced`, from a foe struck to each the strike arcs on to, and a `split` shown where a part
  of several comes from. `SpellLook` (`world/magic/spell_look.gd`, a node of the body's
  scene, wired there by its signals) is the one reader: it finds each key's scene in the set
  (`SpellLookSet`, `world/magic/looks/set.tres`) and draws it as an `Effect` (§18) in the
  colours of the plan's element. A form is carried with the body, as large as its `girth`
  (which a shape sets: a beam's is as long as the beam), and **is left in the world to die
  away when the body takes another form or ends, never cut off with it**; what is displayed
  is the world's from the start. An effect that is `grounded` (a burst, a field, a glyph) is
  laid on the ground under the body. **A new look is a scene and a line of the set; a shape
  names its key; nothing in the body or the compiler branches on either.** A key with no
  scene shows nothing, so a look can be missing without anything breaking. Every look is a
  placeholder of mine for Roberto to restyle, scene by scene.
- **Elements: magic is gold, and a spell may be made of something besides.** A spell's
  element is a `SpellElement` (`magic/spell_element.gd`, a file each in `magic/elements/`,
  found by key): the mage sets it at the spell's base, and a spell of none is pure Rún
  (`regular.tres`, `SpellPlan.RUNE`). They are SOURCE.md's ten, after the elements of his
  prototype: Earth, Water, Fire, Air, Bolt, Poison, Bramble, Blood, Dark and Light. An
  element is two things.

  **What the spell looks like**: three tones (a core, a body, and a contrast tone darker than
  the ground), the light it throws, and an effect of its own laid over every form the spell
  takes (`flourish`: the forks over a bolt of lightning, `crackle.tscn`). `SpellLook` is the
  one reader. **Magic is gold until an element says otherwise** (Roberto, November 2026), and
  the gold stays at its heart even then (next).

  **What it does**: a modifier of its own (`effect`, a `SpellModifier`), which the compiler
  has shape the plan before any ring's or skill's and whose line and weight join the plan's.
  So an element arcs, gives Life back or leaves something on a foe **by the same fields a
  ring does, and nothing branches on an element's key**. What each does is a placeholder of
  mine, ported from his prototype's table onto what the game has:

  | Element | What it does | By |
  | --- | --- | --- |
  | Earth | staggers what it strikes, even through a wind-up | `staggers` |
  | Water | slows it to half its pace for 4 s | `status` `slowed` |
  | Fire | leaves it burning 4 s, 0.15 of the blow a second | `status` `burning` |
  | Air | throws it back at 8 m/s | `push` |
  | Bolt | each strike arcs to a foe within 6 m for half | `arcs` |
  | Poison | leaves it poisoned 8 s, 0.12 of the blow every 2 s | `status` `poisoned` |
  | Bramble | roots it for 2 s | `status` `rooted` |
  | Blood | a quarter of what its blows take comes back as Life | `siphon` |
  | Dark | curses it 6 s: it takes a quarter more from every blow | `status` `cursed` |
  | Light | dazzles it: no blow for 2 s | `silence` |

  **A foe bears a status in its `FoeStatus`** (`world/foes/foe_status.gd`, `Foe.status`; after
  the status set of his prototype): a key, the seconds left, and for one that wears Life away
  its beat and what a beat takes. Bearing one again keeps the longer time and the harder
  beat. The foe asks it for a share of its pace as it steps (`speed_scale()`) and of what a
  blow takes as it is struck (`taken_scale()`), and is handed what its beats took each tick
  (`Foe.wear()`: Life lost with no blow behind it, so nothing reels, though a foe with none
  left falls as from any blow). The foe's bar shows a pip a status under it, in the colour of
  the element that left it. **Dark and Light are simpler than planned**: the plan had them
  work on a band's sight (hide the caster, blind the foe), and they curse and dazzle instead;
  sight is a larger change, left for when he says what they should be.

  **A modifier may name an element too** (`SpellModifier.element`), which turns a spell of
  pure Rún and leaves alone one that has an element of its own: `arcing.tres`, the Lightning
  Bolt Ring's, names `bolt.tres`, his own first example, so a plain spell under the ring is
  blue with forks crackling over it and a Fire spell stays fire and arcs. The reasoning
  behind the three tones (light added to white sand cannot be seen) is in
  `documents/EFFECTS.md` §4. Every name, colour and number of the eleven is his to rewrite.
- **Gold is the core of every spell, and Rún is drawn as particles, never as fire** (Roberto,
  November 2026, who judged the first gold "too orange, and its effects basically of fire").
  Two things answer it. **The heart**: what of a look stands in the group `heart`
  (`Effect.HEART`: its glowing middle, its glint, its motes) is given Rún's tones by
  `SpellLook` (`Effect.heart()`) and keeps them whatever the spell's element tints the rest, so
  a spell of lightning is a heart of gold in a shell of lightning. A new look puts its heart
  and its dust in that group. **The form**: fire is drawn as smoke eaten away with embers
  rising off it, so Rún is drawn as none of that. The surface shader has `grain` (how much of
  the sliding picture shows in a layer's body: near none is a clean sheet of light), `rim` (a
  mesh shows only where it turns from the eye: a shell, not a lump) and `glint` (points of
  the core that come and go over it); the sprite shader has `twinkle`. The looks are shells
  with a rim, clean rings and rays on the ground, and motes that are four-pointed stars
  twinkling and hanging, where they were smoke, bands and streaks falling. Rún's tones moved
  from orange to yellow gold with a bronze rim (`regular.tres`). **A large surface is kept
  thin** (little density, a heat under the body's): a wide sheet at the body's full heat goes
  pale under the night's tonemapper, and a spell's own light on the white sand pales it more,
  so the ground looks cast a faint light.
- **Modifiers.** A `Ring` and a `Skill` may each carry a `spell_modifier`; a Character gathers
  them (`spell_modifiers()`: rings, then the skills held that work,
  `SkillTree.spell_modifiers_of()`) and the compiler has each `shape()` the plan and add its
  line and its weight to the cooldown. **A spell skill of the tree is nothing but its
  modifier** (§13): twenty of the tree's skills, twelve on the paths and eight of the bridges,
  each name a file under `magic/modifiers/`, and the Lightning Bolt Ring names the
  twenty-first (`arcing.tres`). The plain kind is numbers set on the resource, each off unless
  set, with `only_first` to keep it to spells begun with one Principium; one with a rule of its
  own overrides `shape()`. **A modifier never branches the compiler or the body**: `shape()`
  writes a field of the same name on the `SpellPlan`, and one reader asks the plan for it.
  They are written **before the steps are read**, so a step's rule may read them (one part
  more to a split), and the compiler lays on the parts what is every part's and on the last
  part what is the spell's end's (`SpellCompiler._lay_on()`).

  | Field | What it does | How several merge | Read by |
  | --- | --- | --- | --- |
  | `potency` | scales what the spell does | multiplied | `SpellCompiler.compile()` |
  | `arcs`, `arc_reach`, `arc_share` | a strike arcs to the foes near | the most | `SpellBody` |
  | `copies`, `copy_share` | lesser copies cast beside the spell | the most | `SpellBook` |
  | `siphon` | a share of what a blow takes comes back as Life | added | `SpellBody` |
  | `per_foe` | every foe newly struck raises what lands after | added | `SpellBody` |
  | `silence` | seconds the struck foe makes no blow | added | `SpellBody` |
  | `homing` | every part that moves turns toward its foe, radians a second | the largest | the compiler, onto every part's `seeks` |
  | `splits` | one part more to every split | added | `RuleMultiply` |
  | `draw_scale` | draws reach further | multiplied | `RuleDraw` |
  | `field_scale` | what stays, stays longer | multiplied | `RuleLinger`, the compiler |
  | `burst_repeats`, `burst_repeat_share` | bursts break out again | the most | `ShapeBurst` |
  | `pierces` | the spell passes through what it strikes | any | the compiler, onto every part |
  | `linger`, `linger_share` | the spell stays a while where it ends, striking on | the longest | the compiler, onto the last part |
  | `refund` | a share of the cooldown left comes back if it struck | added | `SpellBook` |
  | `staggers` | its blows stagger through a wind-up | any | `SpellBody`, as `breaks` |
  | `push` | throws back what it strikes, metres a second | the most | `SpellBody`, `Foe.shove()` |
  | `status`, `status_time`, `status_tick`, `status_share` | what it strikes bears a status | the last to name one | `SpellBody`, `FoeStatus` |
  | `element` | what a spell of pure Rún is made of instead | the last to name one | `SpellLook` |

  What the body does for a modifier it does for every shape alike, as each blow lands (the
  Life back through `Walker.mend()`, the blows held back through `Foe.tire()`), which is why an
  arc, a siphon or a silence follows a burst as it follows a bolt; the copies are cast by the
  book beside the spell. A part seeks as hard as the harder of its own number and the plan's,
  so one a step has seek still does. `refund` never passes `SpellPlan.REFUND_MOST` (half). The skills, their names, their
  lines and every number on them are **placeholders, Roberto's to rewrite**; the first two
  were written after his own examples (a ring that has a spell arc, a passive that has created
  magic followed by copies: `arcing.tres`, `echoes.tres`).
- **Three traps the modifiers found** (the review of the skills, in the same round):
  - **Cooldown comes back a cast, not a slot.** `SpellBook.loose()` numbers each cast of a slot
    and hears every body of it leave the tree, which is after its last blow has looked: if a
    body struck anything, the slot loses that share of what is left of its cooldown, once a
    cast, and only while that cast is still the slot's latest. Before, it was judged before a
    last blow had looked, and was kept a slot, not a cast.
  - **A growth reaches the opening that struck.** `per_foe` raises both the share the body
    lands from then on and the damage of the hit box already open, so the rest of a burst
    lands more too.
  - **A homing flight that passes through lets go of its foe once it is struck**, or it turns
    back onto it.
- **Attributes.** The cooldown is a base, what each step and each modifier weighs, less the
  share Intellect takes off (`haste()`, 4% a point, 60% at most); what a spell does is raised by
  Psyche (`potency()`, 8% a point). Every number is a placeholder (§20).
- **Casting.** `SpellBook` (`%Spells`, a node of the leader's walker alone) holds the four
  spells the run has set and their cooldowns; `loose()` compiles the slot's spell as the leader
  stands, sets its body off at the hand (and the copies its plan has beside it), aimed at what
  the leader is locked on or the foe most nearly ahead, and starts the cooldown. The press goes
  the way every press does: into the buffer, and `ActionReady` hands it to **`ActionCast`**
  (`world/motion/actions/cast.gd`, a third state of the torso machine, the leader's alone),
  which plays the cast on the upper body, looses the spell at its `release` mark and holds
  nobody's legs: **a spell is cast on the move**, and from the saddle, half again as slowly
  (`MotionState.cast_share`). A blow that reels the leader before the mark loses the cast and
  spends no cooldown. Companions do not cast.
- **A spell that is held roots its caster** (`SpellShape.held`, the beam's; Roberto, November
  2026: "a Beam offense spell should lock the character in place on a casting animation until
  it extinguishes, and the player can turn the beams either side slowly to accompany the
  camera movement"). Every body a cast makes, its copies' and what its parts make later too,
  is one **`SpellCasting`** (`world/magic/spell_casting.gd`, made by `SpellBook._launch()`,
  known to each body as `casting`), which says whether any of it is still held from the hand
  (`holding()`: a body of a held shape cast from the caster, waiting its moment, doing what it
  does or coming back; `SpellBody.holds_caster()`). From the release on, for as long as it is,
  `ActionCast` keeps the legs at no pace and takes no press for them (`holds_legs()`), loops
  the held pose on the upper body (`hold_clip`, `channel`: `ActionModifier` plays a clip
  `looping` until it is let go), and **turns the walker toward where the camera looks**, flat,
  by no more than the quickest held part may turn a tick (`SpellCasting.turn_rate()`: the
  shape's `turn`, 60° a second, times the part's speed, so Revocation turns it quicker and
  Domination slower), a seeking part leaning the turn toward what it was cast at (`lean`, a
  share for each radian a second it seeks); the walker turns no other way meanwhile
  (`ActionState.steers()`, which `Walker._turn()` heeds; `Walker.turn_toward()` turns by an
  angle at most). The beam follows the walker's heading as it always did, so steering the
  walker steers it. The cast is over once nothing is held; a blow that reels the caster ends
  it and puts out what is held (`SpellCasting.put_out()`). Riding, the mount stands (the pace
  share the mount is reined to is the walker's). The beam's 3 s, its 60° and the lean are
  placeholders.
- **A swing may loose a spell.** A sword skill can name a spell of its own or a slot of the
  Grimoire (`SwordSkill.looses`, `looses_slot`), and `ActionAttack` asks the book for it as the
  swing's blow opens: `SpellBook.loose_from_swing()` compiles it as the mage would cast it and
  sets it off at a share of what it does (`loose_share`), **with no slot and no cooldown of its
  own**, so it neither waits on the slot's cooldown nor starts it, and gives none back.
- **Only Offensive is written.** The other three natures are shown in the Grimoire and cannot be
  chosen (`StepRule.written()`); each is ten more rule files on the same pipeline. The rules,
  their lines and their numbers are **placeholders, Roberto's to rewrite** (he asked for a
  draft to rewrite):

  | Principium | First | Later |
  | --- | --- | --- |
  | Creation | a bolt made at the hand | another bolt made where the spell is, at the nearest foe |
  | Calamity | a burst round the caster | a burst where it is |
  | Regression | a blow in front that gives Life back | comes back to the caster, striking again |
  | Perpetuity | a field round the caster that strikes on | stays where it is and strikes on |
  | Change | a wave that passes through everything | turns into such a wave |
  | Equilibrium | a blow round the caster shared evenly | such a blow where it is |
  | Revocation | a quick bolt that cuts a wind-up short | sent at the foe, cutting a wind-up short |
  | Domination | a heavy bolt | seeks the nearest foe it has not struck |
  | Divergence | three lesser bolts | splits in three |
  | Convergence | the foes ahead drawn to one point | draws the foes near it toward itself |

## 14. SaveData and persistence

`SaveData` (`core/save_data.gd`) is both the run and the save.

| Field | Holds |
| --- | --- |
| `tower_level` | The run's one counter: how high the Tower has been raised |
| `play_time: float` | Seconds the journey has been played (GameState counts it) |
| `journey: String` | The journey the run belongs to; not stored, since the save's folder says it |
| `roster: Array[Character]` | Everyone met; `roster[0]` is the leader |
| `inventory: Inventory` | The party's shared purse and bag: `currency` (the Sora) and `items` |
| `relics_found`, `encounters_cleared` | Relic and pack keys already dealt with |
| `bosses_beaten` | The bands beaten for good: the bosses, which a rest never brings back |
| `sites_found`, `last_site`, `last_site_at: Vector2` | The sites found to rest at (the Tower always known, `TOWER_SITE`), the last rested at, and where the party stands there |
| `in_world`, `world_position: Vector2` | Whether the party is out in the desert, and where (x, z) |
| `world_heading`, `world_riding` | Which way the leader faces, and whether the party rides |
| `map_pins: Array[Vector2]` | The marks the player has set on the Map page, in world metres |
| `flags`, `quests` | The story's own record: a number a key, and the stage of each quest |
| `spells`, `casts` | The Grimoire: the pages written, and the page each of four slots casts |
| `steps_open`, `step_grants` | How many steps a spell may have, and what opened them (§13a) |
| `dropped_sora`, `dropped_at: Vector3` | The Sora a fall left behind, and where the leader fell |

`flags` and `quests` are read and set through `flag()`, `set_flag()`, `quest_stage()` and
`advance_quest()` (a stage only ever goes forward); the quests' stages are the `QuestWatch`'s to
set (§15), and nothing sets a flag yet — the quest-gated keepers and the dialogue will.

**It says what changed as it changes**: its mutators emit typed signals — `party_changed`,
`bag_changed`, `tower_raised(level)`, `relic_found(key)`, `encounter_cleared(key)`,
`flag_set(key, value)`, `quest_advanced(key, stage)`, `spells_changed`, `step_opened(open)` — so
a screen or a system listens rather than being told by whoever made the change. The world
listens to three today: on `party_changed` and `spells_changed` the leader takes up their
weapon and their four spells anew and the HUD reads everyone again, and `step_opened` is the
headline of §13a. The Sora on screen needs no signal: `SoraCounter` watches the purse and
counts toward it.

**Levels are bought with Sora, and the level is the nodes held** (Roberto, November 2026:
levelling is spent with Sora on the tree, experience is scrapped, and the tree is the
leader's alone). There is no experience, no level to take and no level cap. `buy_node(key)`
pays `node_cost()` and takes the node for the leader, refused when `SkillTree.may_take()`
refuses it or the purse is short; `rebirth()`, the Tonic of Rebirth, gives every node back and
the Sora they cost with them.

`SkillTree.cost_of()` is 8 Sora and 4 more for every node already taken (`COST_BASE`,
`COST_STEP`; placeholder numbers), and `SkillTree.paid_by()` sums it back for the tonic, so a
rebirth returns exactly what the nodes cost at the levels they were bought. **A companion has
no tree of their own and grows as the leader does** (`match_levels()`, a placeholder rule):
it runs after every purchase, every rebirth, every recruit and every journey taken up, and
keeps each Character's lost Life within their new whole. The page that spends is §17's Skills
page; the tree itself is §13.

**Sora comes from a foe and from a band, a fall leaves it behind, and each is the run's to
write.**

- **A foe that falls leaves its own** (`Foe.bounty()`, its Nightmare's `currency`):
  `earn_bounty()` puts it in the purse at once, and the counter ticking up is the only word of
  it (Roberto, November 2026: no headline says a foe fell).
- **A band beaten** is folded in by `reward(key, sora, loot)`: the band's own Sora and the
  loot its foes carried come into the run, the band is recorded as cleared, and everyone marching
  gets back half of the Life they had lost, rounded up (`Character.recover_after_fight()`).
- **A fall is a soulslike's** (Roberto, November 2026: difficulty should not exist any more,
  and a fall costs the Sora carried and nothing else). When the leader falls the world calls
  `fall(at)`: all the Sora carried is taken from the purse into `dropped_sora`, `dropped_at`
  is where they fell, everyone is whole again and the party wakes at the last site rested at
  (`rest_everyone()`, which clears `in_world`, then `last_site_at` when `last_site` is not the
  Tower); the bands beaten stay beaten. The world, as it loads, stands a `SoraCache`
  (`world/sora_cache.gd`, a light and a mote: a placeholder for his own mark) at that place,
  and the leader walking back into it calls `reclaim()`, which returns it to the purse.
  **A second fall writes over the first**: what an earlier fall left and was never taken back
  is lost. Nobody scars and nobody dies; a companion who falls lies where they fell until the
  fight is over (§15).
- **A rest at a site** (Roberto, November 2026, after Elden Ring's Sites of Grace):
  `rest_at(key, spot)` finds the site if it was not, makes it the one a fall wakes at, makes
  everyone whole, and forgets every band cleared but those kept for good, saying whether any
  came back. `reward()` keeps a boss's band for good (`keep_beaten()`, its `boss` set);
  `find_site()` keeps a site found, once, and says so (`site_found`); `knows_site()` is true
  for the Tower always.

There is no difficulty, no scar and no journey ended for good: all three went with the
turn-based battle, which a local branch (`turn-based`) keeps.

**What the NPCs do to a run**: `recruit(one, in_place_of)` (a copy of someone met out in the
world joins the roster, and the party while there is room: there is when a companion gives up
their place, who then goes to the Tower; one already known is refused, and the newcomer stands
at the leader's level), `heal(one)` (a healer makes a hurt Character's Life whole, a
placeholder service; one unhurt is refused), `enlist(one, wanted)` (in or out of the marching
three), `wear_ring()` (into the next free of five slots, refused when none is) /
`take_ring(one, ring)` / `bearer_of()` / `rings()`, `wield(item)` / `sheathe()` (the leader's
weapon, the one held going back to the bag),
`raise_ring_cost()` / `raise_ring()` (a smith raises a ring a tier, up to `RING_TIER_CAP`), and
`buy(article)` (a merchant). **The Grimoire is the run's**: `spells` (the pages written, 24 at
most) and `casts` (which page each of the four slots casts, Down, Up, Right, Left);
`write_spell()` (a spell already written is found again, one not sound or of more steps than
are open refused; what is kept is a copy, name and all), `rename_spell()`,
`erase_spell()`, `equip_spell(slot, page)` (out of whichever slot held it), `slot_of()` and
`equipped_spells()`, each saying `spells_changed`, which the world answers by handing the four
to the leader's `SpellBook`. A fresh journey starts with four placeholder spells written and set
(`GameState.START_SPELLS`, his example on Down, none of more than the two steps open), for this
developmental phase.
**Only the leader is given a ring, a weapon or a node of the tree**: `wear_ring()`,
`wear_ring_at()` and `wield()` refuse anyone else, `buy_node()` buys for the leader alone, and
`strip_companions()` moves what the others wore into the bag and clears the nodes they held.
`GameState.start_run()` calls it on every journey taken up, between `trim_party()` (a journey
saved when four marched is taken up with three) and `match_levels()`, so a journey from before
any of these rules loses no equipment. Each of these emits `party_changed`, which the
world answers by having the leader take up their kit anew (`PlayerBody.equip()`).

**Where the party stands.** The world sets `in_world` when it loads and writes
`world_position` and `world_heading` every physics frame while the leader walks, so a save
made anywhere in the sands comes back to the same place, facing the same way. Entering the
tower, resting and a defeat clear `in_world`, which brings the party back at the door.

### The save file

`user://saves/<journey>/<kind>-<unix ms>.json`, `VERSION = 18` (10 to 11 names resources by their
keys rather than their paths, and adds the story's flags and quests; 11 to 12 carried a Character
from a class and archetypes to the web of that time; 12 to 13 adds a Character's `weapon`,
which a save of 12 simply lacks; 13 to 14 adds the Grimoire's `spells`, each its nature and its
steps, and the four `casts`; 14 to 15 is the action game's), storing only what cannot be
derived — the `place` is the one exception, kept so a list can name where a save was made
without loading the world:

```json
{ "version": 15, "play_time": 4312.5, "place": "The White Desert",
  "sora": 72, "tower": 3,
  "found": ["shard_dune"], "cleared": ["wisp_east"],
  "abroad": true, "spot": [26.0, -12.5], "heading": 1.57, "riding": false,
  "pins": [[-30.0, 20.0]],
  "inventory": [ { "article": "life_potion", "tier": 1, "count": 2 } ],
  "flags": { "met_smith": 1 }, "quests": { "smith_forge": 2 },
  "spells": [ { "nature": "offensive", "steps": ["creation", "revocation"] } ],
  "casts": [0, -1, -1, -1],
  "steps_open": 3, "step_grants": ["find/step_dune"],
  "dropped": [40, 12.0, 0.6, -31.5],
  "roster": [
    { "id": "dreamer", "name": "Roberto", "face": "player_male_portrait", "gender": 1,
      "race": "dreamer", "base": [3, 3, 3, 3],
      "party": true, "level": 2, "lost": [4],
      "taken": ["dream/psyche", "creation/link_in"],
      "rings": [{ "article": "ring_of_vigor", "tier": 3, "count": 1 }],
      "weapon": { "article": "iron_sword", "tier": 1, "count": 1 } },
    { "id": "aeron", "party": true, "level": 2, "lost": [0],
      "taken": [], "rings": [], "weapon": null } ] }
```

The file's keys are not the names of the fields they fill: `found` and `cleared` are
`relics_found` and `encounters_cleared`, `abroad` and `spot` are `in_world` and
`world_position`, `pins` is `map_pins`, `sora` is the purse and `tower` is `tower_level`.
`dropped` is four numbers: the Sora a fall left behind, then where (x, y, z).

**A Character is saved as their progress** (`CharacterProgress`, `characters/character_progress.gd`,
the one list of what a run changes on a Character: `pack()`, `unpack()`): **the Dreamer in full**
(name, face, gender, race, and their `base`, the points spread at New Game) because the player made
it; **everyone else relinked by `id`** from `characters/roster/<id>.tres`, only what the run
changed laid over the copy (whether they march, the level, the Life lost, the nodes taken,
rings, weapon), so an edit to a template reaches every journey. A node the tree no longer has
is dropped as it is read and the level follows what is left; **nothing is given back for it**
(a journey from before the tree was rebuilt never paid Sora for its nodes). The
Character keeps its progress fields at runtime (moving them into a resource of their own would
touch every reader of a level or a wound for no gain the save does not already have). **The game's
resources are saved by key** (`SaveKeys`, `core/save_keys.gd`): a file's name without its
extension, found again in its kind's folder (races, articles, faces), so a
save never holds where a file lies and moving a kind's folder is one line (`FOLDERS`); renaming a
file renames its key; an item says how it is kept
(`Item.packed()`, `Item.unpacked()`), a spell likewise, its nature by a key of its own
(`Spell.packed()`, `Spell.unpacked()`, which gives nothing for a spell no longer sound); the
tree's nodes by their keys (§13).

**A save of another version is refused, never half-read.** `readable()` takes a version from
`OLDEST` (10) to `VERSION` (18): the steps that once carried saves up from version 2 (the renames,
the regroup's moved paths, the gear the rework dropped, the three slots of before the journeys)
were taken out in October 2026, when no save older than 10 was left to carry. `_migrate()` raises
a copy a version at a time: 10 to 11 turns every path into its key
(`CharacterProgress.carried_forward()`, `carried_items()`), and 11 to 12 strips a Character of
what that web replaced (`carried_to_identities()`: the class, the archetypes and their points
gone, the level one lower since levels begin at 0, nothing taken on the tree, the Life still
down kept as Life lost), 12 to 13 only raises the number (nobody held a weapon), 13 to 14
starts the Grimoire empty, and 14 to 15, 15 to 16 and 16 to 17 only raise the number again
(a save of 16 has no sites to rest at and reads as having rested at the Tower; a boss it beat is
kept for good when the world meets the band again, `Overworld._adopt()`), and 17 to 18 puts
the start's sword (`GameState.START_WEAPON`) in the hand of a leader who holds no weapon and has
none in the bag (`_arm_leader()`: a journey begun from New Game had lost it, below); the sheet
probe loads a version-10 save through them all and a version-13 one with no spell, and the items
probe a version-17 one with no sword, and one whose sword was put away.

**Version 16 gives a spell its base** (November 2026): its `title`, its `shape` and its
`element` beside its nature and steps (`Spell.packed()`). A spell of 15 has none of them and
is read as the shape its first Principium made then (`Spell.SHAPES_BEFORE`: a bolt for
Creation, a circle for Calamity, and so on), its steps kept, so a save of 15 too is carried
by its number alone; the magic probe reads one.

**Version 15 is carried by its number alone, because what it adds has a default and what it
dropped is not read.**

| | In a save of 15 | In an older save |
| --- | --- | --- |
| Added | `dropped` | absent: nothing was left behind |
| Added | `steps_open`, `step_grants` | absent: two open, raised to the longest written spell |
| Dropped | `experience`, `difficulty`, `over` | ignored: no party level, no mode, no ended run |
| Dropped | a Character's `scars` | ignored |
| Dropped | all of `lost` but its first number | only the Life lost is read |

`steps_open` is never read below `Spell.STEPS_FIRST` or above `Spell.STEPS_MOST`, and never
below the steps of the longest spell the save holds, so no page a journey wrote is lost to the
rule that came after it. A Character's stored `level` is not trusted either:
`GameState.start_run()` sets it from the nodes the leader still holds (`match_levels()`). A
journey an older version marked as ended (its Dreamer fallen for good, when that could happen)
is listed and loads as any other; the file that marked it is left where it is. The sheet probe
plants each of these: a save without `steps_open` whose longest spell has four steps, and a
journey marked as ended.

**An enum is stored as its number** (`gender`), so its members only ever go on the end: moving
or removing one would turn every old save's number into a different member without a word.
`base` is four numbers in the attributes' order (Strength, Dexterity, Intellect, Psyche). The
sheet probe pins the numbers of `Character.Gender` and `Attributes.Kind`, so a reorder fails a
check instead of a player's save. A spell's nature is not stored as a number: it is kept by
its key (`Spell.KEYS`).

---

## 15. The overworld — `world/`

`overworld.tscn` is one 3D scene on a heightmap terrain (§15a); Roberto's terrain replaces the
placeholder continent by replacing its files.

**Every place the party walks is an `ExplorationArea`** (`world/exploration_area.gd`): today only
the world (`Overworld`) extends it, the Tower standing inside it (§16); a dungeon or another land
would be another. It holds what each has — the `%Actors`, `%Player`, `%Followers`, `%Camera`,
`%Hud`, `%Conversation` and `%Service` of the scene, the run (`_take_run()`, which starts a fresh
one when the area is opened on its own from the editor), the party formed behind its leader
(`_muster(afield)`, out in the world with their mounts, shapes and animals) and the NPCs' host
(`_host_npcs()`) — and `place()`, the area's name in a save, which `GameState.place_name()` asks of
whichever area is running. Each area calls these steps in the order its own setting up needs. **The
area hears every marcher** (`Walker.hurt`, `fell` and `mended`, wired as the party is mustered): a
blow or Life given back is read again on the HUD, a blow on the leader shakes the camera
(`WorldCamera.jolt()`), and a fall is each place's own to answer (`_on_party_fell()`).

```
World (Node3D)
├── Night (world/night.tscn)         the sky shader, the moon and a faint fill light
├── Terrain (world/terrain)          the heightmap ground and its collision (§15a)
├── Growth (BranchingGrowth)         the blue grass spreading from the Tower over the sand (§15a)
├── GrassField (world/terrain)       the Tower's blue grass, laid round the camera (§15a)
├── Meadow (GrassField)              the green grass of the mountains and the forest, one field
│                                    (§15a)
├── DryGrass (GrassField)            the golden dry grass, a third field (§15a)
├── Scatter (world/terrain)          resident trees, streamed collisions, shadows and rocks (§15a)
├── Vegetation (world/terrain)       seagrass offshore (§15a)
├── GrassBend (world/terrain)        where walkers have pushed the grass aside (§15a)
├── Sea (world/terrain/sea.tscn)     the sea round the continent, a WaterBody, and its shore (§15a)
├── Ripples (WaterRipples)           the rings and foam bodies leave on the water (§15a)
├── Wildlife (world/wildlife)        flocks, fish, frogs and fireflies kept round the party
├── NightCalls (world)               owls calling from the trees round the party (§18)
├── Surf (world/terrain)             the waves crashing on whoever stands in them, on rock and
│                                    along the nearby shore (§15a)
├── SandMarks (world/terrain)        the prints feet leave in the sand, their puffs, grains, slides
├── DeepSeaGuard (world)             what rises against a swimmer out over the deep sea (§15a)
├── Places (Node3D)                  the placeholder world's blocks: City, Mesas, Hills and
│                                    Mountain, scenes of world/places/ (§15a)
├── Camera (Camera3D, WorldCamera)   the low, turnable follow camera
├── Actors (Node3D)
│   ├── Tower (tower.tscn, §16)
│   ├── Followers (FollowerGroup)           spawns the followers
│   ├── Player (PlayerBody)
│   ├── Pack1..9 (EnemyGroup)               in every biome but the city; Pack4 walks a route
│   │                                       of Waypoint markers
│   ├── Boss1 (EnemyGroup, boss)            the placeholder boss band, at the canyon's south end
│   ├── Golems1, Golems2 (EnemyGroup, dormant)  lying in wait as boulders on the hills
│   ├── SiteCanyon, SiteCity, SiteForest (RestSite)  the sites to rest at out in the world
│   ├── Relic1..4 (Pickup)
│   ├── StepFind (Pickup)                   a placeholder find that opens a step for the spells
│   ├── Recruit… (Npc, eighteen)            who is still to be met, round the city's plaza
│   └── SoraCache                           made in code: the Sora a fall left behind
├── Hud (WorldHud)                   the prompt, news, what was just taken, the party's rows, the
│                                    spells, the Sora, the foes' bars and a boss's (§17)
├── Conversation                     the Hades-style talk (§17a)
├── Overlay                          what an NPC does after the talk (Service), whose place a
│                                    recruit takes (Recruit), and the Tower's panels: Muster,
│                                    Forge, Berth and Lift (§16)
└── made in code as the world loads: Riding (PartyRiding, the party-wide spectral travel
    mounts), Npcs (NpcHost), Beacons (a Beacon a pin) and Aggro (AggroWatch)
```

- **`WorldCamera`** (`world/world_camera.gd`) frames the party with the leader in the middle again
  (Roberto, November 2026, after trying Deadlock's shoulder: `CameraFraming.aside` is kept, at 0),
  on an arm of 8 m; the two companions march **behind** the leader (`PlayerBody.SLOT_BACK` 3.5 m,
  `SLOT_ASIDE` 2 m), and mounted the arm is three quarters longer (`MOUNTED_REACH`), so everyone
  riding is in the picture. It frames them **the way Elden Ring frames its rider**: behind and a
  little over the leader, looking just past their head (`lift` 2.2 m over their feet) so they stand
  low on the screen with the world ahead of them, at a tilt of 14° over the horizon, a bearing of 0°
  to start and a 55° lens (the arm was 10 m in October 2026, when Roberto found 13 m too distant and
  4.5 m too close with the party beside the leader to keep in view; it has been 8 m since November
  2026, with the leader in the middle and the companions behind them); **longer on a mount**
  (`MOUNTED_REACH`), easing out as the leader mounts and in as they get down, so the horse is seen
  whole. **One framing serves every place** — the sands and the Tower's halls — read from
  `world/framing.tres` (`CameraFraming`), so tuning it tunes them all; indoors its arm stops at the
  walls like at any other stone. **The player turns and tilts it** with **the mouse** (`MOUSE_TURN`
  0.15° a pixel, `MOUSE_TILT` 0.1°) or **the right stick** (`turn_left`/`turn_right`,
  `tilt_up`/`tilt_down`) at `TURN_RATE` (120° a second) and `TILT_RATE` (45°), easing there
  (`TURN_EASE`), the tilt held between `TILT_LEAST` (−25°) and `TILT_MOST` (60°). **Tilted down to
  look up, it swings under toward the leader's feet and shows the sky**: the arm draws in from
  `distance` at the framing's own tilt to `near_distance` (4 m) at the lowest (`_reach()`), and
  lengthens a quarter looking down. **It rides a spring arm, as Elden Ring's does, turning about the
  leader's head**: the focus is their head (`CameraFraming.pivot`, 1.6 m over their feet, higher on
  a mount), and the arm runs from it up to the height the framing looks from (`lift`, 2.2 m) and out
  along the angle and bearing (`_arm_vector()`). A ball `ARM_RADIUS` (0.2 m) wide is swept along it
  (`_free_arm()`, `SpaceQuery.sweep()`) and stops at the first solid thing in its way — the ground,
  rock, the tower, any wall: `ARM_MASK`, the World and Ground layers — and the camera sits there, in
  front of it, drawn in at once and let back out slowly (`ARM_EASE`) once the way is clear
  (`arm_length()`, `full_reach()`); a ray along the same line catches what the ball already touches
  where it starts, and the arm never comes in past what stopped it. Its focus trails the leader by
  an easing, but **not in height while something carries them** (`_carried()`: the platform under
  them moving, the Tower's lift), where it follows exactly: trailing the lift would sink the focus
  into the deck going up, snapping it back over and over, and leave it over their head going down.
  **What it looks at comes down with it** (`_place()`): 2.2 m over the leader's feet at full reach,
  their head as the arm comes in, so the camera always looks the same way and, hemmed in by a wall,
  ends close in front of their face looking at it (Roberto, October 2026: it used to collapse onto a
  point over their head, which hid them). The leader fades only once the camera is all but inside
  their head (`NEAR_FADE`, 0.2 m). **It never shows what lies under the ground**: the ball keeps it
  0.2 m off every surface, the arm stops short of any water's surface under its end
  (`_above_water()`), and an eased focus that cuts a corner into a rock is put back on the leader's
  head at once (`_buried()`); the terrain probe stands it at 1,296 places, turns and tilts round
  cliffs, dunes, the tower, the forest and a pool and fails on any under the ground, inside rock,
  under water or behind something solid. **Nothing solid is ever seen through or faded** (Roberto,
  October 2026: the tower faded, and the circle cut the dunes): the arm is the line from the camera
  to the leader, so whatever would hide them brings the camera in front of it instead. **The mouse
  is the camera's while exploring**: it captures and hides its pointer whenever it may turn
  (`_hold_mouse()`), and shows it again the moment the party is held, the pause menu opens, or the
  camera leaves the scene. `turn()`, `tilt()`, `face()` and `pitch_to()` do it from code. Walking
  reads the camera's right and back each frame, so up is always up the screen, however turned.
  `yaw()` is the bearing in radians. **A blow on the leader shakes it** (`jolt()`, carried over from
  the fight of turns; under `Settings.screen_shake`): the shake adds up to `SHAKE_MOST` and dies
  away by itself, and it moves the lens's own offsets, never where the camera stands, so nothing
  that reads the camera's seat is moved by it. **Trees are the one thing the arm passes, and the one
  thing opened round the party** (`assets/shaders/sight.gdshaderinc`, included by `foliage.gdshader`
  and acting on the kinds with a crown, `crowned`): a tree's trunk stands on the Barriers layer,
  which walkers bump into and the arm ignores, so a forest never shoves the camera into the party's
  backs; instead every fragment of a tree inside the cone from the camera to the leader's middle —
  `Overworld.SIGHT_BODY`: 4 m round them at their middle, 1 m over their feet, clear in its inner
  half and thinning out to a soft rim, and more than 0.5 m nearer the camera along it than they are
  — is opened, and so is any leaf within `SIGHT_LENS` (2 m) of the lens, thinning out to twice that,
  so a crown overhead or layer on layer of leaves never hides them. **It dissolves in clumps, never
  in a screen of pixels**: where a tree is only partly covered it is cut against a noise fixed to
  the tree itself (`SIGHT_GRAIN`, three to the metre), so it thins away a few leaves at a time; a
  per-pixel dither there showed as a grid, the 3D being drawn at fewer lines than the screen and
  scaled up. Nothing lower than a quarter metre over their feet is cut. It is measured along the
  line to the camera, not over the map, and set every frame from the leader's drawn position
  (`Overworld._open_sight()`: `sight_eye`, `sight_feet`, `sight_body`). The camera is placed before
  anything else runs its frame (`WorldCamera.PLACED_FIRST`): read a frame late, the cone's tip
  trailed the turning camera and the cut slid behind whatever it was cutting. What still dithers by
  the pixel (a cell fading in at the edge of what is drawn, grass handing over to the far ring) cuts
  against `dither()` in noise.gdshaderinc, interleaved gradient noise, in place of the 4 × 4 ordered
  pattern whose sixteen cells showed as a grid.
- **Movement is interpolated.** The project turns on physics interpolation
  (`physics/common/physics_interpolation`): walkers move in the 60 Hz physics step and every frame
  draws them between their last two steps, so walking is smooth on a 120 Hz screen, where it used to
  stutter. Two rules come with it. **Anything moved every frame rather than every step** — a camera,
  a billboard, a bobbing relic — is set `physics_interpolation_mode` OFF, or it lags a step behind
  itself (the world camera, residents, pickups, a band's boulders, the dust and the title's camera
  are). **Anything teleported calls `reset_physics_interpolation()`**, or it glides from where it
  was. The world camera eases toward the leader's *interpolated* transform, so it follows what is
  drawn rather than the step.
- **`PlayerBody`** is a `Walker` — a `CharacterBody3D` with gravity that turns to face where it
  goes. WASD is read against the current camera's right and back vectors, so up is always up the
  screen, eased toward `speed 6` m/s. **Whatever stops the player owns its hold**: `freeze(reason)`
  and `thaw(reason)` take a `PlayerBody.Hold` (`BANTER`, `RESIDENT`, `NPC`, `PANEL`, `DEFEAT`,
  `DOOR`, `MENU` — the pause menu's, taken on its `shown` signal — `LIFT` and `MOUNT`), one per
  system that can stop them, and `is_frozen()` is true while any is held — so a talk ending under a
  panel, or a panel closing during a fight, never hands the player back early, and a mistyped reason
  fails to compile rather than leaving them frozen. `shelter(time)` makes it untouchable for a
  moment, and `touchable()` is what the packs ask. **Its moves are Deadlock's, paid in stamina**
  (Roberto, November 2026; the numbers are each state's exports in `world/walker.tscn`, placeholders
  of his to tune). Every walker has a `Stamina` (`world/motion/stamina.gd`): **as many charges as
  its Character's Energy** (`Vitals.energy`: 1 and their Dexterity, and what the tree and their
  rings add; set as the walker is dressed, `Stamina.set_charges()`; anything that is no Character
  keeps 3), each refilling in 4.5 s one after another with no delay. A burst is paid with a whole
  charge; what a skill of the tree keeps up (flight, the run over water, the long slide: below)
  drains it by the second. **What connects moves is free and what bursts costs a charge.** Free: the
  **jump** (`Jump`; 9 m/s, about 1.7 m held, cut to half its rise when the button is let go; a
  moment's grace off an edge, `MotionFall.coyote`; a press in the air waits in the buffer and jumps
  on landing); the **wall kick** (`WallKick`: a jump pressed in the air with a wall within `reach`,
  found by `Walker.wall_near()`, pushes off it and up, each one before landing rising `fade` of the
  last); and the **slide** (`Slide`, on `crouch`: Ctrl, L3), which is **one key with the crouch**
  (Roberto, November 2026): a walker on the move with the ground falling away under it
  (`from_grade`: a slope or a stair, downwards) slides, and anywhere else it **crouches** for as
  long as the key is held (`Crouch`, `MotionCrouch`: creeping at half its pace, in the library's
  crouch clips; a dash on the level is not turned into a slide either). A slide runs on at the
  bottom while it has speed, **stairs included now** — pulled faster by the descent and worn down by
  a grip that grows the longer it lasts (`friction` and `wear`), so **every slide ends**, even one
  fed by a long descent, and stands the walker up; it lasts while crouch is held and it has speed,
  begins only on a fresh press (crouch still held from a slide that ended starts no other), and a
  jump out of it keeps its speed. A charge each: the **dash** (`Dash`: 16 m/s for 0.25 s the way
  steered, or faced), the **air dash** (`AirDash`, once before landing, hanging in the air and
  keeping half the speed it had), the **air jump** (`AirJump`, once before landing) and the
  **dash-jump** (`DashJump`: a jump pressed in the second half of a dash keeps the dash's speed
  through the air, for a charge more, two in all). Crouch during a dash turns it into a slide at the
  dash's speed. **A dash downhill is a dash**: it no longer drops into a slide of itself (it did
  until November 2026). **A walker runs on for a moment out of a dash or a slide** (`run_after`, 1.5
  s; `Walker.run_for()`), and for as long as `dash` is held: `PlayerBody.pace()` is half again the
  walk (`Walker.RUN_SCALE`), and the body sprints. **Speed is kept, in the air and on the ground**:
  `MotionState.step_in_air()` holds whatever a walker left the ground with beyond its walking pace,
  bleeding it at `AIR_DRAG`, which is what makes a slide into a jump or a dash-jump cover ground,
  and `step_on_ground()` sheds speed over the pace asked at `GROUND_DRAG` rather than dropping to it
  at once, so a dash, a slide or a landing at speed runs out into the walk. **A rider's mount
  bursts as the walker does on foot** (Roberto, November 2026: dashes and double jumps mounted,
  after Elden Ring's spectral steed, though a horse neither flies nor runs on walls whatever
  skills are held): it jumps, free; dashes for a charge, **the way it faces whatever is asked**
  (`MotionDash.straight`: a horse does not turn on the spot), running out into its gait through
  `reined()`, so a dash is felt as speed gathered and given up; jumps again in the air and
  dashes there, each once before it lands and each for a charge; and jumps out of a dash for a
  charge more. These are four nodes of their own with a horse's numbers (`RideDash`,
  `RideAirJump`, `RideAirDash`, `RideDashJump`, on the dash's and the jump's scripts), which
  `dash_now()`, `air_dash_now()`, `air_jump_now()` and `dash_jump_now()` hand a rider in place
  of the walker's own, and `_mounted_air_table()` is all a mount answers in the air. A mount
  never slides, crouches, kicks off or runs along a wall, climbs a ledge, flies, glides, dives or
  runs on water, and the tree's own dashes (`Charge`, `Blink`) stay on foot: whether a skill
  should change a mount's is Roberto's to say. The numbers are placeholders (28 m/s for half
  a second on the ground; 24 m/s in the air). **A rider fights from the saddle** (Roberto,
  November 2026, after Elden Ring: "a sweep to the side the game detects enemy presence", and
  spells with "a longer cast time while mounted"). Riding and the mount's jump in the air are
  `armed`; its dashes are not, a burst being committed. **An attack made riding is the mount's
  sweep**, whatever state the legs are in (`MotionState.opener_now()`, `sweeps()`): down the
  side a foe is on (`MotionRide.sweep()`: the foe locked on, else the nearest on its feet
  within `sweep_reach` 5 m, else the right), its box beside the mount and not before it
  (`AttackMove.aside`, 1.5 m to that side), the mount kept on its line (`AttackMove.turns`
  off) and at its pace (`pace` 1). Pressed again it sweeps again, the side found anew; there
  is no mounted combo, charged swing or thrust. **A spell is cast riding as on foot, taking
  longer** (`MotionState.cast_share`, 1.5 on the Ride node, read through `cast_share_now()`
  by `ActionCast`, which stretches its time and its release mark by it). The two sweeps are
  `ride_sweep_right.tres` and `ride_sweep_left.tres`, their clips the combo's first two swings
  as placeholders; what a blow does to a rider, and companions fighting mounted, are not
  built. The leader's machine announces its jumps and dashes (`jumped`,
  `dashed`, from `StateMachine.changed`). The HUD shows the party's rows, the leader's with their
  Energy in charges (`PartyRow`, §17). **Slopes change the walk**: `grade` is the rise over run
  along the way it goes, and a climb steeper than `CLIMB_FROM` (0.2) slows it toward `CLIMB_SLOW`, a
  descent toward `DESCENT_SLOW`. **Stairs do not** (Roberto, October 2026): on built stone
  (`on_stairs()`, a short ray under the feet finding the group `stone`: the Tower's stairs, its
  base, its floors; rayed, since a walker standing still touches nothing to read it off) a walker
  keeps its full pace. Stairs are slid like any descent since November 2026. Every walker tells its
  body how it moves each step (`Avatar.set_motion()` with an `Avatar.Motion`: `GROUND`, `SPRINT`,
  `DASH`, `AIR`, `SLIDE`, `SWIM`, `CROUCH`), so the body plays the take-off, the jump's loop and the
  landing, the dash, the sprint, the slide, and leans into a climb or back against a descent (§18).
  **Moves are heard as moves**: a slide or a dash lays no footfalls, the jump, the landing (from a
  fall faster than `LAND_HEARD`) and the dash play sounds of their own, and a slide hisses for as
  long as it lasts, louder the faster (`_hush_slide()`); the footfalls used to run on at eight a
  second under a slide.
- **A walker's motion is a state machine** (the `[Movement]` branch, November 2026; built after the
  developer's `soulslike-rpg`). `world/walker.tscn` is the body every marcher is, and the leader's
  and the followers' scenes inherit it, so there is one machine to tune. Under its `Machine` (a
  `StateMachine`) stand the ways it moves, each a `MotionState` (`world/motion/motion_state.gd`,
  `world/motion/states/`): `Idle`, `Walk`, `Run`, `Jump`, `AirJump`, `DashJump`, `Fall`, `Mantle`,
  `WallKick`, `Dash`, `AirDash`, `Slide`, `Crouch`, `Swim`, `Ride` and `Down`, a mount's four
  bursts (`RideDash`, `RideAirJump`, `RideAirDash`, `RideDashJump`) and the eight a skill of the
  tree opens (below) (a script may serve several nodes: the five jumps are `MotionJump`, the six
  dashes `MotionDash`, the two slides `MotionSlide`, told apart by their exports, `cost` and
  `clip` among them). **`Walker.move()` is one physics tick**: it reads the water, hands the tick to
  the machine, whose state under way writes the velocity (`State.physics()`), and only then moves,
  so what a state decides is felt the same tick; a state therefore sees the floor as the last move
  left it. **Being in the air is the walker's own to know**: a state that leaves the ground calls
  `Walker.take_off()`, and the walker itself touches down after it has moved (`_touch_down()`: held
  to the floor again, the air moves its own once more), whichever state is under way. It used to be
  the Fall state's to notice, so a swing begun in the air landed unnoticed, was left with no hold on
  the floor, and flickered between falling and landing for ever (November 2026). Afterwards the
  walker turns, lays footfalls and tells its body how the state shows (`MotionState.shown()`).
  **States never read the keyboard**: they read the walker's `MotionInput`
  (`world/motion/motion_input.gd`), the velocity asked, the grip, the way a dash was asked along and
  an `InputBuffer` of presses, which the leader fills from the player and a follower from its
  steering. That is what lets one machine move both. **What a press leads to is decided in one
  place**, the tables of `MotionState` (`ground_table()`, `air_table()`, and `hover_table()` for
  jump held on in the air), which every state answers with in `react()`; `Walker.press()` leaves a
  press in the buffer for the state that can take it, and `jump()`, `dash()` and `slide()` press and
  say whether it was taken at once. The buffer counts physics ticks, not milliseconds, so time
  slowed for a blow cannot shorten it and a probe replays the same. What is not a way of moving
  stays on the walker as what the states call: the water, the grade, the footing, the mount and the
  shape, the sounds. `swimming`, `sliding` and `airborne` are still the walker's to read, set by the
  states as they are entered and left. Getting on a mount takes a walker out of a slide or a dash.
  **Deep water takes a walker out of any state into `Swim`** (`machine.change_state()`, forced),
  **but only once it is in the water**: the map's depth under it must pass `SWIM_FROM` (1.45 m)
  *and* its feet must stand that far under the surface, and the state under way must not keep it
  over the water (`MotionState.over_water()`: flight and the run over water do). The depth alone
  used to force it, at any height, so a jump off the water, a glide or a fall over a lake became a
  swim in mid-air (the review of the skills, November 2026).
- **A way of moving learnt is a state, never a switch on the walker** (the `[Action]` branch,
  November 2026). A state a skill of the tree opens names that skill's key on its node
  (`MotionState.skill`), and every table asks `MotionState._open()` before it goes there:
  the state is skipped until the walker knows the skill (`Walker.knows()`).
  `PlayerBody.equip()` hands the walker what its Character holds of the tree
  (`Walker.learn()` with `Character.skills()` and `Character.sword_skill()`), again whenever
  the kit changes; **only a walker dressed as the leader ever knows any**, the tree being the
  leader's alone (§13). Where a skill takes the place of a plain move, the tables ask for the
  move through one chooser (`dash_now()`, `air_dash_now()`, `slide_now()`), so a crouch out
  of a dash or a mantle's slide goes to the skilled state as a press does. The eight, with
  their keys, names and numbers all placeholders for Roberto to rewrite:

  | Node | Script | Skill | What it is | Paid with |
  |---|---|---|---|---|
  | `Fly` | `MotionFly` (`fly.gd`) | `flight` | jump held on in the air (`hold`, 0.5 s) lifts the walker and carries it where steered while jump is held | `drain`, 0.75 of a charge a second; none begins under `least` |
  | `Glide` | `MotionGlide` (`glide.gd`) | `glide` | jump held on while falling keeps the fall to `sink` (2 m/s); takes to flight again once the Energy pays for it | free |
  | `Slam` | `MotionSlam` (`slam.gd`) | `slam` | crouch in the air dives straight down (`dive`) and bursts where it lands (`blow`, about the walker), then stands `stand` | a charge |
  | `WallRun` | `MotionWallRun` (`wall_run.gd`) | `wall_run` | in the air beside a wall, going along it at `least` or faster and no longer rising past `rise_most`, runs on it `time` (1 s), hardly falling; once before landing (`Walker.wall_ran`); a jump kicks off it | free |
  | `Stride` | `MotionStride` (`stride.gd`) | `water_stride` | come at a run to water past wading (`from_depth`), or down onto it at a run, runs on over its surface; a jump leaves it | `drain`, half a charge a second |
  | `Charge` | `MotionDash` | `overbear` | the ground dash, which strikes what it passes (`strikes`, a blow that breaks a wind-up) | a charge, as the dash |
  | `Blink` | `MotionDash` | `blink` | the air dash, faster, which no blow reaches for as long as it lasts (`untouchable`) | a charge, as the air dash |
  | `LongSlide` | `MotionSlide` | `momentum` | the slide, which runs on over level ground at the speed it has | `drain`, half a charge a second |

  Flight and the slow fall are asked for by `hover_table()`, which a jump and a fall answer
  with after their presses. A wall run ends on the ground and begins only once the leap has
  all but stopped rising, so a jump beside a wall is still a jump; flight that touches the
  ground stands; the run over water ends on a mount, when the walker stops running, when the
  Energy is spent (it falls, and so sinks into a swim) or where the bottom rises under it.
  A dive and a striking dash open the walker's one hit box themselves (below).
- **A walker has two machines, its legs and its torso** (Roberto's idea, November 2026, so that
  things are done on the move). `Machine` holds the ways it moves (MotionState, above) and alone
  writes its velocity; **`Actions`** (a second `StateMachine` on `world/walker.tscn`) holds what
  it does meanwhile, each an **`ActionState`** (`world/motion/action_state.gd`,
  `world/motion/actions/`): `Ready`, which does nothing, `Attack`, `Stagger`, and on the
  leader's scene alone `Cast` (§13a). `Walker.move()` steps the
  action first, then the legs, every tick, so a walker swings while it walks, runs, dashes,
  slides or falls, and the legs' state is what the swing reads. **An action never writes
  velocity.** It reaches the legs two ways only: `Walker.pace_share`, the share of the pace asked
  that `paced()` lets through, and `holds_legs()`: while it is true `Walker.committed()` is, and
  every legs state answers presses through `MotionState.answer()`, which leaves them waiting in
  the buffer. **The body shows both**: the legs' clip plays on the whole body as before, and the
  action's clip is laid over the upper body alone by a skeleton modifier (`ActionModifier`,
  `characters/action_modifier.gd`; `Avatar.play_action()`): every bone from the Spine up is
  turned toward the clip's pose, eased in and out, after the animation has posed the body.
  A new thing done on the move is a new ActionState; one that must root the walker says so with
  `pace_share` 0 and `holds_legs()`, and needs no state among the legs.
- **The Base Attack is a combo of three swings, and a swing of its own out of each way of moving**
  (Roberto, November 2026: melee after Elden Ring's, on Deadlock's movement). `attack` (left mouse,
  R1) is a press like the others; `Ready` takes it and `Attack` (`ActionAttack`) chooses the swing
  (`take_up()`), an **`AttackMove`** (`world/damage/attack_move.gd`, a resource: its clip, how long
  it lasts, the marks between which its blow can land, its damage, its box, the share of their pace
  the legs keep, and how fast a walker standing steps into it). Pressed afresh it is **the legs' own
  where they name one** (`MotionState.opener`, set on the state's node: a dash the `lunge`, a run
  the `run_attack`, a slide the `slide_attack`, everything in the air the `jump_attack`, whose box
  stays open until the walker lands), and otherwise the combo's next (`ActionAttack.combo`:
  `combo_1`, `combo_2`, `combo_3`). **Every swing counts as a step of the combo, a lunge or a jump
  attack too** (`Walker.combo_step`), so a lunge is followed by the second swing and the third; the
  last step ends the combo. The count is kept `chain_time` (1 s) after a swing and then starts over.
  Swimming, lying fallen, a dive and a mount's dashes are not `armed` and have no attack;
  riding has one swing of its own, the sweep (above, "A rider fights from the saddle"). **The swing is
  counted on the action's own clock**, never read off the clip (the clips are borrowed placeholders,
  fitted to the move's time): the hit box opens at `active_from` and closes at `active_until`.
  **Until the window has closed the swing is committed** (`holds_legs()`: no jump, dash or slide,
  and the legs at the move's `pace`); in recovery a waiting attack chains the combo's next swing in
  place, and a jump, a dash or a slide the legs then take ends the swing (`MotionState.bursts()`).
  The attack costs no stamina. **The swings are a sword's while one is wielded, and punches
  otherwise** (Roberto, November 2026: "the player should use a sword"): `Walker.arm()` takes the
  `Weapon` the Character wields (`PlayerBody.equip()`, asked again whenever the kit changes) and
  puts its model in the right hand (`Avatar.hold()`, a `BoneAttachment3D` on the hand's bone, set
  again when the body wears a new model). Armed, a swing plays the move's `clip`, lands its damage
  times the weapon's `might`, and what the leader's rings add to every blow of a weapon, and reaches
  `reach` deeper; bare-handed it plays the move's `bare_clip`, lands `BARE_MIGHT` (half) of it in a
  box `BARE_REACH` (three quarters) as deep (`ActionAttack.damage_of()`, `_box()`). Companions and
  foes carry no weapon and are not scaled by one. A new way of moving brings its swing with no edit
  to the Attack action, which is where this departs from the reference's if-chain on the previous
  state.
- **What the tree changes about the sword is read off the walker, never branched on a skill's
  name** (the `[Action]` branch, November 2026). A sword skill is a `SwordSkill`
  (`characters/skills/sword_skill.gd`, `Skill.sword`), every one the leader knows is folded
  into one (`SwordSkill.merged()`: the swings added one after another, the scales multiplied,
  the switches on when any turns them on, the largest poise and second strike, the first
  heavy swing; the ones that loose a spell kept apart, `loosing`, each asked in its turn) and
  the walker carries the sum (`Walker.sword`, an empty one for whoever knows none). A new
  sword skill is a resource with these fields set, or a new field read in one place:

  | Field | What it changes | Read by | Placeholder skills |
  |---|---|---|---|
  | `extra` | swings added to the combo's end | `ActionAttack.swings()` | Fourth Swing |
  | `charged` | a heavy swing that ends the combo when attack is held through a swing, on the ground | `ActionAttack.physics()`, in recovery | Charged Swing |
  | `opener_scale` | a swing made out of a dash lands harder | `ActionAttack._blow()` | Riposte |
  | `keeps_chain` | a swing out of a ground dash mid-combo is the combo's next, not the lunge | `ActionAttack.take_up()` | Unbroken, Dominion |
  | `poise` | a blow no heavier than it does not reel a walker out of a swing | `Walker.take_blow()` | Poise, Dominion |
  | `breaks_on_last` | the combo's last swing cuts a wind-up short whatever its weight | `HitBox.breaks`, `Foe.take_hit()` | Sunder, Reckoning |
  | `echo_share` | every swing strikes a second time, lighter, as its window closes | `ActionAttack.physics()`, a second opening of the box, `ECHO_TIME` (0.125 s) long | Twin Cut, Reckoning |
  | `looses`, `looses_slot`, `loose_on_every`, `loose_share` | a spell of its own, or the one set in a slot of the Grimoire, loosed as a swing's blow opens (the last swing, or every one), at a share of what it does | `ActionAttack._loose_spells()`, `SpellBook.loose_from_swing()` (§13a) | Ruin, Shifting Edge, Spellblade |

  The review of the skills (November 2026) fixed two things here: Unbroken refused a swing
  out of an air dash (the count is kept only through a dash on the ground), and a charged
  swing after a lunge kept the lunge's scale.
- **Speed is shown** (Roberto, November 2026; the first try, dark streaks scattered ahead of
  the walker, he found ugly). Every walker carries a `MotionTrail`
  (`world/motion/motion_trail.gd`, after Deadlock's dashes, which leave a bright streak behind
  the hero): above 11 m/s on the level (a dash, a slide, a jump out of either) or falling fast
  it lays a handful of thin streaks of light along the way it came over the last 0.3 s, at
  different heights and a little to either side of the body, thinning to nothing at their
  tails. They are drawn by the effects' ribbon (`effect_ribbon.gdshader`, §18), laid over the
  picture with a dark rim, where they used to add their light to it and were lost on the
  sand. **A second jump leaves a ring** under the feet (`JumpRing.leave()`,
  `Walker.show_ring()`): the kit's `leap.tscn`, opening out and gone in a third of a second.
  **A hard landing raises the ground's own dust** (`ExplorationArea._on_party_landed()`, from
  `Walker.landed`): `dust.tscn`, larger the harder the landing, in the colour of the ground
  under it (`dust_colour()`, which the Overworld answers from the terrain), and none into
  water.
- **The camera is steadied four ways** (`WorldCamera`; the `[Effects]` branch, November 2026,
  after the cameras read for `documents/EFFECTS.md` §7). **A jump does not move the horizon**:
  while its subject is in the air (`_aloft()`) it follows their height at `EASE_ALOFT` in
  place of `EASE`, never further behind than `LEASH`, and is back on their head as they land;
  measured, a jump of 1.76 m lifts what it looks at 1.00 m. **It leads a subject at speed**:
  what it trails is a point ahead of them the way they go (`_lead_ahead()`, up to `LEAD_MOST`),
  since a camera that eases after a gallop of 20 m/s is otherwise left looking 3 m behind
  it; not while they are locked on a foe, which is what is looked at then. **Speed is felt by
  distance before the lens**: past a run's pace it stands back by up to `SPEED_PULL` of its
  reach and opens the lens by up to `SPEED_LENS` (4°, where it was 8°), both on one eased
  share (`_hurry`). **What the leader is locked on is kept in the frame by height**: where
  it stands on the screen is read each frame, and one above or below a band of it
  (`QUARRY_BAND`: a foe high over the leader, or far under) tilts the camera after it, at
  `QUARRY_TILT`, and only then, so the player's own tilt is theirs while the foe is in view.
  **A hard landing dips the picture** and lets it back (`dip()`, from `Walker.landed`, which
  every walker now announces with how fast it came down; `ExplorationArea` dips for the
  leader). The lead, the pull and the lens stand still for `Settings.reduce_motion`, and the
  dip with screen shake off. Not built: a soft drift round behind the way the leader goes,
  which wants a setting of its own on the page before it is switched on for anyone.
- **A walker climbs a ledge it can reach** (`Mantle`, `MotionMantle`, after Deadlock's): in the
  air with jump held and a ledge just ahead (`Walker.ledge_ahead()`: a wall within 0.6 m the
  way it faces whose top lies 0.3 to 1.25 m over its feet, flat, with room for its body), it
  is carried up the face and in over the top in 0.3 s, free; a jump takes it to ledges 2.9 m
  up and a double jump to 4.6 m (what the walker reaches, measured, is §15a's table). **A slide may be begun on any ground in a dash, out of a climb with crouch held,
  and for 0.4 s after either** (`Walker.slide_window`), as Deadlock's dash-slide and mantle
  glide. **The second jump rises as high as the first** however it was pressed and however
  fast the walker fell (`AirJump` is not cut short on release, and sets its rise afresh).
- **The party can be hurt, and falls** (November 2026). Every walker carries a `HurtBox` on the
  PartyHurt layer. `Walker.take_blow()` takes a blow's damage from **the Character's own Life**
  (`Walker.record`, `Character.life_lost`: the pool kept between fights, so the HUD's row and
  the pause overlay read it), flashes the body and says `hurt`; with Life left the walker
  **reels** (`ActionStagger`: the legs held, knocked back from where the blow came, a swing cut
  short, unless the blow is no heavier than the `poise` a skill of the tree gives its swings)
  and is out of reach of blows `HURT_SAFE` (0.5 s); with none it **falls** (`MotionDown`:
  it lies, takes no press and no blow) and says `fell`. **The first moment of a dash is out of
  reach too** (`MotionDash.safe`, 0.125 s), so a dash timed to a blow goes through it. A walker
  with no Character behind it (a called creature) is not struck. `Walker.mend()` gives Life
  back and says `mended`; `Walker.rise()` gets a fallen walker up, with a little Life if it
  has none.
- **A fight out in the world is settled in the world** (`Overworld`; the fight of turns, its
  result screen, its experience and its scars are deleted, Roberto, November 2026).
  **A foe that falls leaves its Sora at once** (`Foe.bounty()`, its Nightmare's `currency`,
  none for a villain; `EnemyGroup.foe_fell` to `SaveData.earn_bounty()`), and the counter
  ticking up is the only word of it: no headline says a foe fell (Roberto, November 2026).
  **A pack's fall is the fight won**: `_on_pack_fallen()` hands `SaveData.reward()` the
  pack's key, the Sora the whole band is worth over what its foes left (`Encounter.currency`)
  and what its Nightmares carried (`Nightmare.loot`), a notice for each thing taken: the pack
  is **recorded as cleared** (it is not placed again, `SaveData.encounters_cleared`) and
  everyone of the party gets back half of the Life they had lost
  (`Character.recover_after_fight()`). A band whose `Encounter.opens_step` is set opens a step
  for the Grimoire's spells as it falls (`SaveData.open_step()`, the grant named
  `band/<key>`, so once a band; §13a), and the news says "A Step Opens" with the count. A
  companion who falls lies until the fight is over: when the pack falls, or once no band is
  alert or chasing any more, they get up (`_after_fight()`). **The leader's fall is the fight
  lost, as a soulslike has it** (Roberto, November 2026): the leader is held
  (`PlayerBody.Hold.DEFEAT`), `SaveData.fall()` leaves the Sora carried where they fell
  (`dropped_sora`, `dropped_at`; what an earlier fall left and was never taken back is lost)
  and makes everyone whole, the news says the party falls, and after `DEFEAT_STAY` (2.5 s)
  the world is loaded anew with the party at the last site rested at (the Tower until
  another). Nobody scars and no journey ends.
  **What was left stands where the leader fell** as a `SoraCache` (`world/sora_cache.gd`, a
  light and a mote, a placeholder for Roberto's own mark; raised as the world loads,
  `_mark_dropped_sora()`): walking into it takes the Sora back (`SaveData.reclaim()`).
- **Sites to rest at** (`RestSite`, `world/rest_site.gd` and `.tscn`; Roberto, November 2026,
  after Elden Ring's Sites of Grace). A site is a placeholder stone with a post and a light,
  under `Actors` with a `key` a save keeps and a `display_name` the player reads (a placeholder
  of mine): the canyon's mouth, the city's north gate and the forest's edge. **The Tower is one
  too** (`SaveData.TOWER_SITE`), always known, rested at in its Berth, with no node. The leader
  **finds** a site by coming within its `reach` (2.5 m; `SaveData.find_site()`, the news saying
  "Rest Site Found"), and the prompt offers to **rest** there; the Rest page (`RestPanel`, the
  Berth's, opened for the site) mends everyone, **brings back every band beaten but the
  bosses**, makes the site the one a fall wakes at (`SaveData.rest_at()`), and saves. When any
  band came back, **the world is loaded anew behind a fade**, which is what stands them up again;
  a boss stays beaten (`SaveData.bosses_beaten`, kept as its band falls, `EnemyGroup.boss`). A
  fall wakes the party at the last site rested at (§14), the bands beaten staying beaten.
  **Travel** is the Map's (§17): a site found is a row there, and a yes to its question closes
  the menu and asks the world (`PauseMenu.travel()`, `travel_wanted`, `Overworld.travel_to()`),
  which refuses while a fight is on (`aggro.on`) or for a site not found, and otherwise stands
  the party before the site's stone (`RestSite.arrival()`, 2 m out the way it faces; inside the
  Tower by its door, for the Tower) as the world loads anew. **Whatever loads the world anew goes
  through `Overworld._reload()`** (a fall sets the same `_leaving` itself): the world writes
  where the party stands into the save every tick, and would write over the spot a rest, a fall
  or a journey has just set while the fade runs.
- **Bands stand in every biome but the city** (November 2026, placeholders of mine for
  Roberto to move): wisps, husks and the warband's old ground about the Tower on the sand
  (`Pack1`..`3`, `Pack6`, `Pack7`), the wraiths patrolling the canyon's corridor (`Pack4`), the
  warband in it (`Pack5`) and the boss at its south end (`Boss1`), golems lying in wait on the
  hills (`Golems1`, `Golems2`), and wraiths and husks in the forest (`Pack8`, `Pack9`). A band
  more than `EnemyGroup.AWAKE` (96 m) from the party stands still, costing nothing.
- **Aggro is one node's to know** (`AggroWatch`, `world/aggro_watch.gd`, made by the
  Overworld; Roberto, November 2026: the HUD is there only when it is needed, as Elden Ring's
  is, and aggro is what sets the battle music). Every physics tick it asks every band whether
  it is after the party (`EnemyGroup.hunting()`) and says `began` the tick one is and `ended`
  once none has been for `grace` (3 s), so a band that loses the party and finds it again a
  breath later does not end one fight and begin another. The Overworld answers both the same
  two ways: `WorldHud.set_fighting()`, which keeps the party's rows, the spells and the Sora
  up for as long as the fight lasts (otherwise they fade out and come back for a while when
  one of them changes, `wake()`, or stay for a player who set `Settings.hud_always`; §17),
  and `_play_place()`, which plays the battle's track while `AggroWatch.on` holds out in the
  world and the place's own again after. **`hunting()` is not `fighting()`**: a band hunts
  from the moment it chases, however far off it is, and that is what the HUD, the bars over
  the foes, a boss's bar and the music follow; it fights only within `ENGAGE` of someone of
  the party, and that is what its foes and the companions act on.
- **The leader locks on a foe** (`LockOn`, `world/lock_on.gd`, a node of the leader's scene;
  after Elden Ring's and the reference's `lock_on.gd`). On `lock` (Q, middle mouse, R3) it takes,
  of the foes that can be struck (`Foe.lockable()`, the group `foes`), in `REACH` (24 m), ahead
  of the camera and in plain sight, **the one nearest the middle of the screen**, and names it
  three ways: to the walker (`Walker.quarry`), to the camera (`WorldCamera.watch()`) and, by
  the leader's `locked` signal, to the HUD, which marks it (`LockMark`, the four-pointed star
  in the world's ink). **While it holds, the camera keeps the foe ahead**: every frame it turns
  the bearing it is asked for toward the foe the short way round (`_keep_quarry_ahead()`), and
  the mouse and the right stick no longer turn it (they still tilt it); **a flick of either
  moves the lock** to the nearest foe that side on the screen (`FLICK` pixels of mouse, the
  stick past `FLICK_STICK`, no oftener than `FLICK_REST`). **The leader squares up** to the foe
  while the way it moves does (`MotionState.squares_up()`: standing and walking, so walking is
  circling it; a run, a dash and a slide face where they go) and a swing begins turned toward
  it. It lets go on the key again, when the leader is held, when the foe is further than
  `LET_GO` or stays out of sight `LOST_TIME`; **when the foe falls it goes to the next in
  view**, or lets go with none. There are no clips for walking aside or backwards yet: a leader
  circling plays the forward walk.
- **Blows are found by a `HitBox` and answered by a `HurtBox`** (`world/damage/`, after the
  reference's pair). Every walker has a `Hit` box, shaped and set on the ground in front of it by
  the move in play. While open it looks every physics tick, after its wielder has moved, **and along
  the way it came**: it sets its box down at steps (`STEP`, 0.25 m) from where it was the tick
  before to where it is, so a lunge never carries it through a target between two ticks, and it asks
  the physics outright with the box at each place (`SpaceQuery.areas_under()`) rather than waiting
  on an area's overlaps, which answer a tick late for a body that has just moved (Jolt). It strikes
  each `HurtBox` on its mask **once an opening**, and one closed before it has looked still looks
  once. A `HurtBox` is an `Area3D` on the layer of whose it is; it decides nothing, says
  `damaged(hit)` for its owner to answer, and is passed through while not `active`. **A walker has
  one box and several things that open it** (its swing, its striking dash, its dive), **so each
  names itself**: `HitBox.open()` takes who opens it (`by_whom`), and `HitBox.close()` told who
  closes does nothing unless the opening is still theirs. A swing ending used to cut a striking dash
  short, and the dash ending the lunge (the review of the skills, November 2026). An opening also
  says whether its blow breaks a wind-up (`breaking`) and whether the box stands round its wielder
  rather than in front of them (`about`, a dive's burst). A foe's box has the one opener and names
  none. **A blow that lands holds time a moment** (`HitStop.hold()`, 0.06 s at a twentieth, counted
  in real time, off with `Settings.hit_stop`).
- **`FollowerGroup` and `Follower`.** One follower per party member after the leader, each holding a
  **slot behind them**: `PlayerBody.slot_for(place)` gives the two
  behind either shoulder (`SLOT_BACK 3.5` m behind, `SLOT_ASIDE 2` m aside) and the tail
  (`SLOT_TAIL 3.5` m behind), with a second such shape behind that for whatever creature was
  called, all in the leader's own frame, so the shape turns with them. A follower *gravitates*
  toward its slot — it is never pinned to it — catching up at `1.25 ×` the leader's speed.
  `FollowerGroup.form()` rebuilds the line whenever the party changes.
- **Nobody stands inside anyone.** A follower's mask takes in the world, the leader and the other
  followers, so the bodies are solid; the leader's does not, so the party never blocks the player.
  Instead each follower **yields**, the way the reference project's NPCs do: `crowd_push()` sums an
  away-vector from everyone inside `PERSONAL 1.2` m, weighted by how close they are, and the
  steering adds it at `0.5 ×` the leader's speed once it is worth more than `YIELD_STIR 0.15`. Walk
  into a marcher and they step aside.
- **They walk into place, they do not rain down.** `Follower.setup()` places each one on its slot
  and drops it onto the floor the **leader** stands on: `_grounded()` rays only from `GROUND_LIFT`
  (1.5 m) above to `GROUND_DROP` (2.5 m) below that height and only accepts an up-facing surface, so
  a deck overhead or a ramp buried under the floor can never claim it — the bug that put the party
  on the tower's second floor, or dropped it out of the world. With no floor there at all it musters
  on the leader.
- **They go round what is in the way** (context steering, `Follower._steer()`). Every tick a
  follower scores a dozen headings by how far each leads toward its slot, less how much stands in
  its way — a prop or wall within `PROBE 1.6` m, ground that rises more than a walker climbs or is
  too steep to stand on at 0.6 and 1.2 m ahead, or someone of the party standing that way — and
  walks the best. One that still stalls against something follows along it to the clearer side for a
  second, and one left more than `LOST 28` m behind catches up at its slot. A follower put down
  outright (catching up, the trail forming, after the lift) is set where its body fits and the
  leader can see it (`Follower._fitting()`), on the way from its slot toward the leader: the Tower's
  walls are shells, so a body set down inside one touches nothing and could never get out. Circling
  a rock formation's cliff, the old seek-and-push left a follower 48 m behind for most of the walk;
  now none strays past 3.2 m (the world probe checks it).
- **They are not twitchy.** Following has hysteresis: a follower starts walking only when its slot
  is `SETTLE 0.6` m away and stops again within `REST 0.25` m, so a step by the leader no longer
  shuffles the whole line.
- **They fight, by pressing what a player presses** (`Follower._fight()`, November 2026).
  With a foe to fight (`_foe_to_fight()`: the one the leader is locked on, else the nearest
  foe of a pack that has come to blows, never further than `FIGHT_REACH` from the leader) a
  companion runs in to arm's length round whatever is in the way, turns to it and swings **a
  burst of one to three of the combo**, chaining them in their recoveries through the same
  `Actions` machine, then stands off a breath before the next. **It may dodge, but not as a
  rule** (`sense_blow()`; Roberto: never unkillable dodgers): told a blow is winding up at it,
  it dashes aside a reaction's time later only if it faces the blow, has a charge of Energy,
  is not held in a swing or reeling, has not dodged in the last `DODGE_REST` (3 s), and a roll
  from its own seeded luck comes under its chance (30% and 5% a point of Dexterity, 70% at
  most). The player's own walker is told nothing. `fights` turns a companion's fighting off.
- **They jump, dash, run and slide with the leader, by the same machine, on stamina of their
  own**: each presses what the leader pressed a beat after them (`JUMP_LAG` 0.12 s a place in the
  trail, on `PlayerBody.jumped` and `dashed`, counted in physics ticks: `Follower._echo()`), so a
  companion out of charges walks where the leader dashed; it runs while the leader runs
  (catching up at `SPEED_EDGE` times the leader's `pace()`), and holds crouch while the leader
  slides or crouches. A companion knows no skill of the tree, so where the leader flies, runs
  on a wall or over water it does what its plain states do.
- **They linger.** Once the leader has stood still `LINGER_AFTER` (5 s) and a follower has come to
  rest, it **lingers**: it stays where it is whatever the leader does, each on its own, never
  talking and never turned to the others, until the leader walks off further than `LINGER_REACH` (9
  m), when it runs after them. It holds **one pose of its own on a loop, and never changes it**
  (Roberto, October 2026: one animation for their personality; `Character.linger()`: the Character's
  own `linger_pose` once Roberto sets it, otherwise a placeholder picked from the set for the
  attribute they lead with, `Character.RESTING_BY_LEAD`: Strength's guard, folded arms and raised
  shield, Dexterity's squat, crouch ready to spring and folded arms, Intellect's spell held in the
  hands, torch and squat, Psyche's kneel, lantern and folded arms), turning slowly to look a way of
  its own (`GAZE_SWING` either side). The same pose is the one it stands in on the Party page's
  profile. **A lingering companion can be talked to**: within `Overworld.TALK_REACH` (2.5 m) the
  prompt offers "Talk with …", and the talk opens the Hades-style conversation between the leader
  and them, the two turned to each other, with the next of the placeholder banters
  (`Overworld.BANTERS`, `dialogue/library/banter_*.tres`, Roberto's to write).
- **Everyone faces where they walk.** `Walker._turn()` eases the body's yaw toward its motion every
  frame, and `floor_snap_length` keeps them on slopes, so the tower stair can be climbed.
- **The map.** `WorldMap` (`interface/world/map.gd`) draws one **pre-rendered aerial image** of the
  whole continent (`world/terrain/maps/map.png`) and paints marks on it from world coordinates, each
  told by its shape alone and never by a name (`MapMark`; Roberto, October 2026: no "The Party" or
  "The Tower" over the map). The picture is drawn only inside its own four corners
  (`_sheet_outline()`), and the map past them is filled with the mean colour of the picture's edges
  (`_sea()`): drawn over the whole map, zoomed out it smeared its edge pixels across the dark in
  streaks. **It is the pause menu's map and the only one**: the corner map over the world, which
  followed the party inside a compass ring, was let go (Roberto, October 2026: the continent is too
  large for it to say much, and the map is a key away), and with it the setting that held it still.
  **It shows only the way**: the Tower (a four-pointed star) and the party (an arrow pointing the
  way the leader faces), never a pack or a relic (Roberto, October 2026: "just an orientation
  visual"), and the player's **pins**, in the beacons' pale blue (`Palette.BEACON`). **Every pin
  also stands a beam of light in the world** (`Beacon`, `world/beacon.gd`, after Elden Ring's
  beacons): an upright quad on the ground at the pin, turned to the camera about its own axis,
  brightest down its middle and at its foot, never fogged and widened with distance so it reads from
  across the map (`world/beacon.gdshader`; colour, width and fade in `world/beacon.tres`, a
  placeholder look). The overworld raises them as it loads and again whenever the pause menu closes,
  since its Map is where pins are set (`Overworld._raise_beacons()`). The pause menu's Map page
  shows the whole sheet and **zooms and drags** like an image program's hand tool: the wheel and a
  pinch zoom round the pointer (`zoom_at()`, up to `ZOOM_MOST` 12×), a drag or a two-finger swipe
  slides it (`pan_by()`), held on the sheet, and in marker mode (`marking`) a click that did not
  drag sets or lifts a pin; the page's own keys zoom and show the whole map again (§17). **The hand
  is `PanZoom`'s** (`interface/widgets/pan_zoom.gd`, `WorldMap.view`), the one mapping between a
  chart's own coordinates and the pixels of the control that draws it, which the tree of skills is
  looked over with too (§17); the map keeps no transform code of its own. The sheet is drawn as one
  textured polygon (the control's rectangle) whose corners carry the sheet's coordinates, so
  turning, zooming and panning are all one mapping. **The plain maker paints the sheet**, north
  up (`WorldMap.sheet_turn` 0°), from the same height and colour it writes (§15a), and the map
  lays it over what the maps cover, read from the layout (`WorldMap.sheet_size` and
  `sheet_middle` are `WorldLayout.canvas()`'s size and middle, 1400 × 2400 m round (0, 600)), so
  a layout changed needs nothing changed here. The mapping preserves equal scale on both axes
  instead of stretching the long world into a square. No window is needed to rebuild it. It fills the **Map page** of the pause menu,
  where `pinning` is on: clicking the sands drops a pin, clicking a pin lifts it, and the pins live
  on the run (`SaveData.map_pins`, saved). Elden Ring's "find the map fragments" comes later; today
  the whole sheet is shown.
- **`EnemyGroup`** (`world/enemy_group.gd`, the overworld's `Pack1..5`) is a **band** of foes, what
  an `Encounter` (`world/encounter.gd`, a resource in `world/library/`: its Nightmares and any
  villains, the Sora the whole of it is worth, whether beating it opens a step) stands as in the
  world. **The node is the band's home and what its foes share, and never moves** (the `[Action]`
  branch, November 2026: every figure used to be a child the pack carried, so the pack turning swung
  them all round it). **Every foe is a body of its own** (`Foe`, `world/foe.tscn`: a
  `CharacterBody3D` on the Roamers layer with its `Avatar`, a `HurtBox` on FoeHurt, a `HitBox` that
  finds the party's, and a machine). The band decides what they do together and each foe does it on
  its own feet: its moods are **CALM** (it wanders round `home` within `wander_radius`, or walks its
  `Waypoint…` markers), **ALERT** (it has noticed the party and stops to face them `alert_time`),
  **CHASE** and **RETURN**; it names where its leader is to march and how fast (`march_to`,
  `march_pace`) and where its foes look (`look_to`); the first foe standing leads (`leader()`,
  `where()`, `facing()`) and the rest keep places in a wedge behind it, **turned the way the band
  last marched and never as the leader happens to face** (`slot_of()`). **It sees** `sight_range`
  (20 m) in a cone of `sight_angle` (160°) ahead of its leader with **nothing solid between**
  (`sees()`), and **it hears**: every walker with a Character behind it is as loud as how it moves
  (`Walker.loudness()`: silent standing, crouching or down; 6 m at a walk, 12 at a run, 18 in a
  dash, a slide, the air or a swing), and a calm band that hears one goes to look. Noticing (seen,
  struck, or shouted awake), it runs the party down and **its shout rouses every calm band within
  `shout_range`** (`_shout()`). It gives up when they are out of sight and hearing `lost_time`, or
  it strays past `leash`. A band far from everyone stands still (`awake()`, 96 m), and its foes'
  machines with it. **A band always comes to blows**: there is no fight of turns to stage any more,
  so the touch that began one is gone. Chasing, it is **hunting** (`hunting()`, above), and within
  `ENGAGE`, 8 m, of someone of the party it is **fighting** (`fighting()`), and from then **each foe
  fights for itself** (`FoeState`, `world/foes/`): `Keep` (its place in the band), `Chase` (it
  closes on whoever is nearest and decides: back off, strike, run in for a rested blow while a token
  is free, or stand off), `Circle` (it keeps its `ring` from its prey and may walk round them, so a
  band surrounds the party rather than queue), `Strike`, `Retreat` and `Stagger`. **What it chooses
  with is its temper** (`FoeTemper`, `world/foes/foe_temper.gd`, the resources in
  `world/foes/tempers/`: a Nightmare names its own, `Nightmare.temper`, carried over from the
  tactics profile it was once found by; one with none, and a villain, takes the plain one,
  `FoeTemper.PLAIN`; placeholders): its **blows** (`AttackMove`s, each with the range it is made
  from, `least` to `reach`, a `weight`, a `cooldown`, and whether it is `heavy`), its `ring`, how
  readily it circles (`flank`), how much likelier a heavy blow is against a prey that cannot answer
  (`punish`: reeling, or with its back turned), and the share of Life under which it backs off
  (`retreat_at`). Three blows exist: a quick one, a heavy one no blow cuts short, and a lunge from
  afar that bears the foe at its prey. A blow **winds up in plain sight** (the body flashes a
  warning, and the walker it is aimed at is told, `Walker.sense_blow()`), is open between its marks,
  and rests. **Only a few strike at once** (`AttackTokens`, 2). A blow on a foe takes its damage
  from its Life, flashes it and sets it reeling, **cutting its wind-up short unless its own blow is
  heavy or the blow is weaker than its poise** (a blow that breaks cuts any wind-up short); struck
  unaware, the band notices. **A fallen foe goes in mist** (Roberto, November 2026, as whoever
  leaves for the Tower does): at no Life it is out of its band at once (the next foe leads; it
  leaves its Sora, above), topples where it stands (`Foe.FALL_TIME`), lies a moment (`Foe.LIE`),
  then fades while a puff rises where it lay (`Avatar.vanish()`, which stands a `MistPuff`,
  `world/effects/mist_puff.gd`, in the scene itself so the puff outlasts the body: three wisps of
  painted smoke in the body's colour, on a clock of their own; a placeholder for Roberto's own
  effect, its numbers his to rewrite), and is freed `Foe.STAY` (2 s) after the blow. With none left
  the band is **FALLEN** and says `fallen(group)`: a fight won (above). **The band's node outlives
  the blow**: its foes are its children, so the Overworld frees it only `Foe.STAY` later, once its
  last foe has gone; freed with the blow that felled it, it used to take that foe with it at once.
  **A band may be a boss** (`EnemyGroup.boss`): nothing about how it fights changes, and the HUD
  shows its Life, all its foes' together, on the one bar at the foot of the screen in place of bars
  over their heads (§17). One exists, `Boss1`: a single Great Golem whose Encounter opens a step.
  Its name, its place and its numbers are placeholders. A pack lying in wait cannot be struck until
  it has stood up, nor any pack while the pause overlay holds it. It walks on the ground
  (`Terrain.ground_at()`) and only where the world's `_walkable()` lets it — dry enough to stand,
  not a cliff — so it never wades after the party. A foe's body masks the world, the barriers, the
  ground and the party's bodies. **A pack can lie in wait** (`dormant`, the hills'
  `Golems1`), after the reference project's golems: in **DORMANT** each foe lies as a boulder
  (`guise`, a rock scan sized by `guise_size` and the foe's stature, painted with the ground's own
  stone and sunk a quarter into the ground), its figures hidden, the pack still and off the map,
  with only a slow breath out of step between the rocks to give it away. Once the party is within
  `rouse_range` (7 m) it goes **ROUSING**: the rocks shake and rise over `rouse_time` (1.25 s),
  nothing stops it, and then the foes stand where they lay and **CHASE**. Back home after a chase it
  lies down again. (Its basin used to be a clearing in the old mountains' rock, its rocks among
  others; on the placeholder hills they lie in the open.)
- **`Npc`** (`world/npc.gd`/`.tscn`) is someone standing in the world who talks: a `Character`
  sheet, a `role` and, for a merchant, its `stock`, or for one who gives a quest, its `quest`
  (`Role.QUEST`: the talk is the quest's words for its stage, and moves it on, below). A **recruit** joins
  the roster once spoken to, and is not placed again once the run has them; a **healer** makes
  a hurt Character's Life whole (a placeholder service, since scars are gone), a **smith**
  raises a ring's tier and a **merchant** sells, each through the `ServicePanel`
  after the talk. **`NpcHost`** (`world/npc_host.gd`) is the one flow for every NPC, the world's
  and the Tower's: what the prompt offers as the party walks up (`cue()`, which the world shows,
  §16), the `Conversation`, then the recruit or the service. It acts only on talks it started, so
  the Tower's residents can share its `Conversation`. The Healer, the Smith and the Merchant
  keep Floor 1 of the Tower, and every companion on the roster who is not marching waits
  there too (§13, §16).
- **Quests are data, and someone gives them** (`quests/`; the `[Effects]` branch, November 2026:
  Roberto asked for "an NPC that gives a quest" in the city; after his prototype's quests, kept
  here as resources). A **`Quest`** (`quests/quest.gd`, one file in `quests/library/` each, every
  one listed in `quests/set.tres`, a `QuestSet`) has a `key` the save keeps its stage under
  (`SaveData.quests`: 0 never begun, then the stage open counted from 1, and past the last once
  it is done), a `title`, its `giver` (the `Character` an `Npc` of `Role.QUEST` stands for, which
  names the quest it gives), its stages in order, the words its giver says at each turn (`offer`
  before it is begun, `waiting` while a stage stands open, `thanks` at a stage a word with them
  ends, `after` once it is done; `Quest.words_at()`), and what it gives when it is done: `sora`
  and, with `opens_step`, a step for the spells (the grant `quest/<key>`, once). A
  **`QuestStage`** (`quests/quest_stage.gd`) is the line the Journal shows while it stands open
  (`{giver}` names the giver) and what ends it: a band beaten (`beaten`, its key), a relic found
  (`found`), or a word with the giver (`told`). **`QuestWatch`** (`quests/quest_watch.gd`, made
  by the world) moves them on from what the save already announces (`encounter_cleared`,
  `relic_found`) and from a word with a giver (`told()`, which the host calls after the talk):
  a quest is begun by its giver's first word, a stage met hands on to the next at once (a band
  beaten before the quest was begun counts as it opens; one beaten and brought back by a rest
  must be beaten again), and the stage past the last gives the reward. It says each turn
  (`advanced`), and the news says a quest begun or done. **Never a branch on a quest's key**: a
  new quest is a file and a line of the set. The one there is, "The Canyon Warband", given by
  Maren on the city's plaza (fell the warband in the canyon, come back; 40 Sora and a step),
  and every quest, line, name and number, is a placeholder of mine for Roberto to rewrite.
- **Companions are met in the world** (the `[Action]` branch, November 2026). A journey
  begins with the three who set out (`GameState.new_run()`; `new_run(true)` is everyone, for
  what must be tried with all of them, and `GameState.cast()` is everyone there is to meet);
  **the other eighteen stand in the city** as `Npc`s with `Npc.Role.RECRUIT`, nodes of
  `world/overworld.tscn` in a ring round its plaza, placeholder spots for Roberto to move. After the talk
  (`NpcHost._on_talked()`), **with room in the party the recruit joins it**; **with three
  marching the host opens the page it was given** (`NpcHost.set_offer()` with the
  `RecruitPanel`, `interface/panels/recruit.gd`, a page as every panel is), which only asks:
  either companion's place, or the Tower (going back is the Tower). A host given no page
  sends a recruit who finds the party full to the Tower. `SaveData.recruit(one, in_place_of)`
  does it: the one who gives up their place leaves the party, the recruit is copied into the
  roster and marches if there is room, at the leader's level (`match_levels()`, §13). **Whoever
  goes to the Tower leaves in mist**: a recruit where they stood (`Npc.leave_in_mist()`), and
  a companion who gives up their place from where they walk, which the host says *before*
  the roster changes (`NpcHost.sent_home`) so that the Overworld can fade the body that is
  about to be mustered away; `NpcHost.recruited` then musters the party anew. The Tower's
  roster lists, after those met, everyone still to meet as a black shape (§16, §17).
  **An Npc's body sleeps far from the camera** (`Npc.AWAKE`, 64 m: its `Avatar` stops
  processing), as a band does far from the party: eighteen more animated bodies made every
  frame several times as dear.
- **`Wildlife`** (`world/wildlife/`) keeps the small life of the world round the leader, stocked
  every `STOCK_EVERY` (0.5 s) a little way off where a spot suits it and let go once left well
  behind or fled, from a seeded generator: **flocks** (`Flock`) of bats over the green and gulls
  over the sands, wheeling round a drifting middle, their silhouettes built in code and their wings
  beaten in `assets/shaders/flap.gdshader`; **schools** (`School`) of Quaternius's fish circling a
  little under any water deep enough, scattering off and down when a walker wades close; **frogs**
  (`Frog`) on the banks of the forest's and mountains' waters, found from a spot in the water and
  the first ground a step out that stands over its level, croaking now and then and hopping in when
  a walker comes close; and **fireflies**, 160 glowing motes drifting and blinking over the green,
  bright enough for the bloom. Each creature shares `Critter`: its model fitted to a length and
  turned to face −z, a clip looped, and the nearest walker. Placeholders, for Roberto's own.
- **`Pickup`** bobs and turns over the sand with a small light. It holds an `Article` (`count` of
  it) and any others found with it (`extras`; `contents()`), and **is never taken by walking into
  it** (Roberto, October 2026): coming within reach offers it on the interact key ("Take Ring of
  Might and 1 More", `cue()`; `neared` / `left`, ahead of a companion's banter), and the key takes
  it all, once by key (`SaveData.stow()`), a notice an article sliding in down the left of the
  screen (`WorldHud.notice_item()`); opening the pause menu puts them all away, since what was
  taken is in the bag it opens on. **One may open a step for the Grimoire's spells as it is
  taken** (`Pickup.opens_step`, with or without anything to carry; the grant is named
  `find/<key>`, so once a find; §13a): `StepFind` by the dunes holds nothing and is read
  rather than taken ("Read the Torn Page", a placeholder name and place). Bands and finds
  and a quest done (`quest/<key>`) are the grants wired.
- **`TowerStation`** (`world/tower/tower_station.tscn`) is an `Area3D` reach box with a tinted
  plinth and a floating name; the world's tower door hides both.
- **Sight.** Relics fade in within the PlayerBody's `sight` (24 m) over an 8 m band, and out
  beyond it. Packs are never faded: they are seen from as far as anything is (Roberto, October
  2026), and the probe checks one is whole from 60 m off.
- **Bounds.** There are no walls anywhere, visible or not. The continent is ringed by the sea; the
  party can wade out and swim, and what stops them going far is shown, not blocked: out over the
  deep sea something vast circles closer and strikes (§15a).
- **Every body is a `Avatar`** (`characters/avatar.tscn`): the party's, a foe's, an NPC's.

Collision layers, named in `project.godot` and once in code, in `PhysicsLayers`
(`core/physics_layers.gd`), so no script spells a bit by hand: **1** World (the tower and its
floors), **2** Commander (the leader's body, the `PlayerBody`), **3** Roamers, **4** Followers,
**5** Barriers (solid to whoever walks and passed by the camera's arm: a tree's trunk, and the
invisible height kept over a hall's low near walls so nobody jumps out, which used to stop the
camera's arm short against nothing it could show),
**6** Ground (the terrain and the shore, §15a), **7** PartyHurt (the party's hurt boxes, which a
foe's `HitBox` asks for) and **8** FoeHurt (the hurt boxes the party's blows find; a `HitBox` asks
for areas on it and nothing walks into it). The leader masks World, Barriers and Ground; a follower
and a foe those and the party's bodies as well; station and relic areas watch the PlayerBody only.
`GroundRay` (`core/ground_ray.gd`) is the one ray cast to find the ground under a point by something
that has to stand on it without knowing what it is; with the battle gone only a probe asks it.

**Every physics query in the game goes through `SpaceQuery`** (`core/space_query.gd`): a ray
(`ray()`, `blocked()`), a point (`inside()`), a shape set down (`overlaps()`, `overlapped()`, and
`areas_under()` for a hit box) or swept (`sweep()`), each answering a typed result rather than a
Dictionary. It uses Godot 4.8's queries that write into a result kept for reuse
(`intersect_ray_into()` and its kin), and keeps one query and one result of each kind for the whole
game, so the rays cast every frame (the camera's arm, a follower's way ahead, a footfall's ground)
allocate nothing. That holds only because every query runs on the main thread and none inside
another: **a result is read at once and never kept**, since the next query writes over it (a helper
that needs an answer past another query copies out the number, as `Follower._floor_under()` does, a
point or `Vector3.INF`). The probes keep their own direct queries, as an independent check.

---

## 15a. The terrain — `world/terrain/`

The playable world is a **flat placeholder plane** (Roberto, November 2026: the Gaea mishmash
"lacks resolution, and lacks detail. We are better off without it"; "a rectangular plane of half
the size", with the biomes on it and "blocks as if everything was made from LEGO or Minecraft
building blocks for mountains and stuff"). It is 1 km wide and 2 km long, at height 0, with the
sea all round it. North (−Z) is the white **desert** with the Tower at the origin; south of it a
band of **canyon** carpeted with golden grass; south of that the green **hills** to the west, with
the **city** in their south-west corner, and the **forest** to the east. It replaced the Gaea
assembly of seven exports (4608 × 10240 m), whose sources, baker and layout are in the history.

**The layout is the source.** `world/layout.tres` (`WorldLayout`, `world/world_layout.gd`) holds
the plane's rectangle (`plane`, X −500 to 500, Z −400 to 1600), the sea's (`sea_level` −11 m,
`seabed` −32 m, `shore` 40 m from the rim to the waterline, `shelf` 120 m more to the seabed,
`margin` 200 m of sea mapped round it), the samples' spacing (`pixel_size` 2 m) and the biomes,
painted in order (`WorldBiome`, `world/world_biome.gd`: an `area`, the ground map's `region`,
`life`, `rock` and `damp` there, a `colour`, and how much a slow noise stirs the life and the
colour). **What grows where follows from region and life alone**, which the grass fields and
the scatter already read: the desert region 1 and no life (the Tower's blue grass grows from its
own mask); the canyon 0.5 with life 0.6 (golden grass, a few canyon pines); the hills 0.25 with
life 0.72 (green grass and no trees, the trees' regions ending at 0.12 eased over 0.15); the
forest 0 with life 0.66 stirred by 0.14 (green grass, and the four kinds of tree by their own
bands of life); the city 0.25 with no life (nothing grows on its floor). Mountains, mesas and
buildings are not terrain: they are blocks standing on the plane.

**The plain maker writes the maps.** `world/terrain/plain_maker.gd` (run with `--script`)
reads the layout and writes, under `world/terrain/maps/`: `height.exr` (0 on the plane; past
its rim the ground falls over the shore to the waterline and over the shelf to the seabed, as
far as the margin), `ground.png` (the biomes' controls; past the rim no life, damp toward the
water, and the region of the biome beside it, so the music does not change at the shore),
`colour.png` (the biomes' colours, sanded into the beach and darkened into the deep), `map.png`
(the pause map's sheet: that colour, the sea sunk toward a sea tint by its depth) and
`terrain.tscn` (the terrain placed at the canvas's middle, 701 × 1201 samples, with a marker
at the middle of every biome named for it). Then `bake_moon_shade.tscn` bakes the moon's
shade. `world/terrain/authoring/` keeps the README of the pipeline and `bake_trees.gd` (the
tree captures), behind a `.gdignore`; `desert.png` beside the maps is the desert texture the
ground's material falls back to. **Roberto's own terrain is a drop-in of the same files**.

**Height format.** `Terrain` reads absolute float EXR heights in metres; top is north (−Z),
right east (+X). Width and height need not match. A W × H image spans
(W − 1) × (H − 1) × `pixel_size` metres, centred on its node. The generated node is at
(0, 0, 600), giving bounds (−700, −600) through (700, 1800). `height_scale` and
`height_offset` support normalized exports too. Heights are imported uncompressed with
HDR-as-sRGB and mipmaps disabled; the renderer makes its own mip chain. Control maps are
lossless linear data without alpha-border correction; colours are sRGB with mipmaps.

**One surface, three readers.** Rendering uses CDLOD: a quadtree selects 32 × 32-cell patches
in a MultiMesh, and the vertex shader morphs each patch to its coarser neighbour's grid. Distant
patches still shade from heightmap normals. Physics uses tiled `HeightMapShape3D` collisions
on the Ground layer, distinct from built World obstacles. CPU readers use `height_at()`,
`ground_at()`, `slope_at()`, `extent()` and `TerrainSnapshot`; battle layout, props and sea
therefore agree with collision and rendering. `Terrain` is a `@tool`; editor cameras also drive
patch selection. Without a heightmap, standalone battles get a flat surface.

**The colour map supplies the ground's appearance.** `assets/shaders/ground.gdshader` samples
`Terrain.colour_map` directly, aligned to the heightmap. There are no procedural sand ripples,
soil, rock layers, grain or brush recolouring over the texture. `world/terrain/surface.tres`
uses the desert texture when no colour map is supplied. Lighting uses the heightmap normal,
ordinary roughness and moon shadows. Footprints deform the normal and darken the pressed
surface; wet prints and shoreline swash retain darkening, gloss, film and residue.
`colour_at()` bilinearly samples in linear light and returns sRGB; `dust_at()` converts that
colour back to linear for particles. Changing the texture invalidates its CPU cache.

**Controls describe behaviour, not albedo.** `ground.png` stores rock in red, dampness in green,
life in blue and region in alpha (desert 1, canyon 0.5, hills and city 0.25, forest 0).
`laid_at()` and `region_at()` serve gameplay and placement; `footing_at()` names the ground the
footfalls hear. The layout's biomes are what writes them now; a tool may still paint them.

**Grass.** `GrassField` keeps individual blades near the viewer and registers a persistent
terrain canopy with `Terrain.add_cover()`. The canopy (`assets/shaders/grass_canopy.gdshader`)
shares both near and horizon terrain patches, their heightmap sampling and CDLOD morphing
(`assets/shaders/terrain_relief.gdshaderinc`). It follows the same life, rock, damp, region and
sea exclusions as the blades, and the Tower field's growth mask. It has no distance cutoff:
its authored colours and broad wind movement remain visible across the region as finer blades
fade over it. Its 8–16 m near blend sits underneath detailed grass, so the old blade radius
no longer exposes bare ground. Draw quality changes nearby blade detail, not whether the
region has grass at all. Distances scale beyond the fixed close band, so Low cannot collapse
the middle ring into the close one. Terrain rebuilds reconnect registered canopies; field removal releases
the corresponding draws. Control painting updates both representations.

The masked Tower field preserves its blue grass. `Meadow` covers hills and forest (regions
−1 to 0.4); `DryGrass` uses golden tints and sparse rocky life patches (regions 0.3–0.8).
`GrassBend` still bends nearby blades under bodies. `Vegetation` places seeded seagrass on the
sea's shelf. Generic Flora/River/WaterBody support remains reusable; no river is placed here.

**Trees and rocks.** `DistantTrees` keeps the continent's tree representations resident over
one set of seeded transforms. Near meshes retain their actual foliage, wind and imported
screen-space LODs, grouped in 128 m chunks. Far trees use eight 256-pixel views captured from
those exact meshes, with colour, cut-out silhouette and object normals, grouped in 512 m
chunks. The shader blends neighbouring viewing angles and lights the normals in world space.
A broad 128–256 m handover replaces the old nearby crown/post stand-in; neither representation
waits for a cell to finish loading. Full-mesh chunks outside that band are culled before their
vertex work. `world/terrain/authoring/bake_trees.gd` regenerates the captures in `world/terrain/tree_lods/` after model or
tint changes. Each ScatterKind registers these materials in `distant_views`; a new tree
without captures keeps its actual mesh resident. Rendering every far tree as geometry was measured too costly on this map; the
captures preserve its distant shape without that cost.

`Scatter` streams nearby tree collision bodies and shadow proxies, plus rocks, with the same
placement as the resident representations. Shrubs, weeds, flowers, mushrooms, tufts, roots and
fallen wood were removed from the overworld and their unused scatter resources deleted. The
common asset pack remains available for reuse.

`ScatterPlacer` checks controls, slope, water and spacing deterministically. Forest pines,
cypresses, oaks and olives remain restricted to region ≤0.12 with a soft boundary; the hills
stay open. `canyon_pines.tres` keeps wide spacing and sparse life patches. The large world
reserves 262144 shader instance-uniform slots. `RockMaterial` paints boulders and disguised
enemies; the old placed Outcrops formations and their layouts remain removed.

**Sea and shores.** The existing `WaterBody` sea retains the reflected night sky, twin moons,
stars, wind chop and swell. `Terrain.distance_field()` derives its shore field from this map;
crests bend toward shore, slow and break in shallow water, and the shared swash clock joins
rollers, run-up and damp ground. Foam gathers from breakers, wash, contact and body ripples.
`Surf` follows the same contour for crashing waves, sounds, spray and pushes. The sea's shelf
and seabed come from the bake. `Overworld.waters()` returns only the sea; reusable WaterBody
and River implementations still support other scenes.

**Surface effects.** `SandMarks`, `GrassBend` and `WaterRipples` derive from `ScrollingField`:
compute textures follow the party in whole cells, receive CPU stamps and publish global shader
parameters. **A field never swaps the picture it shows** (the `[Effects]` branch, November
2026): the materials are handed one picture once, and every step copies it to a scratch and
works the step out from the scratch back into it. The two pictures a step passes between
used to be shown turn about, and **swapping the texture behind a global shader sampler has
every material that reads it made again**: for the grass, whose every tile reads `bend_map`,
that was 30 ms of a 34 ms frame on the PC, at every tier, with the graphics card idle
(`tests/look.sh bench`, timing the view with one node held still at a time, found it). With
it the same views take 3 to 7 ms. `GrassBend` also asks only the bodies standing in or
beside its square where their limbs are, once a frame: asking has a skeleton worked out
there and then. Sand marks keep humanoid footprints, mounted hoofprints, sliding grooves and wet
spots; puffs/grains take their tint from Gaea. Ripples read actual animated limbs, including
creature limbs, and raise rings and foam. Headless probes check gathered stamps; a windowed
renderer is required to inspect GPU field contents. Bodies wade, swim and dry through the
existing Walker/Avatar rules, with no invisible shoreline wall. `DeepSeaGuard` stages the
Leviathan fight over deep water, as before.

**Shadows and map.** `bake_moon_shade.tscn` reads the actual overworld ground, Tower and moon,
then writes the full terrain shadow field. `Terrain.moon_shade_area()` derives texel spacing
from the map extent and texture dimensions, including half-texel margins. The rectangular
pause sheet uses `world/terrain/maps/map.png`; `WorldMap` registers its bounds without stretching either
axis. The old procedural shadow map and generated geography are no longer loaded.

**Battle terrain.** `BattleSite` reads the live surface and waters. Encounter formation uses
its height, unevenness and slope queries; fights retain that relief rather than flattening it.
Terrain collision stays off the World layer so it does not count as an arena blocker. Props
remain authored markers stood on the actual map. Mountains, trees and routes can be replaced
with authored meshes without replacing these shared readers.

**Blocks and places** (`world/blocks/`, `world/places/`; the `[Effects]` branch, November 2026:
Roberto asked for mountains and buildings "as if everything was made from LEGO or Minecraft
building blocks"). A **`Block`** (`world/blocks/block.gd`, a `@tool` `StaticBody3D`) is a box
standing on its own foot: `size` in metres, its node the middle of its underside, and a
`ground` (stone, sand, grass or wood) that gives it its flat paint (`world/blocks/<ground>.tres`)
and the group the footfalls hear (`Block.heard()`: wood is heard as stone until the footfalls
know wood). It is solid on the World layer, so **a block is a floor, a wall and a ledge at
once**: a walker stands on it, kicks off it, runs along it and climbs onto it with nothing
more. A building is one block or a few, never a grid of small cubes (no seams to catch a foot,
few things to draw). **A place is a scene of blocks** in named groups, moved and resized in the
editor, standing under `Places` in `world/overworld.tscn`: `city.tscn` (45 blocks), `mesas.tscn`
(22: sandstone mesas walling the canyon's corridor, a step up beside each side), `hills.tscn`
(15: four terraces of grass, 2 m a tier, each with a ramp a horse takes) and `mountain.tscn`
(15: a stepped pyramid of five 8 m tiers, two 3.4 m ledges up each south face and a jump from
the upper one onto the tier). The blocks cast no shade into the moon's baked shade, only real
shadows near the eye. Every block, size and colour is a placeholder of mine for Roberto's
level layout.

**The city is a movement gym** in the hills' south-west corner (Roberto: "full of movement
possibilities", "a playground for movement, aerial combat and platforming"), 220 m a side
inside ramparts, the eighteen recruits standing in a ring round its plaza. **Each feature is
sized to what the walker reaches** (the table below), one that just fits beside one that just
does not:

| Group | What it holds | Sized to |
| --- | --- | --- |
| Plaza | A fountain and four plinths 2.9 m high | A jump and its mantle |
| Rooftops | Roofs of 3, 4.5 and 6 m, the gaps between them 4 m and 6 m (each 1.5 m up), 12 m and 24 m; a 9 m and a 12 m roof joined by a bridge; a ramp to the 6 m roofs | A running jump; the air jump; a dash-jump or the air jump and air dash; past everything on foot |
| Walls | Two blank walls 8 by 40 m, a beam over their ends; a shaft 2.5 m wide between two 6 m towers | The wall run (a skill); kicks from face to face and the air jump (by reckoning, not walked) |
| Ledges | A row of 1, 2, 2.9, 3.4, 4.6 and 5.2 m | A jump climbs 2.9 m and not 3.4 m, a double jump 4.6 m and not 5.2 m (the motion probe climbs them) |
| Bridge | Two 10 m towers 30 m apart joined by a span, a ramp up the first | A walk or a ride |
| Yard | Wooden hurdles of 1, 2, 2.6 and 4 m; a causeway 3 m high with a gap of 30 m, a ramp up to it | A mount's jump and double jump; only a mount's bursts cross the gap |
| Ramparts | Walls 4 m high round the city, a gate 24 m wide in the middle of each side | — |

**What the walker reaches**, measured in the motion probe's yard (November 2026), each leap from
the edge it leaves with every burst pressed at the top of the one before. The states' numbers
are placeholders of mine, so a change to one changes this table: measure again, and the
motion probe's ledge check (`_check_city_ledges()`) catches a change to the climb.

| | On foot | Mounted |
| --- | --- | --- |
| A jump held rises | 1.76 m | 2.73 m |
| With the air jump | 3.50 m | 5.42 m |
| A ledge climbed (its top 0.3 to 1.25 m over the feet) | 2.9 m from a jump, 4.6 m from a double jump | Never |
| A running jump carries | 4.7 m, at 6 m/s | 7.3 m, at 7.5 m/s |
| With the air jump | 8.1 m | 12.6 m |
| With the air jump and air dash | 20.1 m | 33.5 m |
| A dash-jump carries | 12.4 m | 26.8 m |
| With the air jump | 21.1 m | 46.4 m |
| With the air dash | 22.4 m | 43.2 m |
| A dash on the ground | 8.2 m | 26.4 m |
| A wall kick | 8 m/s up and away, about 1.4 m higher; each before landing ¾ of the last | Never |
| A wall run (a skill) | 9 m/s along a wall for 1 s, from 8 m/s | Never |

**Verification.** The `terrain` probe reads the maps as the plain maker writes them: the
layout's samples and canvas, the whole plane flat at 0, collision and the colour lookups
agreeing with the maps, every biome painted where its marker stands with its region and
life, the beach falling to the waterline grassless and damp and keeping the region of the
biome beside it on every side, and the maps ending in deep water; `landscape` exercises the playable
Tower, sea, reflected sky, shore field, shadows, map, grass and biome-specific tree coverage.
The `foliage` probe checks horizon cover, all tree models' reduced LOD meshes, eight-view captures, resident
representations, clutter removal and cover lifetime. `tests/look.sh foliage` captures approaches
and compares visible primitive counts with normal and nearly full mesh detail. The `world` and
`tower` probes exercise traversal and encounters on this same composition.
`tests/look.sh` captures the actual world at supplied coordinates; no preview scene is needed.

---

## 16. The tower — `world/tower/`

**The Tower is a building standing in the world, after Elden Ring's** (Roberto, October 2026):
walked into through any of its doorways, up by its staircases or its lift, and out again, **with
no scene ever changing**. `Tower` (`world/tower/tower.tscn`) is one of the world's `Actors`, set
down on the ground like any other prop; a new journey starts inside it, by its south door
(`Tower.arrival()`).

**The building** (`TowerBuilding`, `world/tower/tower_building.gd`) is a placeholder for Roberto's
own meshes, **generated in code** in white stone, CC0 by construction (no CC0 Greek kit was to be
found; `assets/models/buildings/SOURCE.md`). It is **round** (Roberto, October 2026: twice the
old width, each floor with twice the room and higher ceilings; then 10% wider again for a lift
the whole party rides): a wall `RADIUS` 22 m out,
`FLOORS` (11) storeys — the ground floor, which is floor 0, and Floors 1 to 10 over it — the
ground floor `GROUND_STOREY` (16 m) high and every other `STOREY` (12 m), and a roof deck behind a
parapet over the last. **The ground floor is Greek**: it stands on a stepped base all round (the
crepidoma, three steps, walked as one slope and sunk a metre into the sand so it never floats), a
ring of 24 fluted Doric columns on it (`_column_mesh()`, one MultiMesh) carries an architrave, a
frieze with its triglyphs and a cornice over a covered walk, and the wall has **four doorways**,
south, east, north and west (`door_angles()`). The floors above have windows. **Every floor has an
underside**: looking up shows the ceiling, never the floor above through it. Inside, **a flight
of stairs climbs along the wall from every floor to the next**, at 34°, the ground floor's
starting midway between the south and east doors, each next a landing on from where the last came
up, so the stairs wind round the whole tower (`stair_span()`, the angles a
flight runs between; `stair_point()`); the floor above is open over each flight, railed, and the
flight has a parapet on its open side. **A shaft** runs down the middle for the lift, **walled
in** from the ground floor to a small round house on the roof, with a doorway facing south on
every floor (`_lay_shaft()`; Roberto, October 2026: the open shaft let the camera's arm reach in
and out at every floor it passed). It builds itself as it enters the tree, in the editor too
(`@tool`): its stone as two meshes (the walls and the paving), the columns as one MultiMesh, the
kit's torches by its lamps and its banners in the hall (the only pieces of KayKit's dungeon kit
still used), warm lamps in every hall, and **one `StaticBody3D`** (`body`, "Stone", on the World
layer and in the group `stone`) holding a trimesh of everything solid and a cylinder for each
column, everything drawn hanging under it so hiding it hides the whole building. None of it is
saved into the scene. Its static numbers are the plan the
rest asks: `floor_height()`, `floor_at()`, `holds()` (inside the walls), `walkable()` (solid floor:
off the shaft, the flights and the holes over them, clear of Floor 1's partitions),
`room_spans()` and `room_of()`.

**The lift** (`TowerLift`, `world/tower/tower_lift.gd`) is an `AnimatableBody3D` riding the shaft,
as Elden Ring's lifts do: a round deck of the building's paving with a ring of light round it,
brightening while it moves, riding at `SPEED` (6 m/s, slow enough to talk on the way) and easing
over its last 3 m; **wide enough for the whole party** (`SHAFT_RADIUS` 5 m, the deck 4.7 m round;
Roberto, October 2026: the party rides with the leader rather than being stood round them after),
the tower grown to keep the floors' room. It stands at a floor (`stop`) until sent (`send()`), eases
in and out of every ride, and says when it has `arrived`. It moves on the physics step
(`sync_to_physics`), so whoever stands on it rides it, and it counts its own height, since such a
body reads back its old position until the step has moved it. **From its deck** interact opens the
`LiftPanel` (`interface/panels/lift.tscn`), one button a floor from the roof down, the one it stands
at barred; on another floor, **the lever beside the shaft's doorway** calls it there
(`Tower.send_lift()`). `TowerShaft` (`world/tower/tower_shaft.gd`, the Tower's `%Shaft`) hangs **a
gate** in every doorway, a bronze slab that slides up into the lintel: every gate shuts as the lift
sets off and the one where it stops opens, so a ride is walled in all the way and the camera's arm,
held by the shaft's wall, keeps still; and it stands the levers (placeholders, as the gates are).
**The party rides with the leader.** A floor picked from the deck holds the leader (`Hold.LIFT`)
while the party boards (`Overworld._on_floor_chosen()`): every follower on foot and every summoned
creature takes a seat on the deck (`TowerLift.seats()`, `SEAT_REACH` 2.6 m out, 2.4 m in from the
wall, spread over all of it but the side its doorway opens on; `FollowerGroup.board()`,
`Follower.take_seat()`) and walks there **in through the doorway**, leg by leg of the way the lift
gives it (`TowerLift.way_aboard()`: round the outside of the shaft in 50° steps, out in front of the
doorway, through it, to the seat; Roberto, October 2026: they walked into the shaft's wall and were
set aboard), and once all stand at their seats, or `BOARD_WAIT` (6 s) has passed and the rest are
set there, the lift sets off and the leader may walk its deck (`_board()`). A seated follower
lingers at its seat facing the middle, riding along; a beast keeps beside its keeper on the ground
under it, so it rides too. Where the lift stops, everyone it carried lets go and follows again
(`FollowerGroup.alight()`), and anyone left on another floor is stood with the leader. **Elevator
talk** (Roberto, October 2026, "just a funny concept"): riding, a member walked up to offers small
talk ("Make Small Talk with …") rather than a talk, and it opens the next of the placeholder lift
talks (`Overworld.LIFT_TALKS`, `dialogue/library/lift_*.tres`) with the floor the lift passes and
which way it rides shown over it (`Conversation.open()`'s `where`, the `%Ride` caption), the lift
riding on through it.

**Who stands where.** The ground floor holds the three stations (below). **Floor 1 is the keepers'
and nobody else's** (Roberto, October 2026): the arc of it the stairs leave free is parted into
three rooms (`room_spans()`, walls out to the tower's wall and a front with a doorway), one each for
**the Smith**, **the Merchant** and **the Healer** — placeholder `Npc`s (their sheets in
`characters/npcs/`) under `%Keepers`, adopted by the world's `NpcHost` (§15) — the Healer's with **a
mirror** in it, a placeholder for changing how the Dreamer looks: a `TowerStation` of kind `MIRROR`
that only says "Nothing happens." The Healer makes a hurt Character's Life whole (a placeholder
service: scars, which the Healer took away, went in November 2026), the Smith raises a ring's tier
and the Merchant sells the Life potion and the Tonic of Rebirth (the grenade left its stock with
the fight of turns, when it and the potions of Power and Essence went); every price and stock is
a placeholder. They were to join through quests (roadmap §2); quests exist now (§15), and the
keepers still simply stand there. **Every floor is open in this phase**: raising the tower (`TowerPanel`) still counts its
level and lists the floors it opens (`TowerFloor`, `world/tower/library/`), but no floor is barred
by it yet.

**Residents.** Everyone on the roster who is not marching stands about the tower as a `Resident`
(`settle_folk()`: as the Tower is set up, whenever the party is changed at the Muster, and after a
rest), **in circles on different floors** (Roberto, October 2026; the circles are placeholders, two
of a race together and the rest in small companies). **The roster holds only those the journey has
met** (Roberto, November 2026): a journey begins with three, and the other eighteen stand out in the
world as `Npc` recruits until they are talked to (§15), so the tower fills as they are met; someone
sent on to it from a talk takes their post the next time the residents are seated, not at once. A
circle is a `TowerGathering` (`world/tower/tower_gathering.gd`), a marker under the Tower's
`%Gatherings` naming its members by id; its floor is read off its height, so moving a circle is
dragging its marker in the editor. Each member stands on the free post nearest it — a 2 m grid of
solid floor clear of that floor's stations and keepers (`_posts()`) — turned toward it, seeded from
the roster's size so the tower stands the same way on a reload; anyone in no circle waits on the
ground floor. Today: the Humans (Floor 2), two pairs across the hall from each other (Floor 3), a
council of three (Floor 4), three circles higher up (Floors 5, 6 and 8), and Lunarica alone on the
roof; no circle stands on Floor 1. A seed decides whether each **stays** or **walks about** near its
post (`ROAM_ODDS` 0.4), never off solid floor of its own storey (the `fits` callable it is handed).
Residents are `Avatar`s tinted by the attribute they lead with (`Character.tint()`). Each has a 2 m
`Near` sphere; walking into it offers "Talk to *name*". Interact freezes the PlayerBody, holds the
resident facing them, and opens the `Conversation` with the leader and that Character's `talk()`
(§17a); closing it lets both go.

**Indoors.** The world knows the party is inside while the leader stands within the walls
(`Tower.holds()`), checked every physics step. Crossing the threshold either way
(`Overworld._cross_threshold()`) re-forms the party in place — **nobody riding indoors**, the
spectral mounts dismissed, and everything else the party's skills and their own bring (shapes,
beasts, creatures) with them in and out alike — plays the Tower's music and bed indoors and the
region's outside, names the place "The Tower" in a save (`place()`) and **autosaves**, as crossing
into another area does. The party rides the lift with the leader (above).

**Spectral travel mounts.** `PartyRiding` (`world/party_riding.gd`) owns one state and transition
clock for the actual party: afoot, mounting, mounted, dismounting. H or Sony Square summons a
translucent, softly emissive horse for every member, whatever mount a skill or their own would
bring; the same input dismisses them. `Avatar.board()` / `alight()` reuse the existing seated entry
and exit clips and saddle positioning, timed to 1.5 s up and 1.25 s down. Horses fade in during
entry and out during exit, then are freed. No physical stable or hitched mounts remain.

`Walker.travel_mode` keeps the mount a skill or a Character's own would bring off them in the
overworld. Travel horses give every member a 2.25× gait multiplier, with normal
running, terrain and water modifiers applied afterward. Mounted formation spacing grows by
half; indoor follower targets search toward and past the leader to stay out of walls. The
existing horse steering, jump, reins, hoofprints and swimming stay intact. The
feature key F retains shape changing; Square is reserved for travel mounts in the overworld
and keeps its existing menu uses when a menu holds the player.

Transitions hold the leader with `PlayerBody.Hold.MOUNT` and pause followers; completing one
releases only that hold. Repeated/held input cannot overlap transitions, and menus, sliding,
swimming and airborne states reject new summons. Entering the Tower's base radius automatically
dismisses the whole party; summons are blocked until everyone is clear. Leaving again stays on foot
until the player summons. `SaveData.world_riding` preserves the choice in new saves, defaults false
in older ones and restores only outside the base. Re-forming the party or changing its membership
synchronises the same choice (`PartyRiding.sync()`). The `riding` probe checks the actual H/Square
events, animation clips, fades, holds, speed, movement, hoofprints, save compatibility and Tower
restriction; `tests/look.sh riding` captures the transitions.

**One writer of the prompt.** The Tower says what interact would do where the leader stands
(`cue()`: a station, "Ride the Lift", "Call the Lift", or a resident's talk) and does it
(`interact()`), asking the world through signals for whatever needs a panel or a talk
(`station_used`, `lift_wanted`, `talk_asked`, `lift_arrived`). The world shows the one prompt
(`Overworld._show_prompt()`), in the order its interact does things: a relic, the Tower, an NPC
(`NpcHost.cue()`), a companion's banter — so nothing that offers one clears another's.

| Station | Opens | Does |
| --- | --- | --- |
| **Muster** | `PartyPanel` | Who marches: the Dreamer, locked in, and two more of those met |
| **Forge** | `TowerPanel` | Spend Sora to raise the tower; lists the floors it has opened |
| **Berth** | `RestPanel` | Rest at the Tower, a site as any other (§15): everyone's Life whole and every band beaten back but the bosses (`SaveData.rest_at()`); saves by itself; the Grimoire and the tree of skills opened from it, as at every site |
| **Lectern** | — | Opens the Grimoire by itself (Roberto, November 2026: spells are written in the Tower, not anywhere); a placeholder spot at the ground floor's fourth corner |
| **Mirror** (Floor 1) | — | Says "Nothing happens.": a placeholder for the Dreamer's look |

A party is three (`SaveData.PARTY_SIZE`). There is no Save button at the Berth: saving lives on the
System page.

**There are no days and no omens** (taken out October 2026): resting mends and
brings the bands back (`SaveData.rest_at()`), and a companion is met out in the world and joins after a talk (§15).

---

## 17. Interface — `interface/`

| Piece | Where | Shows |
| --- | --- | --- |
| `WorldHud` | World, Tower | What cannot wait for the pause overlay (the world's HUD, below) |
| `PauseMenu` | Everywhere | The overlay over the running world, and its seven pages |
| `PanelLayout` | Every screen of panels | The three panes, laid to `Layout` |
| `PageFrame` | Tower, world | The frame every panel of the Tower stands in |
| `PartyPanel`, `TowerPanel`, `RestPanel` | Tower | The three stations' pages (§16) |
| `LiftPanel` | Tower | The floors the lift can be sent to (§16) |
| `RecruitPanel` | World | Whose place someone just met takes |
| `ServicePanel` | World, Tower | What a keeper does after the talk |
| `NewGamePanel` | Title | The questions that make a Dreamer |
| `SaveBrowser` | Title, System | The journeys and their saves |
| `SettingsWindow` | Title only | The settings pages for a game that has not begun |
| `Conversation` | World, Tower | The Hades-style dialogue (§17a) |
| `WorldMap` | Map page (`interface/world/map.gd`) | The aerial sheet with marks and pins |
| `SkillChart` | Skills page | The tree of skills, drawn |
| `TabStrip` | System, the settings window | A row of tabs over a stack of pages |

The battle's interface (its HUD, the command screen, the turn order, the cards, the plates, the aim)
and the result screen were deleted with the fight of turns in November 2026; the local branch
`turn-based` keeps them.

**Three panels, one plan** (`Layout`, `interface/layout.gd`; `PanelLayout`,
`interface/widgets/panel_layout.gd/.tscn`; Roberto, November 2026: interfaces in three panels, a
left one, a centre one and a right one; the centre and the right may stand as one wider panel, and
the centre may be left out so that the world, and the leader in it, shows between the other two).
The left panel and the right one have their widths and never change; the centre takes what lies
between them. Every panel stands the same margin in from the screen's edges and ends the same way
above its foot, where the keys are named over the world, in the outlined words that stand on it.
**`PanelLayout` draws the panes and nothing else** (each the skin's `Pane`): what stands on them is
the screen's own, laid to the same plan by `Layout.fit()`, so a pane and its contents never disagree
about where they are. The plan is these numbers, in pixels of the 1920 by 1080 design:

| `Layout` | Value | What it is |
| --- | --- | --- |
| `MARGIN` | 48 | From the screen's edges to every panel |
| `GAP` | 16 | Between two panels |
| `SIDE_WIDE` | 640 | The left panel |
| `RIGHT_WIDE` | 592 | The right panel; the centre is what is left between the two |
| `FOOT` | 104 | Kept under the panels, where the keys are named |
| `INSET` | 48 | A page's name and its column, in from the left panel's edges |
| `COLUMN_TOP`, `COLUMN_FOOT` | 112, 24 | The left column: under the page's name, over the end |
| `PANE_INSET` | 32 by 28 | What stands on any other panel, in from its edges |
| `KEYS_HIGH`, `KEYS_FOOT` | 32, 56 | The row of keys (`Layout.fit_keys()`) and the room under it |

A screen names the view it stands on, and a page of the pause menu the parts it lays on each panel
(`MenuTab.left_part`, `centre_part`, `right_part`, `wide_part`, which `MenuTab.lay_out()` fits once,
as the menu gathers its pages):

| `PanelLayout.View` | Panes shown | Who stands on it |
| --- | --- | --- |
| `NONE` | none | The Map: its sheet fills the screen, its keys on a pane of its own |
| `LEFT` | left | The overlay's list; Party and New Game, beside the profile's own pane |
| `SIDES` | left and right | Journal; Skills, the tree between them |
| `THREE` | left, centre, right | Inventory, Grimoire |
| `WIDE` | left and one wide | System; every `PageFrame`; the title's Load Game |

**A panel a page can do without is turned on one key.** A page whose centre may be left out
(`MenuTab.centre_optional`: the Inventory's item) is shown on `SIDES` while it is, the leader seen
between its sides; one whose right panel may be (`MenuTab.right_optional`: the Skills page's list)
is shown on `LEFT`. The pause menu answers the menu-view key (`feature`: F, Square) only on a page
that has such a panel, so Party keeps the key for its deck and the Map for its marker mode; it tells
the page (`leave_centre_out()`, `leave_right_out()`) and names the key anew along the foot ("hides
the centre", "shows the list"). What is left out is the menu's to remember, not the page's and not
the save's: the centre starts in and the list starts out, and both hold until the game is closed. A
page with something drawn on no panel (the tree of skills, between the panels) asks for the world to
be veiled under it (`MenuTab.veiled`, the menu's `%Veil`). The menus probe checks every page's panes
and contents against the plan.

### The interface's look — `interface/skin_maker.gd`, `interface/palette.gd`, `interface/widgets/`

**Sky and sand** (Roberto, October 2026, after his brief on Deadlock's visual authorship and the
class cards in `documents/references/`): every surface is the sky or the sand, as the game's name
draws its own title — a black band over a white one, split at a straight horizon, with the twin
moons in the sky. Containers are the sky (`Palette.SKY`, `NIGHT` for a plate resting on it); **the
one thing in focus turns over onto the sand** (`SAND`, in ink); text is moonlight on the sky and ink
on the sand; and **the frame carries no colour of its own**, so the colours the data authors (the
attributes, the Principia, the races) are the only colour a player reads, shown as a dot or a badge
beside a word rather than in its ink, so they read on either ground. **Life is red and Energy
green** (`LIFE`: every bar of Life in the game, the party's, a foe's and a boss's; `ENERGY`: the
leader's charges). The rule is Roberto's of October 2026, that a pool wears the colour of the
attribute that feeds it; of the four pools there were, Power's, Essence's and Guard's colours went
with them in November 2026, Energy taking Guard's green. **No colour marks a side.** Red is also
harm and danger (`NIGHTMARE`: on the Controls page, a key two actions would both answer in one
place), gold is the Sora's (`SORA`: its coin, the stroke under a figure of Sora, a key being
listened for), the Tower's blue (`TOWER`) is the Tower's (its star on the map), a pale blue the
player's own pins (`BEACON`, a placeholder) and a yellow a caution that is no fault (`CAUTION`: a
key two actions share without ever meeting). **Surfaces are flat colours** (Roberto, October 2026:
gradients are uglier, and cut corners were weird), **and since November 2026 no gradient is left
anywhere**: the two laid down the pause menu's sides, the Map's two and the two shades in the HUD's
corners went (he found the corners' gradients weird, and the menu's left one did not even cover the
Inventory's pockets). Every screen stands on flat panes instead (the three panels, above), every
mark over the world carries its own contrast (the world's HUD, below), and the menus probe refuses a
gradient, or a rectangle that paints a colour of its own, in any scene of the interface. **Anything
holding text or a picture is a square plate** (cards, plates, rows, portraits, every window and
whole page), since a slant clips it, and **so is every button that does something** (Roberto,
October 2026); **what chooses a page is slanted forward** (`SLANT`, `_slanted()`) — the tabs along a
page's head and the choice in focus on the pause overlay — and so are single lines of words: the
tags under a name. Pills stay round for keys; a disc is a badge (the Sora's coin). Type is three
voices (§4, Fonts) on five sizes: 48 for a screen's one word, 32 and 24 for names and numbers, 20 to
read, 16 to label; and a Character's name on their profile in a face of its own (`Signature`, Uncial
Antiqua, a placeholder for Roberto's lettering).

**Every look is made in one place.** `SkinMaker` builds two themes from `Palette` and the fonts:
`skin.tres`, the sky, which is the project's theme (`gui/theme/custom`) and dresses every control,
and `sand.tres`, the same controls on sand. A part of the interface goes over onto the sand by
wearing that theme on its own node (`Widgets.set_sand()`), and everything inside it follows: a flip
card's back, the roster portrait whose sheet is shown, a row of the Inventory or of the saves while
it holds the focus (`Widgets.sand_on_focus()`), the title's menu, which stands on the sand itself. A
screen picks a look by its **type variation** — the words (`Display`, `Heading`, `Name`, `Strong`,
`Tag`, `Tagline`, `Numeral`, `Count`, `Figure`, `Tally`, `Caption`, `Kicker`, `Flavour`, `Cognomen`,
`Speech`, `Detail`, `Note`, `KeyCap`, `TabOn`/`TabOff`), the words over the world, outlined and with
no band (`Banner`, `WorldLine`, `WorldNote`, `WorldNumeral`, `WorldCount`, `WorldTally`,
`WorldKicker`), the surfaces (`Sheet`, `Pane`, `Plate`, `Frame`, `Bust`, `Veil`, `Dim`, and none for
`Clear`), the buttons (`Command`, `Choice`, `ChoiceCentred`, `PocketOn`/`PocketOff`, `Cell`, `Row`,
`Portrait`, `Picked`/`PortraitPicked`, `SlotEmpty`/`SlotWorn`/`SlotChosen`, `Warned`, `Shared`, `Listening`,
`Bare`, `Aside`, `SwitchLit`) and the rich text (`RichDetail`, `CardText`) — and **never overrides a
colour, a font, a size or a style box**; what a script may still set is what is data (a Principium's
colour on a spell's band, an attribute's dot on a button) and the title lettering, which is sized to
the window. The maker is run by hand
(`Godot --headless --path . --script res://interface/skin_maker.gd`) after a change to it or to
`Palette`; the coloured pictures it needs (the slider's grabber, the toggles) it writes as SVG under
`interface/marks/` beside the white shapes (the disc, the chevron, the map's marker ring), and when
it draws one anew it saves nothing and asks for an import first (a headless run cannot save a
texture it made itself, and an embedded one errors on load).

**What November 2026 added to the skin**, each for something that now stands straight on the world
or on a pane over it. `WorldCount` and `WorldTally` are the Sora's figure and what it just gained or
lost, outlined, which `SoraCounter.over_world` picks in place of `Count` and `Tally`; the outline of
every World style is darker (`WORLD_OUTLINE` 0.9). `Dim` is the flat dimming a talk lays over the
world (`DIM_ALPHA` 0.35 of the ink), where a rectangle of a colour of its own stood. `Pane` is
denser (`PANE_ALPHA` 0.9, from 0.82), since the panels are all that stands between the words and a
white desert. And among what the interface draws itself (`SkinMaker._drawings()`, where a mark reads
its inks, never from a constant of its own):

| Drawn by | Inks | What they are |
| --- | --- | --- |
| `LifeBar` | `well`, `fill`, `lost` | The well; `Palette.LIFE`; `Palette.GLARE`, what a blow took |
| `ChargeBar` | `well`, `fill`, `rising` | The well; `Palette.ENERGY`; 45% of it, refilling |
| `SpellBar` | `well`, `cover`, `figure` | A slot's well; a resting spell's cover; its seconds |
| `Face` | `well`, `unmet_well`, `unmet` | Its dark plate; a paler one and a black shape, not met |
| `SkillChart` | `faint`, `line`, `open`, `held` | 12, 30, 75 and 100% of the text's ink |

**The drawn layer** (the `[Visual]` pass, October 2026: Roberto found sky and sand clean but
"too simple", a design system rather than an authored game, and asked for Deadlock's graphic
confidence, Elden Ring's mythic weight and Clair Obscur's artistry without copying any of them
or covering the interface in ornament). Sky and sand stay underneath, unchanged; over them the
interface now draws, in line and flat tone only, **with the things the world already has: the
twin crescent moons, the horizon, the Tower's axis, the four-pointed star**. Seven parts, all
reusable, none of them a picture anyone painted:

- **The night's chart** (`SkyChart`, `interface/widgets/sky_chart.gd`) is what the black is drawn
  on, so a large dark surface is never empty: the twin moons as the sky shows them (the same two
  crescents, lit limbs facing, as `night_sky.gdshader` draws), large enough for a figure to stand
  between; **one plain circle round them**, through all four of their tips, broken at its top and at
  its foot with a small ring standing in each break, where the meridian crosses (`BREAK`,
  `RING_ROUND`; its scale of ticks and its turning went in October 2026, reading as a compass's, and
  the breaks went with them until Roberto asked for those back; a chart a page's corner crops draws
  the circle whole, `breaks` off, since its one ring in sight would stand alone at the page's edge:
  none does today, the System page's corner chart having gone with the three panels); the meridian
  through its middle; and **one constellation, which belongs to whoever the chart is shown for**
  (`show_sign()`): five to eight stars cast from a key (`Character.sign_key()`: their `id`, the
  Dreamer's too whatever the player names them, so **the Dreamer has one constellation** and the
  title, the new-game page and the Party page all show it; Roberto, October 2026, after signs cast
  from the name read as one another flipped), the same every time and the same shape on every chart
  of one size and field, joined star to star by lines that draw themselves in half a second whenever
  the sign changes. **The first star is its bearer's own, in their colour**
  (`Character.star_tint()`: their race's, `Race.tint`, with a quarter of the tint of the attribute
  they lead with (`Character.leading()`: the highest of their starting four, which nothing bought on
  the tree changes); the Dreamer's is white and shines (`Race.shines`), drawn with two hairline rays
  that open out of it as the sign begins to draw). **The Dreamer's sign leads from the left**
  (`Character.sign_leads_left()`, `show_sign()`'s `lead_left`; Roberto, October 2026: on the title
  the right is the moons' side and busy enough, and the Party page shows the same sign): a sign
  asked for so whose first star would stand right of the chart's middle is cast again in the mirror
  of the field and of what covers it and turned back (`_cast()`, `_strung()`), so that it is its own
  mirror image and still no star of it lands behind the figure. **Every star stands where it is
  seen**: inside the circle and clear of its line (`STAR_CLEAR`), apart from the others
  (`STAR_APART`), within the sky the page leaves open (`sign_field`) and out from behind what stands
  in front of the chart (`sign_cover`). On the Party page that is the sky over the figure's
  shoulders, either side of its head, so the sign crowns whoever is shown, its one line passing
  behind the head — the only sky every lingering pose leaves open (a strip beside the figure does
  not hold: the poses reach from 60 to 304 px left of the chart's middle; `tests/look.sh menus` with
  `SHOT_LIST=stars` prints the map of it and counts any star a model hides, and both are to be set
  again from it when the models or their poses change). **A sign stands evenly about whoever it
  crowns**: once cast it is widened (`_balance()`), the stars on its short side moving out together
  until it reaches as far to that side of the chart's middle as to the other, or as far as the
  circle and the field let them; its bearer's star, always at one end, stays where it fell unless
  its own side is the short one. `sign_extent()` is the room a sign takes as drawn (its stars at
  their sizes, the rays of one that shines), for a page that sets one by eye. **The constellations
  are placeholders** (a hash decides them) for Roberto to draw. It is one drawing for the whole
  game; a page gives it only where its middle stands and how far its circle runs (`orbit_round`; the
  moons take their size from the circle, `moon_round()`, so the constellations, cast in the circle's
  measure, keep their shapes when the moons' proportions change), and where words stand in its
  middle (the pause overlay's list) shows the circle alone. Its inks are the theme's
  (`SkyChart.line`, `faint`, `star`: moonlight at 16, 6 and 50 per cent), which keeps it under what
  is read.
- **The hairline** (`Hairline`, `interface/widgets/hairline.gd`) is the open frame: a rule with
  marked ends that stands where a box would (a four-pointed star where it sets out, a tick where it
  stops, a ring where something joins it, nothing where it runs off an edge). It draws itself from
  its start (`draw_in()`), and can carry a larger star that rides to wherever the focus is
  (`ride_to()`), which is how a list's cursor travels instead of jumping: the spine beside the pause
  overlay's list and beside the Party roster. **Over the world itself** (`over_world`: the world
  prompt's line, the notices' rule, the news, the lift's caption) it is white where what lies behind
  it is dark and black where it is light, never grey and with no shadow (`world_ink.gdshader`, the
  theme's `Hairline.on_dark` and `on_light`). **A section's heading is a `SectionHead`**
  (`interface/widgets/section_head.gd`): its name with a hairline running on from it, and room of
  its own round it that the theme sets once for every page (`SectionHead`: 8 px under its name and
  24 over it, so a section reads as begun and not as one more line of the one before; one that opens
  its column, `SectionHeadFirst`, takes none over it). A scene places one and names it (`title`); a
  page that builds its own asks for `SectionHead.of()`. **A page stands on one**: the Party
  profile's horizon, which the Character's name and cognomen rest on, the model stands across and
  the tags sit under, as the title's lettering is split at its set's horizon. **A rule is exactly as
  wide as what stands under it** (Roberto, October 2026): a docked page says how wide its column is
  (`MenuTab.column_wide()`), and a whole page's rule and a Tower panel's are as wide as the left
  panel's column (`Layout.SIDE_WIDE` less `Layout.INSET` either side, 544 px).
- **The slab** (`SkinMaker._slab()`): whatever is turned over as the one thing in focus stands a
  little off its ground on a hard copy of itself, 6 px down and to the right in one flat colour
  (`StyleBoxFlat`'s shadow at size 1, which follows a slant) — every focus plate, the pause
  overlay's choice, and a portrait cell or a list row once it is on the sand. Depth with no
  gradient and no glow. **The model has one too**: a flat copy of its own shape behind it
  (`interface/silhouette.gdshader` over the bust's own picture, `DialogueBust.picture()`).
- **The twin moons as the mark of the one thing chosen** (`interface/marks/moons.svg`, drawn by the
  maker from the sky's own proportions): the cursor inside the pause overlay's choice, where a plain
  disc stood when the sky had one moon; and **the two glowing while the game loads** (`TwinMoons`,
  `interface/widgets/twin_moons.gd`, its ink the theme's `TwinMoons.fill`, on the scene manager's
  shade; it stood either side of whoever acted in a fight's turn order until that fight was
  deleted). Every crescent the interface draws is one routine (`Widgets.crescent_points()`), the sky
  shader's: a disc less a smaller one (`Widgets.MOON_HOLLOW` of its radius) set `Widgets.MOON_BITE`
  of a radius away from its twin, so the horns reach further round than half the disc, as a C's do
  (`Widgets.crescent_tip()` says where they end, and every measure of a crescent comes from it: the
  chart's circle, the room `TwinMoons` leaves, the cursor's mark). **A moon is its crescent and
  nothing else** (Roberto, October 2026: no dark part of a disc behind it, and thinner than the
  first ones; the moons are the story's Gods, and a crescent with stars between its horns is not a
  thing this world's sky could hold).
- **A soft light behind words that stand on the world itself** (`WordGlow`,
  `interface/widgets/word_glow.gd` with `word_glow.gdshader`, `WordGlow.behind()` a button; its
  ink the theme's `WordGlow.glow`): the title's choices, ink on sand that the dunes' shade runs
  across (Roberto, October 2026: words alone on the sand were not marked out enough; a glow or
  a blurred shadow). It is **a haze and not a shape**: a line of light lying along the words,
  strongest on the line and falling away as a bell does, three times as slowly past the ends
  of the words as over and under them, so it trails off level as the dunes behind it run, has
  no edge, and the shade simply thins toward the words. No box, no band, and nothing while the
  button is in focus, which stands on its plate; it is drawn a layer under every button, since
  it reaches past its own row. The light is the ground's own at its brightest (`Kit.light`: on
  the sand `Palette.GLARE`, the white the title's set shows, since the interface's own sand is
  greyer and would stain it; on the sky its dark). Two tries came before it: the words' own
  outline grown outward and fading, which he found too sharp and too little a part of the
  background ("more blurry and more aligned to the background"), and a soft shadow under the
  words, which muddied the letters.
- **Type that does more**: `Numeral` (the slab's figures at 72, for a page's one large number: a
  Character's level, what the next node of the tree costs), `Count` (figures at 32) and `Kicker`
  (the slab in capitals, letterspaced 3, in the second ink: the small word that names what stands
  beside or under it). A Character's facts are set as figures rather than a paragraph: **every
  attribute stands over what it feeds, the two joined by a stroke of the attribute's colour**, so
  the page shows the rule (Strength over Life, Dexterity over the charges of Energy, Intellect over
  how much sooner a spell comes back and Psyche over how much more it does:
  `CharacterProfile.FEEDS`) instead of stating it. `FitLine` (`interface/widgets/fit_line.gd`) sets
  a line of words to a width, at whatever size between its two makes it so wide; given the most room
  instead, as large as fits (a Character's name on their profile, an item's name on the Inventory's
  horizon, a journey's Dreamer in the save browser), standing on its foot where a line runs under
  it. **A fact is a figure under a small word** (`Widgets.figure_column()`, with a stroke of a
  colour that means something under the figure): the Inventory's tier, count and worth, the
  Journal's standing, a Tower panel's facts (`PageFrame.set_facts()`).
- **Motion that draws** (`Widgets.arrive()`, `Hairline.draw_in()`, `SkyChart.show_sign()`): a page
  comes in in the order it is read, its rows fading in 30 ms apart, its lines drawing themselves,
  the horizon last, and **each star of a constellation turning in as its line reaches it** (it grows
  out of its place while it spins down to how it stands, `SPIN` over `SPIN_TIME`, fast at first;
  Roberto, October 2026: a little rotating animation on each star before it takes its regular
  orientation; a first star that came by itself, the title's, is not turned in, and `settled()` says
  when all stand); nothing waits on it (every part takes the keys from the first frame) and nothing
  loops. **Reduce motion**, on the Accessibility page (`Settings.reduce_motion`, which sets
  `Widgets.still`), brings everything in at once; the menus probe checks it.

What this pass deliberately left out, each for a stated reason: gradient-filled surfaces and cut
corners (Roberto refused both in-engine on 2 October; the gradients still laid behind the menus and
the HUD went in November 2026, above); corner brackets, tick rulers round everything and rotated
squares (the stock shapes of science-fiction and fantasy interfaces); gold; glows (Roberto has since
asked for two, and those stand: the moons' while the game loads and the light behind the title's
choices); texture laid over surfaces; an invented script (it would decide something about the world,
which is his). The colour rule is unchanged: the frame carries none, and the only colour this layer
adds is a Character's own on the first star of their constellation.

**The shared parts** (`interface/widgets/`): `LifeBar` is a bar of Life and `ChargeBar` a pool of
charges, each on a well of its own (the world's HUD, below); `Face` is a Character's face, drawn
from their model (below); `Badge` is a disc in a colour with a letter, or the thing's own picture
once one is drawn (the Sora's coin); `PromptButton` draws its key on a pill before its words;
`Glossary` holds the keywords a card can name (Life, Energy and the four attributes, placeholder
texts) and `RulesText` writes what a thing gives the way a card writes it, so the Party page, the
tree of skills and the new-game page never say one thing in two ways. **Every key names itself**
(October 2026): a `KeyCap` (`interface/widgets/key_cap.gd`) is a pill that names what presses an
action on the device in hand — one action on a keyboard, another on a controller, or words for what
is no action (the scroll wheel) — and names it again by itself the moment the other device is picked
up, hiding when it has nothing to name; a `PromptButton` given its action (`name_key()`) does the
same. No screen wires itself to `Settings.device_changed` to rename its keys any more (nine did, and
two that did not — the pause overlay's foot and the Party sheet's hint — kept the old device's
keys); only words that change with the device (the System page's tab hint) still listen. The menus
probe walks the whole tree after a device change for any key left stale. `Widgets` holds the helpers
every screen uses: `text_in()`, `action_cap()` (a KeyCap), `prompt_row()` (keys by action and what
they do: a page's hints, and with `over_world` the keys named along the foot of a screen of panels,
in the outlined words), `keyword_code()` (a keyword as BBCode: bold behind a dot, used by
`Glossary.marked()`), `dot_icon()`, `item_picture()`, `figure_column()`, `greyscale()` and
`set_sand()`, `sand_on_focus()` (a button whose words are its children turns over with its focus). A
Button sizes itself by its own text and never asks a script, so `PromptButton` sets its own
`custom_minimum_size` from what it holds.

**The world's HUD** (`WorldHud`, `interface/world/hud.gd/.tscn`; the area it stands in fills it,
`ExplorationArea._muster()`) carries only what cannot wait for the pause overlay:

| Part | Where | Shows | Up while |
| --- | --- | --- | --- |
| `PartyRow`, one each | Top left, leader first | Face, name, Life; the leader's Energy | Needed |
| `SpellBar` | Bottom left | The leader's four spells and their cooldowns | Needed |
| `SoraCounter` | Bottom right | The Sora carried, and what it just gained or lost | Needed |
| `FoeBars` | Over each foe's head | Its Life; a moment's damage as one number | While it fights |
| `BossBar` | Foot of the screen's middle | A boss band's Life, its name over it | While it hunts |
| The prompt | — | The interact key on its pill, and what it does | While offered |
| The news | Across the top | A passing line (a `Headline`) | 2.5 s |
| The notices | Bottom left, over the spells | What was just taken, an article a line | 3 s each |
| `LockMark` | On the target | What the leader is locked on | While locked |

**The party stands down the top left, the leader first** (Roberto, November 2026; he tried the
leader's vitals beside their body, after Deadlock, and found it ugly): a `PartyRow` each
(`interface/world/party_row.gd`): their face (`Face`), their name and a bar of Life (`LifeBar`);
**the leader's row is larger and carries their Energy under the bar, as a bar cut into its charges**
(`ChargeBar`, `interface/widgets/charge_bar.gd`; Roberto, November 2026: "bar charges that,
together, should have the same width as the Life bar"). Energy is the player's word for the walker's
`Stamina`; the bar is as wide as it is made and never asks for more, so however many charges there
are they share the Life bar's width, the first beginning at its left edge and the last ending at its
right, a whole charge filled and the one refilling filling in a fainter tone. **Of a companion only
their Life is shown, and who they are.** **A bar of Life shows what a blow took in white**
(`LifeBar`, `interface/widgets/life_bar.gd`; Roberto, November 2026): between the well and the red
of what is left, what the last blows took stands in white, holds a moment (`HOLD` 0.5 s) and runs
down to the red (`DRAIN`, half the bar a second); Life given back fills at once, and the first
showing has nothing in white (`show_life()`). The party's rows, a foe's bar and a boss's are all
this one bar.

**The four spells the leader has ready stand at the bottom left** (`SpellBar`,
`interface/world/spell_bar.gd`, after Deadlock's abilities; `WorldHud.watch_spells()`; Roberto,
November 2026, who moved them there from the foot of the screen's middle, where a boss's bar
stands): a slot each, laid out as the D-pad that casts them, Up over Left and Right over Down. A
slot shows its spell's picture, drawn from the spell's own effects as the leader would cast it now
(`SpellStudio`, asked again twice a second, so a ring put on changes it); while its cooldown runs
the picture is faint, the part still to wait is covered from the top and the seconds left stand on
it; an empty slot is its well alone. **The Sora
the party carries stands at the bottom right, after Elden Ring's runes** (`SoraCounter`,
`interface/widgets/sora_counter.gd`): it reads the purse every frame, and when it changes shows what
was gained or spent over the figure ("+28", "-12"), holds it a moment and runs it down while the
figure runs to what the party has, so a foe's bounty needs no other word. The pause overlay shows
the same counter at the same place; on the HUD its figures are outlined (`SoraCounter.over_world`),
as every word there is.

**Every foe that fights has a bar over its head** (`FoeBars`, `interface/world/foe_bars.gd`;
`FoeBar`, `interface/world/foe_bar.gd`; Roberto, November 2026: health bars for the foes, the damage
on them). `FoeBars` looks the foes up each frame (`Foe.GROUP`), so nothing has to tell it of them
and a foe's first blow is already counted; a bar stands where the foe's head shows on the screen
(`Foe.crown()`, unprojected, with no viewport of its own, and not past `FAR` 48 m), while its band
is after the party or for `LINGER` (3 s) after it was struck, with the damage it has taken of late
as one number beside it (the blows of a combo summed, held `SUM_HOLD` 1.5 s); a fallen foe's stays a
moment and is let go (`spent()`). **A boss's band has one bar for all of it**, at the foot of the
screen's middle with its name centred over it (`BossBar`, `interface/world/boss_bar.gd`): a band
marked `EnemyGroup.boss` has no bars over its foes; while it hunts (`EnemyGroup.hunting()`) the bar
shows the Life of all its foes together and the damage of late over its end, and when the band falls
it empties, its white runs down, and it goes. The one boss there is, and its name, are placeholders.

**The party, the spells and the Sora are up only while they are needed** (Roberto, November 2026,
after Elden Ring). `WorldHud` fades the three together (`FADE` 0.5 s; `shown()` says how much of
them shows): they are up while a fight is on (`set_fighting()`), for `LINGER` (4 s) after something
of them changes (`wake()`: the party shown anew, a row whose Life changed or whose Energy is spent,
`PartyRow.stirred`, a spell cast), while a spell rests (`SpellBar.resting()`) or the Sora is being
counted (`SoraCounter.counting()`), and always for a player who asked ("Always Show the HUD" on the
Accessibility page, `Settings.hud_always`, which is also how a test holds it up). **What says a
fight is on is aggro** (`AggroWatch`, `world/aggro_watch.gd`, a node of the `Overworld`): it asks
every band each tick whether it is after the party (`EnemyGroup.hunting()`), says `began` at the
first that is and `ended` once none has been for `grace` (3 s), so a band that loses the party and
finds it again a breath later neither ends the fight nor begins another. The overworld answers both
by telling the HUD and by playing the battle's music or the place's own again
(`Overworld._on_fight_began()`, `_on_fight_ended()`). The prompt, the news, the notices, the lock's
mark and the foes' bars follow what they stand for and wait on none of this.

**Nothing of it stands in a box or on a shade** (Roberto, October 2026: the boxes looked out of
place beside the drawn pages; November 2026: the two shades then laid in its corners were gradients,
and he found them weird). What replaces them is the usual answer for text over a moving picture,
contrast that belongs to each mark and not to a patch of the screen, as the accessibility guidelines
for games ask: **every word is light with a dark outline** (the skin's World styles: `WorldLine`,
`WorldNote`, `WorldKicker`, `WorldCount`, `WorldTally`, `Banner`), **every bar and slot sits on a
dark well a little larger than what fills it** (`RIM` 2 px), and **every line is white over the dark
and black over the light, never grey and with no shadow** (`Hairline.over_world`: the line drawn
through `interface/widgets/world_ink.gdshader`, which reads the screen behind it a little blurred
and picks the theme's `Hairline.on_dark` or `on_light` there, so a line that crosses from sand to a
dark figure turns as it crosses; Roberto, October 2026: first a dark edge round the hairline read as
a border, then the grey line on its soft shadow was not wanted either). It was shot at Low over the
Tower's floor, the night sand and a fight; Ultra, noon and water were not.

**The prompt, the news and the notices** are as they were: the prompt (`prompt()`: **the interact
key on its pill** beside what it does, the words for the device in hand, over a hairline as wide as
they are that draws itself whenever the offer changes, `%CueRule`; the world is its one writer,
§16), a news line ("Gwendolyn joins you", "A Step Opens: 3 of 10", a `Headline`: the words over a
hairline exactly as wide as they are, which draws itself for every line), and **the notices of what
was just taken** at the bottom left, over the spells (`notice_item()`: the article's picture, or its
stand-in, `Widgets.item_picture()`, then its name with how many right after it; one under the other
under the small word **Taken** and a rule of its own, `%TakenHead`, the column as wide as its widest
notice so the rule runs exactly that far; each fading after `NOTICE_HOLD` 3 s, the word with the
last). **No day and no count of what is carried** (Roberto, October 2026). **The HUD steps aside
under any page** (`step_aside()`): the pause menu, a panel of the Tower, a keeper's service, the
page that asks whose place a recruit takes; the prompt, the news, the party, the spells, the Sora
and the foes' and a boss's bars go and come back, and the notices are put away for good, what was
taken being in the bag the menu opens on.

**Faces are drawn from the models** (Roberto, November 2026: faces rendered from the models, on the
roster and on the HUD, so that they follow whatever the model becomes). `PortraitStudio`
(`interface/widgets/portrait_studio.gd/.tscn`) is one small viewport (`SIDE` 192 px) with a world of
its own, a body standing in it and a lens on its head; it stands under the tree's root, made the
first time a face is asked for, and outlasts every scene. `PortraitStudio.face_of()` gives a picture
at once, blank until the studio has drawn it a few frames later, and the same picture to everyone
who asks, so nothing waits and whoever shows it is redrawn by the picture itself when it arrives. A
Character whose look changes says so (`Character.look_changed`) and is drawn again into the picture
already given out; nothing changes a look yet, and this is what the Dreamer's customisation is to
say. **With no screen to draw on (a headless run) the studio draws nothing and the faces stay
blank**: a face is judged in a look, not in a probe. `Face` (`interface/widgets/face.gd`,
`Face.of()`) is that picture, square, on a plate of its own: dark for someone known, and for someone
the party has not met their black shape on a paler plate, who they are kept back. The HUD's rows,
the Tower's roster, the Party page's grid, the Inventory's reel, the page that offers a recruit and
the new-game page's two bodies show faces. **The portrait pictures are no longer shown**;
`Character.portrait` and its files stay, since New Game still chooses a body by one and a save keeps
it, and are Roberto's to delete. The studio's framing and light are placeholders for him to set.

**A spell's picture is drawn from the spell** (Roberto, November 2026: "snippets of the actual
effects, similarly to how hero portraits are now", reflecting "every modification on a spell").
`SpellStudio` (`interface/widgets/spell_studio.gd` and its scene) is built as the portrait studio is: a
small viewport with a world of its own under the tree's root, a picture given at once by
`SpellStudio.picture_of(plan)` and filled in the next frame or so, one picture a plan for whoever
asks. **There are four of them** (`POOL`), each drawing one picture at a time, so the HUD's four
spells are drawn together (Roberto, November 2026: the pictures took too long to reach the HUD;
they took 84 frames, one studio waiting a third of a second of every picture out, and take one
now, `tests/look.sh menus` with the `hud` view saying how many). `SpellStudio.waiting()` says how
many pictures are still to come and `drawn()` whether one is in.
It **stages the plan in miniature with the looks the cast itself uses** (`SpellLookSet`), in the
plan's element with the heart left gold: every one of the first part where its shape stands it
(`SpellShape.arrange()`: three circles are three circles round a middle), as large as that part is
(`form_size()`), what flies shown a little way out; under each, the field of a part that stays and
the vortex of one that draws foes in; on each, lesser, what the part ends in; and behind it,
lesser, what it is made again as. **Every effect staged is held still at a moment of its life**
(`Effect.hold_at()`: its layers shown as they stand then, its particles run on to it at once, its
clock stopped): a third of a second into one that lasts (`HELD_AGE`), halfway through one that is
soon over, which waiting it out had let end before the picture was taken; the picture is read
back after the one frame it is drawn in. **The lens holds what is drawn**: the box of every mesh
of every effect as it stands at that moment, from as close as it can stand with each corner of
that box in its view (a corner nearer the lens needs more room, being drawn larger). The studio
eases nothing between physics ticks (`physics_interpolation_mode` off): a lens eased there would
frame a picture from where it stood for the one before. **A plan is known by its signature** (`SpellPlan.signature()`: its parts, its
element and what its modifiers add), so a ring put on or a step moved is another picture; the
studio keeps the last 64. What has no look of its own (a quicker spell, an even blow, a spell that
comes back) changes the signature and not what is seen. `SpellIcon`
(`interface/widgets/spell_icon.gd`) is that picture, square, on the spell bar's well. As with
faces, a headless run draws nothing: the probe checks what is staged (`stage_plan()` says how
many effects) and that a plan has one picture, and the pictures themselves are judged in a look
(`SHOT_ICONS`, §22). The framing is a placeholder for him to set.

**Every Principium, shape and element has a mark** (`Principium.mark`, `SpellShape.mark`,
`SpellElement.mark`): a white line drawing in `interface/marks/spells/`, 24 units a side, that a
control tints with the theme's ink, imported at three times its size to stay crisp. He asked for
simple available ones for now ("a sprout for Creation, a skull for Calamity and so on"): the ten
Principia's and the eleven elements' are from the Lucide set, under the ISC licence, and the five
shapes' were drawn here in the same line; `SOURCE.md` beside them says which is which and carries
the licence. All are placeholders for his own, replaced file for file.

**The pause menu is Elden Ring's** (Roberto, September 2026; docked pages October 2026; the three
panels November 2026). Escape (Start) opens an **overlay** over the world, **whose air goes on
moving** beneath it — the sky, the water, the wind, everyone's idling — while the party is held
still (`PlayerBody.Hold.MENU`; walking under it was
tried and taken out, October 2026, so W A S D work the menu as everywhere) and **every pack and the
sea's guard hold where they stand** (`EnemyGroup.hold()`, `DeepSeaGuard.hold()`, which the overworld
calls on `PauseMenu.shown`; Roberto, October 2026: opening it should feel a pause). **Everything it
shows stands on the panels** (above). On the left one, the pages as one large choice each
(`%Choices`: Party, Inventory, Journal, Map, System, the docked pages first, as
they stand in `pause.tscn`), then **Quit to Title** and **Quit to Desktop**, each asking first
(`ConfirmBox`, `interface/widgets/confirm_box.gd`: **no box**, the question large in a page's
heading face over a hairline as wide as it with a star at its middle, a line on what it costs, and
the yes and the no as this list's choices, all straight on a veil; the focus on staying, back
answering no) and saying how long ago the journey was last saved. At the bottom right, where the
world's HUD shows it, stands the Sora the party carries (`%Summary`, a `SoraCounter`); **the party's
vitals are no longer on the overlay**, being on the HUD (Roberto, November 2026). **Over the list
the journey is named** (`%Journey`, `_name_journey()`): where the party stands, the Dreamer's name
in the face a Character's name takes (the overlay's one large word), and its level and time played;
**behind the list stands the chart's circle** (`%Chart`), and **a star rides the spine beside it to
the choice in focus** (`%Spine`, `_ride_spine()`); the choice itself carries the twin moons. The
overlay arrives choice by choice (`_arrive()`), and a page's name stands on a hairline that draws
itself (`%DockRule`, `%PageRule`), as wide as what stands under it. **The keys are named along the
foot of the screen, under the panels**, in the words that stand on the world.

It moves through layers (`Layer`): the overlay; **a docked page** — Party, Inventory, Journal
(`MenuTab.docked`) — which takes the left panel in place of the list, under its name
(`%DockHeading`), **the world still running**; Party and Inventory **keep their panel up all the
while** (`MenuTab.keeps_panel`, Roberto, October 2026), showing whatever the left side has in focus;
**stepping into that panel** (pressing on the left, or the focus landing in it;
`MenuTab.panel_wanted`, through `open_panel()` / `close_panel()`) alone pauses the game and muffles
the music; and **a whole page** — Map, System — which pauses it. **Two pages are on no list**
(`MenuTab.on_overlay` off: the Grimoire and the tree of skills; Roberto, November 2026: spells are
written and levels bought at a site to rest at): a place in the world opens one by itself
(`open_station_page()`: a site's rest page, the Tower's lectern), and back leaves it, saying so
(`station_page_closed`) for the rest page to come back; pause closes it as it closes everything.
Back (`cancel`) steps out one layer at a time (`back()`), Escape closes it all from anywhere; **the
map key** (`map`: M, Share or the touchpad) opens the Map from anywhere and closes it again;
`paging()` says the game is paused under a page or a panel, `docking()` that a docked page is up. A
controller coming loose opens the System page, paused. It refuses to open on the title or mid-fade.
It takes a picture of the world as it opens (`snapshot`, before the menu is drawn), which the System
page shows as the moment the journey stands at and a save made there is listed with. **The quick
save and quick load keys answer whether the menu is open or not**, a line at the top saying what
they did (`say()`).

**The overlay is the one place pages are chosen**: a page carries only its name, with no row of
pages to turn, so it keeps every key for itself. **A row of tabs inside a page is a row like any
other** (`TabStrip`, the System page and the settings window), centred on its page between the keys
that turn it on their pills (A and D on a keyboard, L1 and R1 on a controller), as the Inventory's
pockets stand between theirs: up from wherever a page has nothing above inside it (the top of a
list, a list that stops at its first row; `Control.find_valid_focus_neighbor()`) lands on the open
tab, left and right along the row turn the pages as they go, and down goes back into the page
(`TabStrip.steer()`, which the page calls from `_input` before the focus moves); the shoulder
buttons (`focus_left` / `focus_right`, L1 R1) turn it from anywhere, and the page says which way
works on the device in hand (`SystemTab.tab_hint()`). **On a controller the right stick is a mouse**
whenever the pointer is shown (`PadPointer`, under the pause menu): it moves the pointer, faster the
further it is pushed, and pressing it in clicks, marked as an emulated click so the prompts stay the
controller's. **One selection at a time, everywhere** (`HoverFocus`, `interface/hover_focus.gd`,
beside the pointer under the pause menu; Roberto, October 2026): the pointer coming over a button
that takes the focus gives it the focus, and the focus moving off a button the pointer rests on (by
a key or a stick) drops that button's pointed-at look (`NOTIFICATION_MOUSE_EXIT` sent to it) until
the pointer moves again, so the pointer's highlight and the keys' focus are never on two things; a
tab is left to its press. The System page always opens on its Saves pocket, the focus on the Saves
tab itself; down goes into the list.

| Page | `key` | View | The world | On its panels, left to right |
| --- | --- | --- | --- | --- |
| **Party** | `party` | `LEFT` | runs on | The roster; the profile, or the deck |
| **Inventory** | `stores` | `THREE` | runs on | The bag; the item (optional); its deeds |
| **Journal** | `journal` | `SIDES` | runs on | The quests; the journey's standing |
| **Map** | `map` | `NONE` | paused | The sheet over the whole screen; its keys on a pane |
| **Grimoire** | `grimoire` | `THREE` | paused | The spells written; the one in hand; the spell and its slots. Opened at a site to rest at or the Tower's lectern, never from the overlay |
| **Skills** | `skills` | `SIDES` | paused, veiled | Whose tree; what is held (optional). Opened at a site to rest at, never from the overlay |
| **System** | `system` | `WIDE` | paused | The journey in play; its five pockets |

**Party** (`SheetTab`, `interface/pause/tabs/sheet.gd`). **The keys walk the faces on the left**,
the world running on, and beside them stands all the while the **profile** of whoever's face holds
the focus, the way Deadlock shows a hero (Roberto's reference, October 2026). **The profile is a
widget of its own** (`CharacterProfile`, `interface/widgets/character_profile.gd/.tscn`:
`show_character()`), which the new-game page stands its Dreamer in too, on a pane of its own where
the wide panel stands; a page takes what it needs of it (`standing` for the level, `history` for the
skills, `aside` and `foot` for lines of its own). In it: their own model, large and close,
**standing out of the pane's frame** in their lingering pose (`Figure`, a `DialogueBust` that is the
profile's own child, not the pane's, anchored to the screen's right side, `distance` 2.7;
`Character.linger()`), in front of a flat copy of its own shape (`Silhouette`) and of **the night's
chart, between the twin moons, crowned by a constellation of their own** (`%Chart`,
`SkyChart.show_sign()` with their `id` and their star's colour; the drawn layer, above); their name
in its own face (`Signature`, **every name one size**, 64 points, the longest on the roster fitting
with room to spare, and smaller only when a typed name will not fit) with **their cognomen right
under it, smaller and one size for every cognomen**, at its own width (`%Epithet`, the theme's
`Cognomen`, 28 points; Roberto, October 2026: the names were too large, and a cognomen set as wide
as its name came out a different size with every name; the line keeps its height for those who have
none, so the name never moves), the two **standing on the page's horizon** (`%Horizon`), their race
and the principium they start on as slanted tags under it, and **the key that opens their deck named
at the foot of the panel** (the profile's `foot`, which the page fills); and their base facts as
figures (`_write_facts()`): **the level as the page's one large numeral**, **each attribute over
what it feeds** (`%Scores`, `_score_column()`): Strength the Life and Dexterity the charges of
Energy, each at its whole, and, since Power and Essence left the game, **Intellect how much sooner a
spell comes back and Psyche how much more it does**, as shares (`SpellCompiler.haste()`,
`potency()`, `magic/spell_compiler.gd`; "Cooldown" and "Potency" are placeholder words and the
shares placeholder numbers), then the skills they hold, by name.

**The roster is faces** (`Face`): the Dreamer above, then **the races two to a row**, each race
named over its two (a `Kicker`), in the races' own order (`GameState.RACES`, `GameState.by_race()`),
**whether they march or not**; the marchers in colour and those left at the tower in greys
(`assets/shaders/grayscale.gdshader`, lifted toward a mid grey so a dark face never sinks to black),
with how many march of the three there may be beneath it. It lists the roster, so only those the
journey has met; who is still to meet shows at the Tower's Muster alone (below). Beside it runs a
spine whose star rides to the row of whoever is shown (`_lay_margin()`, `_ride_spine()`). **Pressing
a face, or the card key** (`feature`: F, Square), steps into the panel, pausing the game, the
profile and its model stepping away for the page's own pane (`%Panel`, the same pane in the same
place): it turns to their **deck**, which then takes the keys (`open_panel()` → `look_into_sheet()`,
`FOCUS_NONE` otherwise, `_reach_sheet()`); back, or the card key again, steps out to the profile and
the faces (`close_panel()` → `leave_sheet()`). The deck is, from its head: **every skill they hold
from the tree, written out** under its heading (`_build_abilities()`, `RulesText.skill()`, as a card
writes it); **their race's card**, the one left of the old class cards (`FlipCard`,
`interface/pause/tabs/flip_card.gd`), showing its front — the race's own picture (`Race.card_art`; a
placeholder in its colour, marked as one, until there is art) under its name — and turning over,
while the focus or the pointer is on it, to its back: who its people are and where on the tree they
start; their story, their outfit and rings; and **their levels, which are the leader's alone**
(`_build_levels()`; Roberto, November 2026: levels are bought with Sora on the tree, and the tree is
the leader's): what the next node costs (`SaveData.node_cost()`) and a button into the Skills page
(`page_wanted`, which the pause menu answers by opening that page and coming back to the deck after
it). Of a companion it says only that they stand at the leader's level. A flip card turns only while
it can take the focus, and a turn cut short always finishes; its back is set at the largest size
that fits (`_fit_words()`).

**Inventory** (`InventoryTab`, `interface/pause/tabs/inventory.gd`). The pockets across the top of
the left panel — All, Swords, Rings, Consumables, General, Mystic, Key (Swords since November
2026: the sword in the leader's hand and any in the bag) — centred between the keys that turn
them on their pills, and, being wider than the column since Swords joined them, scrolled between
the keys so the one chosen stands whole in sight (`%Pockets`), never widening the column past
the panel's 544 px; turned, while the keys are on the rows or nothing holds the focus (an empty
pocket, which says so), with left and right (A D, the D-pad, the stick; taken in `_input` before the
focus could slide across into the panel), or `tab_left` / `tab_right` (L2, R2) at any time, or
clicked, the world running on. Each row is a button: the item, its category, who wears or wields
it, and what it does under that, the rows chained up and down, the list following the focus; the
bag's count
stands under it as a small word. **The centre panel shows all the while the item whose row holds the
focus** (`preview()`), **the way the Party page shows a Character** (the drawn layer, October 2026):
at its head a stage (`%Stage`) where **its name is the panel's one large word**, in the name's own
face, set as large as the room beside its picture allows (`%Called`, a `FitLine` standing on its
foot) and resting on a horizon that runs off the panel's edge (`%Horizon`), **its kind and who wears
it as tags under the line** (`%Tags`), **its picture resting on the line on a slab of its own**
(`%Picture`, `Bust`; `Article.picture`, until it has one a labelled stand-in with its initial), and
over it all **its facts as figures under small words** (`%Facts`: a ring's tier, how many are held,
what one is worth over a stroke of the Sora's gold; `Widgets.figure_column()`); then, in a space
that scrolls when they run past it (`About`), what it does (its `blurb`) and **its lore**
(`Article.lore`, a longer piece of its story the list leaves out; placeholder text today). **The
centre may be left out** (`MenuTab.centre_optional`, on the menu-view key), so the leader is seen
between the bag and what is done with it. **The right panel holds what can be done with it**
(`%Deeds`), under the reel of whoever it is for; **pressing a row steps into it** (`choose()`),
pausing the game. No model stands there (Roberto, October 2026: the space went to the item).

**Over a ring's button stand the five ring slots of whoever is shown**, each ring as its picture, to
look at only; **Put On turns them into the choice** (`_set_placing()`): they alone take the keys and
the pointer, with the button, now Cancel, the rows, pockets and reel let be, and the slot chosen
takes the ring — into the next free slot when it is empty, or in the place of the ring worn there,
which goes back to the bag (`SaveData.wear_ring_at()`, `Character.swap_ring()`); back gives the
choosing up. A ring is **Put On** or **Taken Off**; a potion is **Use**d on whoever is shown; the
Tonic of Rebirth is **Drunk**, which offers in the panel every node of the tree back with the Sora
they cost, where the leader starts staying as it is (`_build_rebirth()`, `SaveData.rebirth()`); **a
weapon is the leader's and stands in the list as theirs while wielded**, its one deed **Wield** or
**Put Away** (`SaveData.wield()`, `sheathe()`). For anything worn or wielded, and for the tonic, the
reel holds the leader alone (`bearers()`), since nobody else has equipment or a tree (Roberto,
November 2026); a potion is still used on anyone. **Who is shown is picked on a reel**, the way
Breath of the Wild turns its tabs (`%Who`, `%Reel`, `turn_bearer()`): them large in the middle with
their name, the one either side smaller beside the key that brings them in (`focus_left` /
`focus_right`, Z and C, their bound labels) and pressed to bring them in, sliding along as it turns;
it runs through the party as it marches and then everyone at the tower by race (`bearers()`,
`GameState.by_race()`), the Dreamer first, those at the tower in greys as on the Party page
(`Widgets.greyscale()`).

**Journal** (`JournalTab`). The quest log on the left panel: **the quests begun** (`QuestSet`,
§15), the open ones first, each its title, who asked it and the line of the stage open, the giver
named in it, or "Done." (`Flavour`); with none begun it says so in a line (`Name`) and a quieter
one under it. On the right **the journey's standing as figures under small words** (`%Standing`:
the packs beaten, the relics found, the quests done; the difficulty that stood there went with
difficulty itself, November 2026).

**Map** (`MapTab`, `interface/pause/tabs/map.gd`). **The sheet fills the screen** (`WorldMap`), the
Tower and the party marked on it **by shape alone, with no names** (`MapMark.Mark`; Roberto, October
2026): the Tower a four-pointed star in its blue, the party an arrow pointing the way the leader
faces, turned as the sheet is (`WorldMap.mark_outline()`; the facing is kept beside the position as
`SaveData.world_heading`, saved, and the leader faces it again when a save is loaded), and the
player's own **pins**, kept on the run and saved. Its keys are named down the left, one to a line,
on a pane of its own where the left panel stands, never buttons (Roberto, October 2026, after Elden
Ring): the wheel, or the page keys (`tab_left` / `tab_right`: Page Up and Page Down, L2 and R2)
zoom, the line naming the Scroll Wheel on a keyboard and mouse and L2 R2 on a controller; a drag
moves the sheet; `map_whole` (R, Triangle) shows it all again; `map_clear` (X, L3) lifts every pin;
the map key closes it. **Pins are set in marker mode** (`feature`: F, Square;
`MapTab.set_marking()`): the pointer becomes a ring (`interface/marks/ring.svg`), the right stick
moves it on a controller, and Confirm (E, Cross) or a click that does not drag sets a pin where it
stands or lifts the one under it (`WorldMap.mark_at()`); back leaves marker mode before it leaves
the page. **Under the keys stand the sites found to rest at** (`RestSite`, the Tower first), a
`Row` each and the page's only buttons, each marked on the sheet as a dot in the sand's colour
(the Tower is its star): a row brought into focus by a key or the pad centres the sheet on its
site (`WorldMap.centre_on()`, zoomed in to `SITE_ZOOM` at least), the focus the page puts there
as it opens leaving the sheet whole; pressed, or its mark clicked out of marker mode
(`WorldMap.touched`), it asks to travel there (`ConfirmBox`), refused while a fight is on with a
line saying so (`AggroWatch.fight_on()`), and a yes closes the menu and asks the world
(`PauseMenu.travel()`; Roberto, November 2026, after Elden Ring). **The sheet is looked over with
the hand the tree of skills is** (`PanZoom`,
`interface/widgets/pan_zoom.gd`, a `view` on each): how far in it is zoomed, what point stands at
the middle and how it is turned, as the one mapping between a chart's own coordinates and the pixels
of the control that draws it; it zooms round a point, keeping what is under it where it is, slides
as an image program's hand tool does, and reads the pointer for both (the wheel and a pinch, a drag
and a two-finger swipe), saying when a left click never dragged (`clicked`). Whoever owns one says
how many pixels a unit takes zoomed all the way out (`fit`) and where the view's middle stands
(`middle`), and holds the view to its chart when it moves (`moved`).

**Grimoire** (`GrimoireTab`, `interface/pause/tabs/grimoire.gd`; §13a). **Where the leader writes
spells**, a page of its own that pauses the game, rebuilt in November 2026 when Roberto found the
list of text buttons it was "needs a lot of work before it can be considered a proper interface",
and again later that month, when he found equipping weird ("no real indication of what spell is
equipped and what is not"), writing free and anywhere, and the page off the interface's rules.
**It is not on the overlay's list** (`MenuTab.on_overlay` off): a site to rest at and the Tower's
lectern open it by itself (`PauseMenu.open_station_page()`; Roberto: creating a spell should
have a cost and not be done at any place), and back leaves it for the page that opened it.

**On the left panel the spells written, a row each** under **New Spell**, turning over onto the
sand with the focus (`Widgets.sand_on_focus()`): the spell's picture drawn from its own effects
(`SpellIcon`), its name, the marks of what it is made of in order (its shape, its element when
it has one, its steps; `MarkGlyph`, which draws a mark in the ink of the ground it stands on, so
the marks turn over with the row), and, for a spell set in a slot, **the key that slot answers
to on its pill** (`KeyCap`: the D-pad's arm on a controller, 1 to 4 on a keyboard, renamed as
the device changes); a spell set in none has none. Under them, how many pages are filled.

**On the centre one the desk, where the spell in hand is made from its base up**, each row named
by a kicker over it (as every word that names what stands under it is). Its **Name**, a text
field: the mage's to give, and until then made from its element and its shape ("Fire Circle",
`made_name()`), which the field shows as its placeholder; a written spell renamed is renamed on
its page, for nothing (`SaveData.rename_spell()`). Its **Nature**, a row of cells (Offensive
alone can be chosen yet: the others are shown and barred). Its **Shape** and its **Element**,
each a row of cells, a mark over a name, the one chosen underlined (the skin's MarkCell and
MarkCellOn). **The ten Principia always in their order**, as cells of the same kind: one already
applied is spent and carries its step's number in its corner. Then the **Steps** applied so far,
in order, with the places still open after them: **a step is taken in hand by pressing it and
moved Earlier or Later or Taken Off**, since a step changes the spell as the ones before it left
it and their order is meaning; with none in hand the last is meant. And **how many steps the
journey has open of the ten there can be** (`SaveData.steps_open`, `Spell.STEPS_FIRST` 2 of
`Spell.STEPS_MOST` 10; more are found out in the world, §13a). At its foot, **what writing it
costs**, as a figure under a small word over the Sora's stroke, beside the Sora held, and
**Write** (**Rewrite** for a written spell changed): the spell in hand is a draft until it is
written (`write_draft()`, `SaveData.buy_spell()`), for what it is made of (`Spell.price()`),
over the page it was taken from or on a new page; barred, with a line saying why
(`why_unwritable()`: written as it stands, the purse short, the Grimoire full). **Every cell of
the desk is made once and repainted**, so the keys stay where they are as the spell changes; only
the steps and the right panel are built anew. A cell names itself again when the language
changes (§17b).

**On the right one the spell, laid out as the Inventory lays out an item**: its picture on a slab
of its own (`Bust`) with its cooldown and its blow as figures beside it, compiled as the leader
would cast it now (`Character.plan_of()`, so a ring put on changes the words and the picture);
**its name the panel's one large word**, in the names' face as large as the stage allows
(`FitLine`), standing on a horizon that runs off the panel's edge, with its nature, shape and
element as tags under the line; then **What It Does**, line by line, and **Set In** (each under a
`SectionHead`): **the four slots laid out as the HUD lays them**, Up over Left and Right over
Down, each a square plate with the picture of the spell set there and its key on a pill, the
one the spell in hand is set in underlined (`SlotChosen`), the D-pad walked as it lies.
Pressing a slot sets the spell in hand there, out of the slot it was in; pressing the one it is
in takes it out (`SaveData.equip_spell()`). The slots take a spell only once it is written as it
stands (a draft is set in none, and a line says to write it first). A written one can be **Torn
Out**.

Two things it does not do. **Moving along a row does not choose** (a cell is pressed to choose it):
the skill's option rows have the focus choose, and here the pointer gives the focus to what it
passes over, so a spell would be remade by moving the mouse across the page. **A name needs a
keyboard**: there is no on-screen one, so on a controller a spell keeps the name made for it.

**Skills** (`SkillsTab`, `interface/pause/tabs/skills.gd`; "Skills" is a placeholder name, and so is
every skill's; §13). **Where the leader buys nodes of the tree of skills with Sora, each one a
level** (Roberto, November 2026: the tree is the leader's alone, and the tree itself is the centre
of its page): a whole page that pauses the game, always on the leader, opened only at a site to
rest at (its rest page's **Level Up**; Roberto, November 2026: levelling up is done there), never
from the overlay; the Party page's deck says what the next node costs and where it is taken. **The tree stands between the panels, on no panel of its own**,
over the veiled world (`SkillChart`, laid to the centre's place, `Layout.Slot.CENTRE`, and to the
wide one's while the list is left out, which is how the page first opens, so the tree has the room).
On the left panel: whose tree it is (their name, their race and where they start, their level),
**what the next node costs as the page's one large figure** over the Sora held
(`SaveData.node_cost()`), the node in focus written out as a card would — what kind of node it is
and whose wedge, its name, what it gives, and whether it can be taken now and why not (not enough
Sora, out of reach, another form of it held) — and the page's own keys, one to a line: accept takes
the node, the wheel or the triggers zoom, `map_whole` shows the whole tree again. On the right
panel, **everything the leader has from the tree so far**: what its nodes add to each Attribute
(`SkillTree.boost_of()`), then every skill held under its kind (`Skill.KINDS`: Movement, Sword,
Spell, Bond) with what it does, or that it needs its feature's gift to work (`SkillTree.working()`);
the list turns to the skill in focus when it is one held. **The chart only draws and finds; taking a
node is the page's** (`take_focused()`, which asks `SaveData.buy_node()` and is refused with a
sound).

`SkillChart` (`interface/widgets/skill_chart.gd`) draws the tree for one Character **in the night
chart's hand**: every link a hairline, every node between a dot, every skill a four-pointed star, a
bridge a star in a small ring, an entry a ring, and at the centre the Dream as the twin moons'
crescents. What the Character holds is drawn in the full ink, what they could take next in the open
ink and the rest faint, so the way out from what they hold reads at a glance; their start wears
their own star's colour, as a bearer's star does on the chart; round the rim stand the ten
Principia's names, each across from its duality, with their Olrún under them; the node in focus
wears a ring. **It is looked over as the map is** (its `view`, a `PanZoom`): the wheel or a pinch
zooms round the pointer (to `ZOOM_MOST` 4), a drag slides it, and the whole tree is what it shows
first, fitted to the room it is given with its names inside it (in a room too narrow for that to be
worth it, the tree alone); its marks grow and shrink with the zoom, within limits (`MARK_LEAST` 0.5
to `MARK_MOST` 1.5). **It takes the keys while it holds the focus**: the arrows walk to the node
that way, along a link when one goes that way and to the nearest node that way when none does
(`node_toward()`), the view following the focus (`bring_in()`); the triggers zoom on the node in
focus (`zoom_on_focus()`); accept asks to take it (`asked`), as a click that never dragged does, and
the pointer focuses the node under it (`pointed`). Its inks are the theme's (`SkillChart`,
`SkinMaker._drawings()`).

**System** (`SystemTab`, `interface/pause/tabs/system.gd`). On the left panel **the journey in
play**: the picture of the moment the menu was opened on (`set_picture()`), where the party stands,
who leads it and how far it has come. On the wide one **five pockets of its own** along a tab row
(`TabStrip`): **Saves** — the save browser (`SaveBrowser`, below), a **New Save** heading the live
journey's list; **Sound** — the three bus volumes; **Graphics** — fullscreen, window size, the
quality (Low, Medium, High, Ultra), the antialiasing and the look options, the head of the page
chained by hand (`_chain_head()`) so right walks along its first row and reaches Quality only after
the last, and down goes to Quality; **Controls** — the camera's sensitivity and the key mapping,
every bindable action, and a restore; **a key two actions share is yellow when they are used in
different places** (one in the world and one in the menus never meet) **and red when they are used
in the same place**, where one press would do both, with a note saying which there are
(`Settings.overlap_of()` against `USED_IN`, which names the world, the menus or everywhere for every
action), the list chained from the slider through every row to the restore button so stepping down
walks it all, its scroll following; **Accessibility** (`AccessPage`) — two sections, each under a
heading that runs on into a hairline ("Seeing", "Motion and Control"): the language; **colour
vision** (Typical, protanopia, deuteranopia, tritanopia; `Settings.Vision`), which lays a
daltonising correction over the whole screen at a strength (`interface/colour_vision.gdshader`, on a
canvas layer of its own above every menu, held by Settings); screen shake; hit stop; reduced motion
(`%Calm`); keeping up a run after a dash without holding the button (`keep_running`); the camera
turned or tilted the other way (`invert_turn`, `invert_tilt`); and keeping the party, the spells and
the Sora on the screen (`hud_always`), each with a line on what it does. The Sound, Graphics,
Controls and Accessibility pages are the shared `SettingsPage` scenes under `interface/settings/`,
the same four the title's `SettingsWindow` holds, **every one standing in the same centred column**
(`SettingsPage.CONTENT_WIDE` 912 px, as wide as the Graphics page's grid), so turning from one to
the next the page keeps its place. **A switch that is on keeps its resting plate**, so while it
holds the focus it wears `SwitchLit` (`Widgets.light_switch()`, every page's switches lit as it is
first shown), its words inked for the sand Godot lays over it, which never gives a pressed button
the focus colour. Quitting is no pocket: the overlay offers it under System. `SettingsWindow` is the
same settings pages for a game that has not begun, **as a whole page laid out the way System is**
(Roberto, October 2026): its name at the top left, its tab row centred between its keys, the pages
in the settings' shared column, the focus on the tab as it opens, and Back along the foot on a
button the pointer can press (back closes it).

**The Tower's panels are pages** (`PageFrame`, `interface/panels/page_frame.gd/.tscn`; Roberto,
October 2026: whatever was not yet on the interface's page was to be brought onto it; the panels
stood as dark boxes in the middle of the screen, each with a bar that said Close), **and stand on
the panels every screen stands on** (a `PanelLayout` in the `WIDE` view; November 2026). On the left
panel the panel's name in `Display` over a `Hairline` as wide as its column, and under it its facts
as figures under small words (`side`, `set_facts()`, `Widgets.figure_column()`); on the wide one
what the panel holds (`body`), its lists under `SectionHead`s; and at the foot, under the panels,
the key that leaves it on a `PromptButton` that can be pressed as well. **No veil is laid over the
world under it any more**: the panes are what the words stand on. **Back and the pause key both
leave it** (`closed`), which nothing but the Close bar did before. It comes in as a page does
(`arrive()`). A panel is a scene that inherits `page_frame.tscn`, filling `Body`, and a script that
extends `PageFrame`; whoever opens one holds the party and has the HUD step aside
(`Overworld._show()`, `NpcHost`).

| Panel | Opened by | On its left panel | On its wide panel |
| --- | --- | --- | --- |
| `PartyPanel` | The Muster | How many march, how many are on the roster | A row each, a switch |
| `TowerPanel` | The Forge | Its level, the Sora held, the next cost | Its floors; raising it |
| `RestPanel` | The Berth, or a site to rest at | The wounds there are to mend | Rest and Mend, the Grimoire and Level Up, a choice each as the overlay lists its pages (the two pages opened by themselves, the rest page coming back when they are left by back); what came of a rest |
| `LiftPanel` | The lift's deck | The floor it stands at | A button a floor, the roof first (§16) |
| `ServicePanel` | A keeper's talk | The Sora held | The keeper's rows, a button each |
| `RecruitPanel` | A recruit's talk | — | Who they are; whose place they may take |

**A keeper's service** (`ServicePanel`, `interface/panels/service.gd`) is what an NPC does after the
talk: the Healer lists the hurt and makes a Character's Life whole, the Smith lists every ring with
what raising it a tier costs, the Merchant lists its stock with prices. The page is named after the
keeper and their trade (`name_page()`), each row a name over what is said of it and one button,
barred when what it does cannot be done now. Every price and stock is a placeholder.

**The roster at the Muster lists those not met as shapes** (Roberto, November 2026). After a row for
each of the roster (their `Face`, name, calling, level and Life, and the switch that sets them
marching or leaves them at the Tower, the Dreamer's barred), `PartyPanel` adds one for everyone of
the cast the journey has not met (`GameState.cast()`, less whoever `SaveData.member()` finds): a
`Face` asked for as unmet, their black shape on a paler plate, beside "Not met yet", with no name,
nothing to press and nothing the focus can land on. The Party page of the pause menu still lists
only those met.

**`RecruitPanel` only asks** (`interface/panels/recruit.gd`; Roberto, November 2026). Someone met
out in the world joins after the talk (`NpcHost`, §15): with room in the party they simply join it;
with three already marching the host opens the page it was given (`NpcHost.set_offer()`, which the
`Overworld` does with its own; without one, a recruit who finds the party full goes to the Tower).
The page says who they are and that three already march, and offers a button for each companion's
place and one that sends the newcomer on to the Tower; it emits `decided` with whose place is given
up, or with nobody, and going back is the Tower too. **The host does what was chosen**
(`SaveData.recruit()` with `in_place_of`). A companion who gives up their place is said first
(`NpcHost.sent_home`), so that the overworld can have their body leave in mist from where it walks
(`Avatar.vanish()`) before the party is formed anew without them; a recruit sent on leaves in mist
from where they stood (`Npc.leave_in_mist()`); and a line of news says which it was ("… joins you",
"… goes to the Tower"). The spots where the eighteen wait, like their names and their lines, are
placeholders.

**The new-game page** (`NewGamePanel`, `interface/panels/new_game.gd`) is **a whole page, a few
questions on the left and the Dreamer they make on the right** (Roberto, October 2026: the wall of
24 archetypes threatened someone who had just opened the game, and the model was to stand as on the
Party page); since November 2026 the questions stand on the left panel and the Dreamer on the
profile's own wide pane, with no opaque shade under them. Left, under small words: a **name** (the
authored Dreamer's, "Hero", is suggested and chosen whole, so typing replaces it and the journey
could begin at once), a **body** (two faces; the place a customisation of the Dreamer's look will
take, which does not exist yet) and **the spread of the Dreamer's attributes** (each at 1, and eight
points to put where the player likes; a row each, whose left and right, or the minus and plus beside
it, take a point out or put one in while any are left: `raise()`, `spread_left()`). **There is no
question of difficulty any more** (Roberto, November 2026: difficulty should not exist, and a fall
costs the Sora carried and nothing else). **A body is chosen only by pressing it** (the accept key,
a click; Roberto: hovering changed his choices): the keys and the pointer walk the options freely
(`HoverFocus` gives a hovered button the focus), and **what is chosen is underlined**
(`PortraitPicked`: the plate's foot in the ground's ink, kept under the focus plate, as an open tab
is underlined), so the chosen and the focused never read as one. **Up and down walk the questions**
onto whatever is chosen in the next row (`_wire()`). Right: a `CharacterProfile` (no level and no
skills: `standing` and `history` off) of the Dreamer the answers make (`made()`), their model in the
body chosen, their name as it is typed, set smaller when it is long, their tags, every attribute
over what it feeds as the spread makes them, and **the Dreamer's constellation**, the one sign
whatever the name; under the figures the pane writes out what an attribute raises while its row
holds the focus (`RulesText`), and nothing otherwise, at the largest size that ends before the name
(`_fit_told()`, `CharacterProfile.aside_room()`). Enter in the name goes to the button that begins,
Back (`cancel`) to the title.

**The save browser** (`interface/saves/save_browser.tscn`, after Baldur's Gate 3's load screen)
lists the journeys down the left under a heading that runs on into a hairline, one row each — who
leads, their level, how many saves, when it was last played — the one played last first; and down
the right **the journey in focus named the way the pause overlay names the one in play**
(`%Masthead`: where its newest save was made, its Dreamer in the name's own face as large as the
column allows, its level and time played; the live run's own before its first save), then its saves
(focusing a journey opens them), newest first, each with its picture, how it was made and where, the
level and the time played, and when (in the player's own time). Pressing a save loads it, asking
first over a run in play (`ConfirmBox`); the delete key (`feature`: F, Square), or its clickable key
along the foot, deletes the save or the whole journey in focus, asking first. Both lists are chained
up and down and lead left and right to each other; the pointer coming over a row takes the focus, so
the keys along the foot act on what it is on. The title shows it for Load Game, with a Back, as a
screen of its own (`spread`: the journeys on the left panel, the journey in focus and its saves on
one wide panel); the System page's Saves pocket (`SavesPage`) shows it with `saving` on.

**The title stands before a set of its own** (`interface/screens/title.tscn` over
`title_stage.tscn`, after Deadlock's main menu, which shows its title before a backdrop built for it
and never walked; Roberto, October 2026: the world itself showed the title badly, its horizon
broken, its sky not black and its sand not white). `TitleStage` holds the night's sky shader (black
with a breath of purple, the twin moons glowing moderately, their light kept to the sky), a key
light low behind the eye that lights the sand alone and casts no shadow, one fan of ground spaced
evenly in the angle it is seen at and flat out to `FAR_REACH`, so its horizon is the true one, and
placeholder dunes after a gypsum field (crests that wander, dunes a little taller or lower than
their neighbours, a sharp brink between a lit slip face and a shaded back) sinking into the flat
long before the horizon. **The dunes do not stop where the ground goes flat** (Roberto, October
2026: they vanished at the title's words, and were to fade instead): from `DUNES_WIDEN` on they are
counted further and further apart (`_dunes_to()`, `_wave()`), so that each is still seen over
several rows of the screen however far it lies, unevenly so as not to read as ruled, and where they
are too far to raise they are **painted into the sand** (`interface/screens/title_sand.gdshader`): a
soft fold of shade behind each brink, one behind the other and fainter up to the horizon, where the
sand is left plain for the sky to meet. The ground hands the shader every point's place among the
dunes and how much of a painted one shows there (the mesh's `UV`, from `_wave()` and `_painted()`),
so the painted brinks carry on from the raised ones. A fold takes the key light away in the shader's
own `light()`, which works the engine's diffuse out term for term (Burley's; the near dunes come out
within 1 of 255 of the engine's own) and goes from what shows as white toward a back's shade: the
far sand stands well over white under that light, and by more to one side of the view than the
other, so a fold made by leaning the ground's normal showed as nothing and then as a hard dark line
(a shader that names no diffuse model is given Lambert's, whatever the manual says, which greyed the
whole sand until `diffuse_burley` was named). **The dunes' shade is kept light** (the set's ambient
light at 0.75: Roberto, October 2026, had the dunes "a little more faded out, even at close
distance"; it lifts every back alike, the lit sand being white already, and the painted folds go
`depth` 0.4 of the way to that lighter shade). **It is never quite still, and never busy** (Roberto,
October 2026: subtle, slow, continuous motion that reinforces the atmosphere): its stars turn slowly
about a pole off to the upper left (the sky's `spin_rate`, 0.0012 a second, about a pixel and a half
a second at the window's size), wheeling past the Dreamer's constellation, which stands still with
the stars the sky holds under it and the moons; its washes drift where they lie; and **wind blows
spindrift across the near dunes** (`title_sand.gdshader`: faint wisps streaming downwind on the
sky's clock, thickest just past each brink and in passing gusts, fading with distance, paler over a
shaded back and a breath darker over a lit face, a few levels on the screen). **The sky's colour
keeps to the left** (Roberto, October 2026: the centre and right hold the constellation, the title
and the moons): the washes gather round a direction through the view's upper left (`nebula_at`,
handed to the sky as `wash_focus` by `frame()`) and lie thin elsewhere, over a quieter night.
**Nothing stands in it**: no Character, no Tower. It is framed by where things fall on the screen
(`frame()`: the horizon at `horizon_share` 0.42 of the height, the moons at `moon_at`), and the
title lays everything over it against what it reports (`horizon_y()`, `moons_middle()`). **The
night's chart stands in the set itself, round the moons** (`%Orbit`, a plate with
`interface/screens/title_chart.gdshader` on it, facing the eye from `ORBIT_FAR` off the way the
moons lie; Roberto, October 2026: a circle laid over the picture did not really encompass the moons,
which stand in perspective away from the middle of the view, and it was to be in the game as the
fight's menu was, with more of it in the sky): the chart's circle through the four tips of the two
(`tips_reach()`, the moons' own measure in the sky), broken at its top and foot with a small ring in
each break, and **a second circle of another design round both** (`ORBIT_OUTER` as wide, broken at
either side with a four-pointed star in each break: the first marks the upright, the second the
level). Seen through the eye's own lens it lies on the moons exactly, 0.004 of a moon off at worst.
Its lines are as thick on the screen as the interface draws its own however the plate is turned (a
distance counted in pixels across the line, by how fast it changes from one pixel to the next), and
its inks are the theme's, handed over by the title (`ink_orbit()`) and **weakened for a picture
mixed in linear light** (`TitleStage.linear_share()`: the interface mixes in the screen's own, where
0.16 of a pale ink on the dark sky shows as 0.033 of it does in the scene; a dark ink on white would
need 0.315). **Nothing is drawn on the sand**: a circle laid round the menu there in the same hand,
which he had asked for as "some lines on the sand", he had taken away on seeing it. **The title
always draws at full quality** whatever the player chose (`Settings.hold_full_quality()`: the
screen's own lines, the finest smoothing and filtering), the set costing little.

"BLACK SKIES" sits in white on the sky and "WHITE SANDS" in black on the sand, **all in capitals**
so every letter is one height (Roberto, October 2026), Cinzel Black at `0.105` of screen height,
**placed by its ink, not its label box** (`_glyph_height()` reads a capital's height off the
`TextServer`): the upper word stands on a baseline `GAP_RATIO` over the horizon and the lower hangs
its capitals the same way under it, and **the narrower of the two is set a little wider apart so
both run one width** (`_ink()`, a `FontVariation`'s `spacing_glyph`). **At either end the horizon
melds** (`%Flair`, `interface/screens/horizon_flair.gdshader`, after the painted smoke of Pyre's
title card and League of Legends' interface; Roberto refused a smear of the screen, which read as
low resolution, and then ribbons with a traced edge, which read as strange lines): toward the sides
the sand lifts into the sky as mist and the sky sinks into the sand as shade, one field of smoke
(noise warped twice through itself, carried outward) deciding how much of each point is sand, soft
where it passes from one to the other and full of fine grain, with no line and no edge anywhere in
it, and kept loose (wound tighter through itself it drew rings as agate has and left dark blots in
the sand, calmer under the horizon than over it, since a dark curl on white weighs more than a white
one on the dark); the middle is left exactly as the set draws it. It runs on **the title's own
clock** (`_flair_clock`, handed to the shader as `phase` every frame), which stands still while the
interface does, the smoke holding as it is; and it is given **the very row the sand is drawn up to**
(`TitleStage.horizon_y()`, the ground's far edge, made one level line across the view), since a
horizon given a pixel off shows through the meld as a hairline. For the same reason **the eye is
tilted so that edge falls exactly between two rows of the window's pixels** (`frame()`, the row
nearest `horizon_share`, worked out again whenever the window changes size): an edge inside a row
leaves that row half sand and half sky, a tone of its own that shows as a line wherever the meld has
made both sides of it alike (Roberto saw it white at 2550 by 1438, where it fell 0.73 of the way
down a row; at 1920 by 1080 it fell 0.18 down one and never showed). The drawn layer over the set is
sparing: the chart's circles round the moons, which stand in the set (above), and the one star that
falls (below). The menu runs **one choice under the other** down the middle of the sand, Elden
Ring's way, each a `ChoiceCentred` (the overlay's choice in the sand's inks: words alone, the one in
focus on a slanted plate of the sky with the twin moons at its head, its words in the very middle):
Continue (the newest save of any journey), New Game, Load Game (the save browser on a page of its
own as the new-game page is, named over a rule that draws itself, on the panels every screen stands
on, where it stood in a dark box over the view), Settings, Exit, the first in focus; the menu is
built anew each time it is shown, **every resting choice with a soft light behind its words**
(`WordGlow`, the drawn layer above), and **keeps the keeper of its focus through that** (`_wipe()`
frees its buttons alone, `_choices()` are those buttons: the keeper stands among the menu's
children, and a plain clearing freed it with them). **One star falls on the title, once, and becomes
the Dreamer's** (Roberto, October 2026: one falling star, not many now and then, and it turns into
the shining one): nothing is drawn in the sky over the words until a button is pressed; the press
that opens the menu sends a star down across the sky from the moons' side (`%Falling`, a
`FallingStar`, `interface/widgets/falling_star.gd`: `fall_to()` a point in a colour, `landed` when
it is there; a streak that slows as it comes, its tail as long as it is fast, its head turning ever
more slowly and the size of a constellation's first star as it lands its own way up), to where the
Dreamer's own star stands, and **from there the Dreamer's constellation unravels over "BLACK
SKIES"** (`%Sign`, a `SkyChart` with the Party page's size and field and no circle, moons or
meridian, cast as the title opens, held back with `withhold()` and let out with `unravel()` over
`UNRAVEL_TIME`). **The stars it joins are the sky's own** (Roberto, October 2026: the constellation
was to line up with star dots of the sky): the sky holds a star where each of the sign's but the
first will stand, there from the start, lit and glowing as every other of its field (`_light_sign()`
→ `TitleStage.light_stars()`, which turns each place on the screen into a direction for the sky's
shader, `named_stars`), so the lines run from dot to dot and each mark turns in over a star that was
already there. The sign's shape is not moved to the field's stars, which would give the title
another sign than the Party page's. It is the one sign the Dreamer has, **turned so their own star
leads from the left**, away from the moons (below), that star **coloured from the Dreamer the newest
save holds just as their Party page does it**, or from the authored Dreamer when no save reads
(`_cast_sign()`), and **set by eye rather than by its chart** (`_seat_sign()`): what is drawn of it
centred across the screen whichever way its stars fell, its lowest point `SIGN_CLEAR` over the
capitals of the upper word. It steps aside with the lettering; the menu opened again shows it whole
with nothing falling, and so does a title opened while the interface is held still
(`Widgets.still`). Starting fades the screen to black and into the world once it has loaded
(`SceneManager.go_to()` over the title's `FADE_TIME`), the moons glowing meanwhile; nothing of the
title moves (Roberto, October 2026: no zoom into the desert).

---

## 17a. Dialogue — `dialogue/`, `interface/dialogue/`

The logic follows `vanquish-all-evil` (a speaker per beat, lines in order) and keeps it as data a
designer can edit; choices, flags and quests are the next step (roadmap §2).

- **`Line`** (`dialogue/line.gd`): a `voice` (`DREAMER` or `GUEST`), the `text`, and a `mood`
  (`&"calm"`, `&"glad"`, `&"grim"` today) the speaker's body reacts with.
- **`Dialogue`** (`dialogue/dialogue.gd`): the ordered `lines`; `spoken()` fills `{name}`,
  `{calling}` and `{dreamer}`.
- **`Character.greeting`** is a Character's own dialogue; `talk()` falls back to
  `dialogue/library/greeting.tres`, a **placeholder** three-line greeting every companion and NPC
  shares until Roberto writes theirs. `epithet()` is the cognomen, or the calling when there is
  none. A talk is opened by a tower `Resident`, by an `Npc` through `NpcHost` (§15: a keeper, or
  someone met in the world who joins after it), or by a companion's banter.

**The staging is Hades', the hand the interface's own.** `Conversation` (a `CanvasLayer`) stands two
**`DialogueBust`s** either side of the screen, framed close from the waist up (`distance`,
`height`): `SubViewport`s with their own 3D world, a camera, a light and an `Avatar`, the Dreamer on
the left turned toward the guest on the right. The one speaking is lit, the other dimmed, and each
line makes the speaker's figure react to its mood (`Avatar.react()`: a hop, a shudder or a nod —
placeholders for the models' reaction animations). Between them, in the middle of the foot of the
screen and narrower than it, what is said is **set as a Character's profile is**
(`CharacterProfile`, §17; Roberto, October 2026: the dialogue had seen none of the interface's new
look): the speaker's name in its own face (`Signature`, a `FitLine`, every name one size as on the
profile) with their cognomen under it at the size every cognomen takes (`Cognomen`), the two
standing on a **horizon** (`Hairline`) that sets out, with its star, from the speaker's side
(`backwards` for the guest, on the right) and draws itself whenever the speaker changes
(`_turn_to()`); under it the words (`Speech`). All of it stands on the pane a page's panel is, so
nothing read stands on the world; there is no plate and no portrait, the figures standing beside it.
**Under it all the world is dimmed by a flat panel of the skin** (`Dim`, on the scene's `Shade`; it
was a rectangle of a colour of its own until November 2026, when the menus probe began to refuse
those), and the words that name its keys are outlined, as the world's are. Where a talk happens
while something goes on (the lift riding through it), a small word over a rule of its own width says
what, straight on the world (`%Ride`: a `WorldKicker` over a `Hairline` drawn `over_world`), as the
world's own notices are headed. Interact, the left mouse button or Enter advance; `cancel` leaves;
the last line closes it, and the keys for both are named under the pane as the device in hand calls
them (`_name_keys()`). `tests/look.sh menus` shoots it (`talk`, `reply`, `ride`).

---

## 17b. Text and translation — `locale/`, `tests/strings.py`

**Every piece of text a player reads can be translated**, by Godot's gettext flow; the English in
the code and the data is the source language, and no translation ships yet. The rules:

- **Text written in a script goes through `tr()`**, or `TranslationServer.translate()` in a
  static function, **before it is filled in**: `tr("%s joins you") % one.display_name`, never
  `tr("%s joins you" % name)`, so the template is one entry for the translator. A count takes
  `tr_n()` (the map's pins). A sentence split over lines for width is joined inside the call.
- **Data text** (names, blurbs, dialogue lines) is translated where it is read out: `Item.title()`,
  `Npc.title()`, `SkillNode.title()`, `Character.calling()` and `Dialogue.spoken()` translate what
  they return, and a name or blurb set straight on a control is translated by the control itself
  (Godot's auto-translation). A control is never found by its text, since its text is the source
  string (the new-game page knows what is chosen by its style, `NewGamePanel.picked()`).
- **A control handed its words translated already turns its own translation off**
  (`auto_translate_mode` Disabled), whether a script translated them itself or built them from
  translated parts: otherwise it looks them up again, harmless in a real language but bracketed
  twice pseudolocalised, which hides what the look is for, and a rich text's markup is read as
  words (the card on the Party page's deck, the rich text that writes a skill out there). Words
  joined before they are translated are never found at all, so each part is translated first
  (the Forge's floors, "name — what it opens"). The game's name on the title, which is a name,
  turns it off too.
- **A control that sets its own translated words and is never made anew takes them again when
  the language changes** (`NOTIFICATION_TRANSLATION_CHANGED`; `Settings.set_language()` changes
  it while the game runs): the Grimoire's natures and the cells of its desk, made once
  (`GrimoireTab._name_cells()`). A page rebuilt as it opens needs nothing. `tests/look.sh menus`
  with `SHOT_PSEUDO=1` shoots every page pseudolocalised, longer and accented, which shows both
  a word that is never translated and one with no room for a longer translation, and names every
  control in sight that looks up words handed to it translated already (a "SHOT twice" line
  each, once).
- **What names something is in title case; what says something is a sentence** (Roberto,
  October 2026: "Motion and Control", as a commit's title reads). A heading, a setting, a button,
  an action in the Controls list, a prompt's command ("Ride the Lift") and the name of a thing
  capitalise every word but the connectors (articles, conjunctions, prepositions); a particle
  that belongs to its verb is no connector ("Put On", "Take Off", "Walk Up"). A note, a status
  and a description stay sentences. `tests/strings.py` prints every short line that looks like
  a name and is not in title case; one that is a sentence after all is listed in its
  `STATEMENTS`.
- **The string table** is `locale/messages.pot`, written by `python3 tests/strings.py` from the
  `tr()` calls, the constants of display text it lists (`DISPLAY_CONSTANTS`: the settings' names,
  the attributes, the glossary, the spells' natures, and a constant that is one string, read whole
  however it is split over lines), the scenes' text properties and the data's text fields
  (`DATA_FIELDS`). Godot's own generator reads neither constants nor custom resources, which is why
  it exists. A language is the template copied to `pt_BR.po` (Poedit) and added under Project
  Settings > Localization > Translations, after which the Language setting lists it. **Checked with
  pseudolocalization** (`internationalization/pseudolocalization/use_pseudolocalization`): every
  translated string shows accented and bracketed, so a plain one on a screenshot is one that
  bypasses the table. The sheet probe lays in a two-line Portuguese translation and reads a
  journey's line on the save list in it.
- **The language** is a setting (`Settings.language`, on the Accessibility page of the settings and
  the pause menu's System page): English, the default whatever the machine's own, and every language
  a translation has been added for (`TranslationServer.get_loaded_locales()`), each listed by its
  own name; none is added yet.
- **Left as it is, on purpose**: the glossary finds its keywords by their English names (the code
  is written in English).

## 18. Art, sound and feel

- **`assets/shaders/night_sky.gdshader`** is the 3D sky, **painted as a living watercolour of a
  fantastical night** (Roberto, October 2026: "a living watercolor painting", predominantly deep
  purplish-black, after astronomical photographs, blue and violet nebulae and an illustrated
  watercolour sky; then, on the first pass, "too granular" and "the black and the colourful
  nebulae contrast too much"). Its functions live in `night_sky.gdshaderinc`, shared with the
  water that reflects it. Layer by layer:
  - **the night** (`sky_ground()`): the gradient from a purple rim to the zenith, laid as a first
    wash of its own, broad and faint, wandering between the washes' deep blue and violet
    (`wash_veil`), so the dark between nebulae is a tinted night and never a bare black;
  - **the washes** (`sky_washes()`): smoke of simplex noise warped twice through itself, as the
    title's horizon meld is, gathered along the milky band (`band_*`) and scattered more thinly
    over the rest (`wash_cover`); mostly soft-edged (wet-in-wet) and crisp in places, with a dark
    rim where pigment pooled as it dried; each wash's colour bleeding out into the night round it;
    the colour wandering by cloud and within it from `wash_deep` through `wash_violet` to
    `wash_rose`, with pale blooms (`wash_pale`), a warm core along the band (`band_tint`) and a
    lane of dark dust through it (`wash_dust`); a little granulation, and the paper's tooth over
    everything (`wash_grain`, `sky_paper()`, fading where it would be finer than a pixel). Where
    no wash can be (a cheap three-octave field says so) the costly warps are skipped;
  - **the stars** (`sky_stars_painted()`): two fields on 3D cells of the view direction, each
    star its own size and colour (blue-white, white, warm, rose, cyan; `star_hue`), a few large
    and soft as flecks of paint (`star_flecks`); **a few bright stars with four delicate rays**
    as long as they are bright, the brightest bursting with eight (`sky_bright_stars()`,
    `bright_*`), glinting slowly and slightly (`bright_glint`), never blinking; and any stars
    named one by one (`named_stars`, `named_count`: a direction and a brightness each, lit as the
    field's are by `sky_star_at()`; the title names the stars of the Dreamer's constellation, and
    the world none);
  - **the moons** where the Moon light shines from (`LIGHT0_DIRECTION`; the Fill is kept out of
    the sky, `sky_mode` light only): **twin crescent moons facing each other, `)(`** (Roberto,
    October 2026), side by side `moon_apart` apart across the light's way, each a mottled disc
    less a smaller one (`hollow` of its size) shifted `crescent` of its size away from the other
    (`sky_moons()`), so their lit limbs face and their horns reach round like a C's. **They are
    crescents and nothing more**: no dark part of a disc stands behind either, so the sky and its
    stars show between a moon's horns (they are the story's Gods, not bodies the sun lights).
    They are bright enough to bloom, with one soft halo round them both (`halo_size`), and the one
    Moon light shines from between them.

  **It moves as a painting would, slowly**: the washes drift and turn over, each layer its own
  way, on the global `sky_clock` (advanced once a frame by `GameEnvironment.turn_sky_clock()`,
  from the world's environment or the title's set, and held while the interface is held still),
  never on `TIME`, which wraps every hour and would have the engine bake the sky's radiance map
  anew every frame; that map is drawn with three octaves and no stars or grain. The stars, all
  but the named ones, can turn about a pole (`spin_pole`, `spin_rate`: the title's turn, slowly,
  wheeling past the constellation that stays; the world's stand); the washes stay where they are
  drawn, drifting in place, and a page can gather them round a direction (`wash_focus`,
  `wash_focus_weight`: the title draws its own to the left).
  Below the horizon it fades to a sand tint. `world/night.tscn` holds the one `WorldEnvironment`
  that uses it, the world's; neither fog touches the sky
  (`fog_sky_affect` 0, `volumetric_fog_sky_affect` 0.2: at Ultra the moonlit haze turned the
  night blue, while Low, with none, showed it purple), so the stars stay sharp and every tier
  shows one sky. `tests/look.sh sky` shoots it alone (`SHOT_LIST` of `name@yaw,pitch` or
  `@moon`, `SHOT_DRIFT` for frames apart in time). Inside a wash it costs about three times the
  old sky's noise, and about as much outside one. The engine's half-resolution pass was tried
  for the washes and gave back a white sky on 4.7.
- **`assets/shaders/smoke.gdshaderinc`** is the game's painted smoke, the one visual language for
  its supernatural and its melds (Roberto, October 2026: he liked the title's smoke and asked
  where else it belongs, applied only where it meaningfully improves the game). What makes it
  read as painted: noise warped twice through itself, so it curls and folds; one field through a
  `smoothstep` whose breadth follows a finer noise, so its edges are soft in places and crisp in
  others; grain down to a few pixels and no finer; motion on a clock of the caller's, never
  `TIME`. It stands in three places: **the title's horizon meld** (`horizon_flair.gdshader`),
  **the sky's washes** (`night_sky.gdshaderinc`, the same recipe in three dimensions) and **the
  mist a body goes to** (`world/effects/mist_puff.gdshader`; Roberto, November 2026: a fallen
  foe goes in mist, as whoever leaves for the Tower does; a placeholder for his own effect, see
  Mist below). The smoke that rose off every Nightmare was taken out in November 2026 (Roberto:
  the weird smoke coming out of enemies), with its shader and material. Weighed and left out:
  the screen's fades (he asked for a plain fade to black), surfaces of the interface (soft
  gradients over surfaces were refused), and the spells' placeholders (their looks are his to
  draw; the include is there when he wants smoke in them).
- **`assets/shaders/ground.gdshader`** draws the ground from its colour map (§15a), with its
  material in `world/terrain/surface.tres`. Heightmap normals, lighting, footprints, wetness
  and swash remain; the old procedural sand/rock/soil/ripple recolouring has been removed.
- **The rock** is a reusable material for mesh boulders and enemy disguises — from
  `assets/shaders/rock.gdshaderinc`: dark, violet-grey stone in patches of a redder and a paler
  one (and in the forest a pale limestone, `pale_colour()`; the ground's rock turns pale with the
  region, a mesh by its `pale` uniform), laid on all three planes blended by the facing
  (triplanar), so a cliff never streaks.
  It is split into **blocks** by joints running up and down on a sheer face, as rock cracks into
  columns, each block tilted its own way so a face catches the light in planes; **only one joint in
  eight opens into a dark crack** (`rock_open_joints`), its width wandering. A paler cap sits where
  it faces the sky with a little lichen on it, darker varnish streaks down the sheer faces, and
  knuckles, chips and a fine **grit** (`rock_grit_detail()`, two sizes in facing and tone) cover it
  all. Every detail fades out where it would be finer than a pixel. **Nothing runs level across a
  face**: strata and bedding steps read as stripes at this distance, and drawing every joint as a
  crack read as paving, the way a Voronoi net of foam read as ice. The meshes (`rock.gdshader`)
  carry less of the joints' tilt (`facet_share`), their own faces being the planes, and the
  scan's own normal map on top (`surface_normal`). Roberto's mountain meshes may bring their own
  textures or wear this stone laid on in the world.
- **The Amalfi look of the mountains, the coast and the forest** (all placeholder, CC0:
  `assets/models/nature/SOURCE.md`; the research behind it in TERRAIN.md). The mountains are
  scrub-covered limestone: stone pines and cypresses over grey,
  weathered rock showing through; the coast stands on the same rock. The forest is a classical
  Mediterranean wood from Quaternius's Stylized Nature MegaKit tinted by kind — holm oaks, stone
  pines with umbrella crowns, tall dark cypresses, twisted olives, maquis and grey rosemary — over
  the blended grass. Small shrubs, flowers, mushrooms, roots and fallen wood are removed from
  this initial overworld; the kit's ferns and broad-leaved plants remain unused.
  Leaves are tinted by kind, whatever the kit's textures say; bark is washed half grey, so no
  trunk reads red under the moon. **The leaf and flower sheets keep their coverage at a
  distance** (Godot 4.8's `mipmaps/preserve_alpha_test_coverage` on their imports, at the 0.5
  `cut` the foliage shader uses): a box-filtered mip averages a leaf's edge into half-clear
  texels that the cut then drops, so the common tree's crown passed 23% of its texels whole and
  6% at its seventh mip, thinning to sticks as it drew away; it now keeps about a quarter at
  every mip. Beaches outside the desert are pale pebbles, small and close.
- **Prints in the sand** (`SandMarks`, `world/terrain/sand_marks.gd`, after Journey's detail map).
  A `ScrollingField` 48 m across in 1024² cells follows the leader,
  and every foot on it presses it — a person's, and a mount's, a companion's or a
  shape's: `Avatar.feet()` reads the heel and toe bones of the humanoid skeleton, `Creature.feet()`
  the four feet of the animal kit's rigs (`FF.L`, `FF.R`, `FFB.L`, `FFB.R`). **A foot comes down**
  (`_came_down()`) when it has lifted over the ground under it and comes back within a few
  centimetres of it — measured against the ground itself, not the body (which bobs as it runs),
  by the lowest point of the foot (a runner lands on the ball of it, the heel never under 13 cm),
  and by height alone, since feet slide a little in their stride whenever a clip is stretched to
  how fast its body is carried (a sprint, a mount catching up), which a test of a still foot both
  missed and stamped twice. A person prints only while they walk or run (`Avatar.motion`: no
  prints in a dash, a slide or the air), an oval dent the shape of a foot pointing the way it does
  (the way they face when the foot stands too steep to say); a beast a round print the size and
  depth its `Beast` gives (`print_size`, `print_depth`: a horse's hoof, a lion's paw, a stag's
  slot, placeholders), pointing the way it faces. On a floor over the ground nothing comes down on
  the sand. **Prints that overlap merge** into one hollow: the deeper dent wins where they meet,
  and a rim is heaped only where the sand is not already pressed, never inside another print,
  which used to leave a stamp of rims inside the dents where the party walked in each other's
  steps. Each print, with the sand it pushed aside heaped in a low
  rim, kicks up sand fanned forward the way the foot pointed, by manual particle emission: a
  faint puff of dust (`Puffs`) and a spray of grains (`Grains`) that arc up, fall back under
  gravity and come to rest on the sand round the print (a heightfield collider following the
  camera), then fade. So prints follow the animations — walking, running, lunging in a fight — not
  a timer. They fill back in over about twelve seconds (`FADE`). The rim is kept narrow and the
  hollow barely darker than the sand round it: a print reads by its shape and its light, not as a
  dark stamp. **The sand caves**: the ground's shader
  reads the prints (`marks_at()` in `assets/shaders/ground.gdshader`; the field itself is stamped
  by `assets/shaders/sand_marks.glsl`), tilts its facing by their slope (`mark_depth`), shades
  the hollow and lightens the rim (`mark_hollow`), darkens what was trodden a little
  (`mark_darken`) and shows a wet print wet (`mark_wet`), so a print reads by its shape and its
  light rather than as a dark shape laid over the sand.
  **A step kicks up a little sand from the ground itself**
  (`_kick()`), **in the ground's own colour**: `Terrain.dust_at()` reads the ground map coarsely
  the way the sand's shader does (region, the life's bands, rock and damp, no noise) in the
  colours that shader is authored with (read from its code, since the headless renderer the
  probes run on cannot be asked for a uniform's default), as a share of the white sand's, and the
  particles keep the colour they are emitted with (`particle_flag_preserve_color`, Godot 4.8), so
  the sands still kick up white while a forest floor kicks up its green and soil its dark: a few
  grains skidding low the way the foot pointed, and a soft, faint puff that hangs low and fades; the
  first cut flung it from the heel's height up to 1.6 m/s, which Roberto
  found far too high.
- **The light.** The moon (`light_energy` 1.4, a cool silver-blue) stands 35° up, so shadows fall
  away from it, dune slip faces go dark and the windward backs bright. A faint violet **Fill**
  (0.4, no shadows, kept out of the sky) comes from the opposite side, and the fog is **depth fog**
  from 60 m to 4 km with a touch of aerial perspective and moon scatter, a cool blue, thickening
  to 0.6 at most, so it hazes the far shore and the sea toward the horizon but **never covers
  anything**: from the Tower's roof the whole world is seen, the way Elden Ring keeps its distant
  land, every rock and tree of it standing out (Roberto, October 2026; before, the fog stood whole
  at 320 m, a dark wall nothing showed past). The cameras draw 16 km out (`far`), and the sea's
  sheet runs past that (`WaterBody.REACH`, 20 km), so no edge shows under the horizon; the probe
  checks the far corner of the map is never hazed past half. **A night with colour in it, not a dark
  one** (Roberto: permanent night, colours showing, less contrast; then, a little less light,
  after the Amalfi Coast at night — a cool blue-grey world, muted but not grey): the ambient is a
  cool blue at 0.9, the exposure 0.4, the contrast 1.0 and the saturation 1.15, and ambient
  occlusion is off by default. **Ethereal** (Roberto, after the old Arthurian films): the bloom
  gathers the brightest light into wide soft halos (screen blend over five levels from a
  threshold of 0.8), a faint **volumetric fog** (0.006, scattering forward, lit by the moon only)
  hangs moonlight in the air between the trees, the moon blooms in the sky, fireflies glow over the
  green (§15), and the party's armour shines. **The moon's shadows are
  kept steady**: they reach 60 m, their cascades blend into one another, they are blurred (1.5) and
  filtered at the medium soft quality (project setting), with a normal bias of 3; at 100 m and the
  low camera, the dunes shadowing themselves at a grazing moon drew stripes and saw-toothed crests
  that crawled as the camera moved. **Past them the shadows are baked** (Roberto, October 2026:
  "bake the lighting and shadows… only rendering when the characters move"): the night is
  permanent and the moon never moves, so what stands still casts the same shadow forever.
  `MoonShade` (`world/terrain/moon_shade.gd`) sweeps across the map away from the moon a line of
  cells at a time, carrying the height of the shadow's top surface (each cell takes the higher of
  what stands on it and the surface coming from the cell toward the moon, lowered by the moon's
  rise over the distance), and writes how much moonlight reaches the ground, a cell every 2 m
  for the world's map, softened over `PENUMBRA` (1.5 m), into
  `world/terrain/maps/moon_shade.png` (701 × 1201). What
  stands on the ground in this bake is the terrain itself and the Tower (its wall up to its
  parapet);
  `world/terrain/bake_moon_shade.tscn` runs it, a scene rather than a bare script so the world's
  own scripts compile against the game's autoloads. Run it after the plain maker. The blocks
  of the placeholder world cast no shade into it (only real shadows, near the eye). The Terrain
  hands it to every shader (`moon_shade`,
  `moon_shade_area`; `Terrain.moon_shade_area()`), and the ground's and the rock's light() fold it
  into the moon's light alone (`moon_shade.gdshaderinc`, `with_moon_shade()`: the directional
  light coming from `moon_way`) past the reach of the shadows drawn every frame
  (`moon_shade_from`, from three quarters to all of the moon's shadow distance, which
  GameEnvironment sets with the shadow option, from the start with shadows off), so near the eye a
  rock casts its own true shadow rather than the bake's rounded one. Only the ground's finest
  patches (to `Terrain.CAST_LEVEL`, everything within the shadows' reach) are drawn into the
  moon's shadow maps; the rest are the far patches (a MultiMesh of their own that casts no
  shadow), shaded by the bake alone. The Tower's shadow now
  lies 200 m across the desert; at High on the M4 the frame
  time measured the same either way (about 26 ms), since the shadow maps reach only 60 m. Plants
  keep their engine lighting and so take no baked shade: a tree in a far valley's shadow stays
  moonlit.
- **The brushwork** (`assets/shaders/paint.gdshaderinc`) — **shelved, off by default**: Roberto
  found the plain, grainy sand looked better, and the painterly sand is to be come back to later.
  It is switched by the `brushwork` shader global (0 in `project.godot`), which the Brushwork look
  toggle sets (off unless chosen); at 0 every surface is exactly as it was before it. What stands
  is the last of several tries: the dunes keep their own shape, and their sand carries a brush's
  bristle marks, as if the god of the land had swept them into shape (`brush_marks()`): sweeps
  some metres long and wide laid along each dune's contours (the wind's ripples on the
  flat), one to a cell of a grid, overlapping and softly taking over from one another; in each,
  fine grooves a set distance apart gathered in bundles, wandering, fading toward its ends and
  breaking up where the brush ran dry (`bristle_groove()`), drawn only by the light and read through
  the footprints, so feet press into them. With
  it the light falls in soft painted values (`brush_light()`), shadow edges go ragged
  (`brush_shadow()`), the ground map is read through a warp (`brush_warp()`), and the ripples step
  back; it cost about 2.4 ms a frame. Since the Gaea surface (§15a) the ground's shader no
  longer includes it: only the rock's light still reads it (`rock.gdshader`).
  **Tried and dropped**, worth not
  repeating: thin strokes and raised impasto strokes painted a metre across (they read as tiles),
  the desert's shape laid in giant impasto strokes in the heightmap (it stopped reading as dunes),
  and dashed strokes along the contours. The Kuwahara filter before them smeared the picture at
  half size (full size cost 4.8 ms a frame); all of it is in the git history.
- **The painted rim.** Every body wears its own copy of `characters/rim.tres`
  (`assets/shaders/rim.gdshader`), carrying the body's wet pass as its next pass (§15a), as its
  `material_overlay`: an additive band along part of the silhouette with a hard edge, only where the
  key light falls strongly and only out of shadow — a bright line painted on the edge opposite the
  shadow. **Only a directional light bright enough to be the key casts it** (`key_from`), in the
  light's colour but not its strength: cast by every light, the faint fill from the far side drew a
  second rim and the pair wrapped the whole silhouette, and scaled by the moon's energy it bloomed
  into a glassy outline.
  `Avatar.set_alpha()` fades it with its body through an instance uniform, and the wet pass through
  its own copy's `fade`, so the authored materials are never written to.
- **What a frame costs on the PC** (an RTX 5060 Laptop on its charger, Godot 4.8 beta 1,
  Direct3D 12, a 1920 × 1080 window, vsync off, medians of 300 frames by `tests/look.sh
  bench`, November 2026, after the field's fix in §15a):

  | View | Low | Medium | High | Ultra |
  | --- | --- | --- | --- | --- |
  | By the Tower | 3.0 ms | 3.2 ms | 3.7 ms | 6.0 ms |
  | Open sand | 3.0 ms | 3.1 ms | 4.1 ms | 6.0 ms |
  | The forest | 3.0 ms | 4.0 ms | 5.4 ms | 7.2 ms |

  The card's own share is 1.3 to 6.7 ms of each and the processor's drawing about 1 ms: 190
  to 370 objects in as many draw calls, 1.3 to 2.1 million triangles. Ultra runs at about 140
  frames a second in the forest, so there is room over it for a tier that asks more of this
  card. Before the fix every one of these was 25 to 34 ms whatever the tier. Vulkan drew the
  same views about 17% faster than Direct3D 12 while the processor was the limit; it has not
  been compared again since. The numbers below are the Mac's, from before.
- **What a frame costs.** At the default window on a Retina Mac (2560 × 1440, the 3D drawn at
  1920 × 1080 and upscaled), medians with every look on, the party on mannequins and vsync off:
  about 9.9 ms a frame on open dunes, 10.4 on the riverbank and at a formation, 10.9 by the
  oasis, 11.0 at home among the Tower's grass (0.7 ms of it the grass), 14.1 on the coast with
  the surf and the seagrass. A full meadow cost 1.1–2.3 ms where it filled the view, once the
  clump noise was two noises rather than a Voronoi of nine cells a vertex. With vsync on a 60 Hz
  screen that is a steady 16.7 ms; a 120 Hz screen allows 8.3 ms, which the game does not yet make.
  SSR and SSIL are off: at this
  angle, on matte sand, they cost more than they showed (they are the Ultra tier's now, opt-in: §3,
  Settings). Those numbers were taken with the old
  high camera; the continent's regions under the low one are measured in §15a.
- **Atmosphere.** The vignette is the environment's (§4); the dust motes that drifted round the
  leader were taken out with the blown sand. Glow is now crossed on purpose by relics (emission
  2.5), every body's hit
  flash (`Avatar.flash()` lights the emission too) and the tower's plinths (0.4).
- **Palette.** The interface's own colours are `Palette` (§17); the world's are these. Deep sky
  `(0.02, 0.01, 0.04)`, near-white sand `(0.92, 0.91, 0.92)` shading to
  `(0.84, 0.83, 0.85)`, a cool moon `(0.94, 0.95, 1.0)` and a violet fill `(0.62, 0.56, 0.86)` over
  a
  pale violet ambient `(0.72, 0.72, 0.86)`, a light violet-grey rock `(0.64, 0.60, 0.68)`, purple
  water. The mountains' earth is a light grey,
  the forest's leaves and floor bright greens, its rock and cliffs a pale, faintly
  warm limestone; the white desert stays the whitest thing on the map.
- **Models.** Every body — the PlayerBody, followers, every foe of a band, NPCs, residents, the
  dialogue's sitters and the body a face is drawn from (`PortraitStudio`, §17) — is an `Avatar`
  (`characters/avatar.tscn`), **the one seam Roberto's rigged
  models plug into**. `dress(character)` wears the Character's own `model` once they have one,
  otherwise a Mixamo mannequin by `gender`: **X Bot** for women, **Y Bot** for men, X Bot standing
  in
  until `ybot.fbx` is downloaded (`assets/models/mixamo/SOURCE.md`). **Nightmares wear the
  mannequin too, in black** (`dress_nightmare()`, `shadowed`, `SHADOW` with `SHADOW_HUE` of their
  own colour so they stay told apart), sized by their stature and playing the same clips, until
  they have models of their own (`Nightmare.model`). **A mannequin is dressed as a knight of the old
  Arthurian films**: its plates polished steel washed with its Character's colour
  (`Character.tint()`)
  (`STEEL`, `STEEL_TINT`, metallic 0.85 at roughness 0.36), catching the moon and blooming, its
  joints that colour darkened to leather; a Character's own model keeps its colours.
  **Every model shares one skeleton and one set of clips.** Models import through
  `mixamo_bones.tres` onto Godot's humanoid profile (`retarget/bone_map`), which renames the
  skeleton GeneralSkeleton and its bones to the profile's names, so a clip addresses
  `%GeneralSkeleton:Hips` and plays on any humanoid. The shared library is X Bot's own clips plus
  every clip of Quaternius's two **Universal Animation Libraries** (`assets/models/moves/`, CC0,
  retargeted the same way through their own bone maps), and one from every file in
  `assets/models/mixamo/moves/`, under the file's name, overriding the rest; every model asks it
  first, by the game's names (`Avatar.CLIPS` maps them to the libraries'). The avatar measures
  how fast its body is drawn moving and blends `idle`, `walk` and `run` to match (the step matched
  to the pace), so nothing that moves a body has to know; **how it moves** it is told
  (`set_motion()`): in the air it plays the jump's take-off (`leap()`) and loop and the landing,
  dashing the dash's burst (`dash`, Quaternius's shield dash at `DASH_RATE`, cutting through
  whatever else was playing), running flat out the `sprint`, sliding the slide's start, loop and
  exit, swimming a stroke or treading water — **never sunk so far that its shoulders go under**:
  the walker tells it where the surface stands (`surface`) and `_deepest_sink()` measures the
  upper arms on the posed skeleton each frame, keeping them `SHOULDER_CLEAR` over the water (the
  authored sinks left only the top of a head out) — and a landing or a slide's end is cut short
  once it walks on; walking a steep slope it **leans** (`LeanModifier`,
  `characters/lean_modifier.gd`, a `SkeletonModifier3D` bending the Spine and Chest after the
  clip) forward into a climb and back against a descent, its steps slowed by the walker; its head
  **turns toward what matters close by** (`GazeModifier`, `characters/gaze_modifier.gd`, turning
  the Neck and the Head after the clip, 70° at most to either side and 30° up or down, easing
  there and back; `look_toward()`): in the world every `Walker` glances every quarter second at
  the nearest thing of interest within 10 m (`Avatar.INTERESTS`: the foes of a band, relics,
  NPCs, each with its `gaze_point()`); standing still it may **rest** in a looping pose for a
  lingering party (`rest()`, `RESTING`: `wait` with the arms folded, `squat`, `guard`, `shield`,
  `poise` (a crouch, the library's sword block; its mid-air ninja idle floated the body),
  `channel`, `lantern`, `torch`, `kneel` or `aim`, a hand held out).
  Conversations use `agree` and `headShake`. **What a body does on the move plays on its upper
  body alone** (`play_action()`, through `ActionModifier`, `characters/action_modifier.gd`),
  over the clip its legs keep: the sword's swings (`combo_1` to `combo_3`, `lunge`,
  `run_attack`, `slide_attack`, `jump_attack`; bare-handed, `punch_jab`, `punch_cross` and
  `punch_hook`), `cast` for a spell, `hit` for a blow taken and `strike` for a foe's blows, all
  from the library and all placeholders. A fall plays `fall` (`topple()`), and a body that goes
  to mist fades under its puff (`vanish()`, Mist below). `set_tint()`, `set_alpha()` and
  `flash()` carry onto the model.
- **Foes in a fight.** A band's foes are bodies in the world like any other (§15), the mannequin
  in black, and nothing is laid on the ground for them: no plate, ring or mark. What a fight
  shows of them is the HUD's (§17): a bar over each foe that fights, a boss band's Life at the
  foot of the screen, the party's rows reading a blow in white. A foe winding a blow up flashes
  a warning red as it swings (`Foe.show_strike()`).
- **Feel.** A blow that lands flashes the struck body white (`Avatar.flash()`) and is heard:
  `hit`, and `fell` for the blow that fells (the sounds the battle played, kept). A swing that
  strikes holds time for a moment (`HitStop`, `world/damage/hit_stop.gd`, off with the Hit Stop
  setting), and a blow on the leader shakes the camera (`WorldCamera.jolt()`, carried over from
  the battle's camera, off with the Screen Shake setting). Whoever is struck reels away from
  where the blow came from.
- **Effects** (`world/effects/`, `assets/shaders/effects/`; the `[Effects]` branch, November
  2026; the research behind them in `documents/EFFECTS.md`). An `Effect` is a scene of a few
  simple layers in agreement, given one clock and one set of colours and gone when it is
  over: meshes with pictures sliding over them (`EffectLayer`), particles, a `Trail3D`, a
  light (`EffectLight`). **The mesh carries the shape and what slides over it the motion.**
  - **Lives.** One that is over by itself lasts its `time` and frees itself; one that is
    `sustained` (a bolt in flight, a field) stays until `stop()`, then is eaten away over its
    `fade` while its particles live out. What changes as it runs is numbers on each layer's
    node, read in the inspector: when it comes in, how it grows, how far it is eaten
    (`from_gone` to `to_gone`), how it turns. `Effect.spawn()` sets one off in the world.
  - **Three tones, never a colour of its own.** A layer's shader works out a heat from 0 to 1
    and reads it through the effect's tones (`Effect.tint()`: `core`, `body`, `shade`, and
    `light` for its lights), handed to every drawn part as instance uniforms, so one scene is
    gold for Rún and blue for lightning with no material copied. The tones are laid as a
    painter lays a light (`effect_tone()`): the contrast tone at the rim, the body over most
    of it, the core only where it is hottest, and only the core raised past white.
  - **It is laid over, not added** (`blend_premul_alpha`; each material's `cover` is how much
    of the background its body hides). Light added to the white sand cannot be seen, and the
    night's tonemapper turns any bright colour pale, so an effect is carried by a saturated
    body at moderate brightness against a darker rim, with white kept for small hot spots.
  - **`effect_lift`** (a shader global, `GameEnvironment`): what an unlit colour is raised by
    to show as painted, one over the environment's exposure. Without it a colour written as
    it should look came out darker than the sand the moon lights.
  - **The shaders**, all reading `effect.gdshaderinc`: `effect_surface` (a mesh layer: a main
    picture sliding, bent by a second, masked at the mesh's ends, eaten from where it is
    thinnest, cooling to its contrast tone as it dies; `polar` reads a square as a ring,
    `turned` runs the sheet's streaks up the mesh), `effect_sprite` (a square facing the eye,
    what a particle wears, eaten over the particle's life; `along` makes it a streak laid
    along its velocity) and `effect_ribbon` (a `Trail3D`'s ribbon, whose own colour stops at
    1). Their clock is the layer's `age`, never `TIME`: an effect holds when the game holds
    and slows when a blow holds time.
  - **Generated, as the skin is.** `texture_maker.gd` bakes two sheets of four grey pictures
    each, one a channel (`assets/textures/effects/noise.png`: clouds, cells, streaks and the
    game's painted smoke, tiling; `shapes.png`: a soft dot, a brush's dab, a four-pointed
    star, a ring), and `mesh_maker.gd` the meshes effects are laid on (`band`, `arc`, `dome`,
    `orb`, `cone`, `helix`, each unwrapped so U runs the way its picture travels). Run either
    with `--script` after changing it, then import. Both are placeholders Roberto's own
    painted sheets and Blender meshes replace file for file.
  - **Nothing is made ready in the middle of play.** `EffectWarmup` stands one hidden, still
    copy of every effect in the world from the first frame (the looks of the set, each
    element's flourish, the library), so the shaders are ready before the first spell.
  - **The library** (`world/effects/library/`), what is not a spell's: `slash`, the arc of a
    swing; `hit`, a blow landing; `dust`, a hard landing; `leap`, a jump in the air. Each is
    listed in `EffectWarmup.LIBRARY`. Their colours are an `Effect`'s own until someone
    tints one: a pale steel with an indigo rim, which is what shows on the sand.
  - **A swing shows its arc, and a blow where it landed** (`ActionAttack`): as the blow
    opens, `slash.tscn` is set off before the walker and carried with them, as far out as
    the blow reaches and lying as the move has it (`AttackMove.slash_roll`, degrees tipped
    over from the level, and `slash_flip` for a swing the other way); a blow that lands sets
    `hit.tscn` off on what it struck, its sparks thrown the way the swing went. Bare hands
    show no arc. **The rolls and flips on the nine moves are guesses of mine at the
    placeholder clips**, set on the moves' files, to follow the clips once they are Roberto's.
    A foe's blow shows neither yet.
  - **Traps met.** A soft fade against what is behind (`soft`) hides a layer lying on the
    ground whole: ground marks have none, and stand a little nearer the eye (`nearer`).
    Polar lookups need a sheet without mipmaps, or a seam is drawn where the turn wraps.
    `Trail3D` in 4.8 beta 1 extends `Line3D`, not the `LineBase3D` the online manual names.
- **Mist.** A body that leaves the world goes in mist (Roberto, November 2026).
  `Avatar.vanish()` fades the body over a time while a `MistPuff`
  (`world/effects/mist_puff.tscn`) rises from where it stands: three wisps of the painted smoke,
  each a quad facing the eye, rising, spreading and thinning on the puff's own clock, in the
  body's colour paled. The puff is the world's and not the body's, so it outlasts it. **A fallen
  foe topples, lies a moment and goes in mist** (`Foe.FALL_TIME`, `Foe.LIE`, `Foe.STAY`), and its
  pack is freed only after its last foe has gone: the pack used to be freed with the blow that
  felled it, taking that foe with it at once. Whoever leaves for the Tower goes the same way: a
  recruit sent there, from where they stood (`Npc.leave_in_mist()`), and a companion who gives
  up their place, from where they walk (`NpcHost.sent_home`). The puff, its numbers and its
  look are placeholders for Roberto's own effect.
- **Sound.** Music and ambience crossfade rather than cut, a bed runs under each place, and every
  walker lays down footfalls matched to the ground it rays under itself. **Aggro sets the music**
  (Roberto, November 2026): the battle's track plays while anything is after the party out in
  the world, and the place's own comes back once nothing has been for a moment (`AggroWatch`,
  `world/aggro_watch.gd`, its `grace`). **The forest's bed** is a
  57 s loop of wind in the leaves and a chorus of crickets (a CC0 recording laid twice at two
  rates), with no birds: the old 12 s bed's birds chirped on the same beats every loop, and birds
  at night read wrong. Over it **`NightCalls`** (`world/night_calls.gd`) makes the night's creatures
  call now and then (every 6 to 20 s) from a spot of their own 16 to 44 m off and up in the trees —
  scops owls and tawny owls in the forest, scops owls in the mountains, nothing over the sands —
  so the night never repeats the way a loop does; frogs croak at the water (§15). The sea is heard
  from its breakers (§15a). All of it is placeholder audio behind a finished plumbing; see the
  AudioManager above and `assets/audio/SOURCE.md`.

---

## 19. Input

| Action | Keyboard | Controller | Used by |
| --- | --- | --- | --- |
| `move_up/down/left/right` | W A S D, arrows | Left stick | Walking |
| `interact` | E | Y (Triangle) | Doors, stations, residents, NPCs (a recruit met in the world among them), lingering companions, dialogue — moved to Triangle for the jump, as Elden Ring has it |
| `mount` | H | X (Square) | Summon or dismiss spectral horses for the entire overworld party |
| `feature` | F | X (Square) | Change the leader's shape when their skills give one (`PlayerBody.change_way()`); on a controller it shares Square with `mount`, which answers first wherever the horses are called |
| `jump` | Space | A (Cross) | Jump; the party jumps a beat after |
| `jump` (again) | Space | A (Cross) | In the air: held at a ledge within reach it climbs onto it, free; pressed, it kicks off a wall beside the leader, free, or else jumps once more, as high as the first, for a charge of Energy; held on, with the skills for it, it flies (for Energy) or falls slowly |
| `dash` | Shift | B (Circle) | A tap dashes for a charge of stamina (once in mid-air too); held, it runs half again as fast — or, with Accessibility's `keep_running`, runs on from a dash until the leader stops walking. The party follows. Bindings saved as `slide` are read as `dash` |
| `attack` | Left mouse | R1 | The Base Attack, made on the move: the combo's next swing, or a swing of its own out of a run, a dash, a slide and the air, each a step of the combo; pressed again in a swing's recovery it chains the next; held through a swing, with the skill for it, it ends the combo on a heavy swing |
| `spell_left` / `spell_up` / `spell_right` / `spell_down` | 1 / 2 / 3 / 4 | D-pad Left / Up / Right / Down | Cast the spell set in that slot (§13a); the keys run as the pad lays them, Roberto's order (November 2026) |
| `lock` | Q, middle mouse | R3 | Locks on the foe nearest the middle of the screen, or lets it go; while locked, a flick of the mouse or the right stick moves the lock |
| `crouch` | Ctrl | L3 | Held, crouches; on the move down a slope or a stair, in a dash, out of a climb or just after either, it slides instead, free, for as long as it is held and has speed; pressed in the air, with the skill for it, it dives at the ground for a charge |
| `select` | Left mouse, E | A (Cross) | Taking a menu entry or a button |
| `cancel` | Backspace, Q | B (Circle) | Back out of a list, a page or a panel |
| `feature` | F | Square | In the menus: the Party page's cards and story; the Map's marker mode; the panel a pause page may leave out (its centre, or the Skills page's list); Delete on a save |
| `map_whole` / `map_clear` | R / X | Triangle / L3 | The Map: the whole sheet again; every pin lifted. The Skills page: the whole tree again (`map_whole`) |
| `map` | M | Share, touchpad | Opens the Map from anywhere, and closes it |
| `quick_save` / `quick_load` | F5 / F9 | — | A quick save of the journey, or loading its newest; a controller saves on the Saves page instead |
| `pause` | Escape | Start | The pause menu: the overlay, and closing it all from a page |
| `tab_left` / `tab_right` | Page Up / Page Down | L2 / R2 | Turn the Inventory's pockets (left and right do too, while no item is picked); zoom the Map and the tree of skills. The pause pages no longer turn: they are chosen on the overlay |
| `focus_left` / `focus_right` | Z / C | L1 / R1 | Turn the Inventory's reel of Characters, and the tabs of the System page and the settings panel from anywhere on them; on a keyboard the hints name the tab row instead, reached by stepping up |
| `turn_left` / `turn_right`, `tilt_up` / `tilt_down` | — (the mouse turns and tilts the camera) | Right stick | Turn and tilt the exploration camera, both scaled by `Settings.camera_sensitivity` (the Controls page's slider) and flipped by Accessibility's `invert_turn` / `invert_tilt` (`Settings.look_sign()`) |
| `ui_accept` / `ui_cancel` | **E** and Enter / Space · **Q** and Escape | A / B | Godot's own focus actions, extended so E takes and Q backs out in every menu |
| `ui_left` / `ui_right` / `ui_up` / `ui_down` | **A D W S** and the arrows | Left stick, D-pad | Godot's own focus actions, extended with WASD so every menu walks on them (Roberto, September 2026) |

The battle's own actions (its four slot keys, its cancel and confirm, Empower and Defend) went
with the fight of turns, and with them the one menu that held no focus and had keys of its own:
there is one way of walking a menu now.

The built-in `ui_*` actions keep Godot's own defaults (the D-pad and the left stick move focus, A
accepts, B cancels), so **every menu is walkable with a controller**: buttons take focus
(`focus_mode`), each list grabs focus when it opens — a pause page when it is shown, a panel when
it opens. **A key may stand on one action out in the world and on another in the menus** (Q locks
on a foe and backs out of a page, E interacts and takes, R1 swings and turns a row of tabs):
`Settings.USED_IN` says where each action is used, and two actions on one key are in conflict
only when they are used in the same place, where one press would mean two things
(`Settings.overlap_of()`). Rebinding a key never touches what an action answers to on a
controller (`Settings._bind()`). **A stick or a trigger is read once a push**
(`Settings.fresh_press()`): a key or a button going down, or a stick or a trigger pushed past half
way after it was let go — a trigger or a stick reports a run of values as it moves, each of them
"pressed" past the dead zone, and read raw a stick stepped the tree of skills once an event
rather than once a push. **No menu loses the focus to its own rebuilding**
(`interface/focus_keeper.gd`, watching the pause menu, the settings window, every panel, the title's
menus and the dialogue): pressing a button that rebuilds its list frees the
button in focus, and the keeper hands the focus to whatever now stands where it was, by the path
of child indices it noted, or to the nearest focusable control above it.

Every action in `Settings.BINDABLE` is rebindable in Settings (the Map's two keys and the
camera's stick are not among them); nothing reads a keycode directly. The exploration
camera takes the mouse (captured, its pointer hidden, while the party walks) and the right stick.
**There is no pause button**: the pause action (Escape, Start) opens the menu's overlay, which
shows the pointer again; the game pauses only once a page is open (§17).

**A controller coming loose pauses the game** (`Input.joy_connection_changed`, heard by the pause
menu), as a console requires, so a flat battery never leaves the party walking into a pack alone;
plugging it back in leaves the menu for the player to close. **A controller never drives the game
while its window is out of focus** (`input_devices/joypads/ignore_joypad_on_unfocused_application`):
without it, a pad reaches every window on the system, the editor included.

**A look's window hears nobody** (§22): a windowed test run swallows every key, button and
stick that reaches it, so a picture is never spoilt by whoever is at the Mac.

---

## 20. Placeholder tuning

Every number here exists to be overwritten. Every name, text and number of the skills, the
spells' rules, the foes, the boss, the recruits' spots and the mist is a placeholder of mine for
Roberto to rewrite.

| Value | Placeholder |
| --- | --- |
| Bodies | A rider a quarter faster in the world and jumping a quarter higher; spectral travel horses 2.25× faster, coming round at 2 rad/s, gathering pace at 12 m/s² and giving it up at 16 (a follower's mount 2.5 times as readily); a beast keeping 1.25 m aside and 0.5 m behind its keeper; a shape a quarter faster in the world; the horse 2.8 m long, the lion 1.8, the stag 2.25 |
| The tree | 206 nodes; a node costs 8 Sora and 4 more for each one taken (`SkillTree.COST_BASE`, `COST_STEP`), and the nodes taken are the level; an entry +1 to each of its principium's two attributes, free; a node between skills +1 to an attribute, or for Strength a tenth of Life and for Dexterity a charge of Energy; the skills 3, 5 and 5 nodes from the entry, a bond 6, a bridge 7; everyone else at the leader's level |
| Movement skills | Flight after jump is held 0.5 s in the air, lifting at 3 m/s and carried at 1.25 times the pace, for 0.75 of a charge a second (a quarter of one to begin); Glide after 0.25 s held, falling no faster than 2 m/s, free; Slam a dive at 32 m/s for a charge, bursting for 16 in a box 8 m wide and deep, standing 0.25 s; Wall Run from 8 m/s within 0.75 m of a wall, at 9 m/s for 1 s sinking 1 m/s, once the leap rises under 3 m/s; Water Stride at a run of 4 m/s or more over water deeper than 0.5 m, for half a charge a second; Overbear a dash that shoves for 4; Blink a dash in the air at 24 m/s that no blow reaches; Momentum a slide that runs on for half a charge a second |
| Sword skills | Fourth Swing a fourth of 12; Charged Swing 16 in 1 s, heavy; Twin Cut a second strike at 0.4; Riposte a swing out of a dash at 1.5 times; Poise a swing no blow under 6 stops; Unbroken the combo's count kept through a dash; Sunder the last swing breaking a wind-up; Ruin a Calamity burst loosed by the last swing at half; Shifting Edge a Change spell loosed by every swing at a quarter; Spellblade the first slot's spell loosed by the last swing at half; the bridges Dominion (poise 4 and the count kept) and Reckoning (a second strike at 0.25 and the last swing breaking); a second strike 0.125 s after the first |
| Spell skills | Each 0.5 s on the cooldown but Echoes (1 s) and Rewind (none): Siphon a fifth of what a blow takes back as Life; Balance 0.15 more for every foe struck; Silence a struck foe's blows held back 2 s; Homing flights that seek (6); Fork one more part to every split; Gather draws reaching 1.5 times as far; Linger fields lasting 1.5 times as long; Aftershock a burst breaking out again at half; Transmute passing through what it strikes; Seed a field left at the spell's end (2.5 m round for 2 s, a quarter every 0.5 s); Rewind a quarter of the cooldown back when the spell struck; Echoes 2 copies at 0.35 after Creation; the bridges Embers, Hunt, Mutation, Prism, Renewal, Reversal, Tide and Undertow blending their neighbours' at lower numbers |
| Spells | Up to 10 steps, 2 open at first and one more a grant; a blow of 12 at a whole share, times 1 + 0.08 a point of Psyche; a cooldown of 2 s and what the steps weigh (1 to 2.5 s each) and each modifier (up to 1 s), less 4% a point of Intellect (60% at most, never under 0.5 s); a bolt at 20 m/s over 28 m in a box 0.8 m a side; a beam 14 m long for 3 s, 0.25 every 0.2 s, held and turned 60° a second at most, beams that rejoin bending at 0.3 of their reach and meeting at 0.6; a wave 4 m wide at 14 m/s over 12 m, 0.8; a circle 4 m round at 0.8, standing 0.6 s; a glyph 2.5 m round set up to 8 m off, 1.2 after 0.6 s; a burst 4 m round at 0.8; Creation again after 0.4 s at 0.7; Regression half back as Life; Perpetuity 4 s, 0.4 every 0.8 s; Change 1.6 times as large at 0.8; Equilibrium an even blow of twice; Revocation 1.6 times as quick at 0.8; Domination 1.8 at 0.7 the speed and 1.3 the size; Divergence three at half each; Convergence a draw of 6 m at 7 m/s, several joined into one a quarter larger for each more, their blows together, met at 0.6 of their reach (bolts at 0.6 of the way to their foe), standing ones sliding together over 0.35 s; an arc to 2 foes within 6 m for half; 2 copies at 0.35; a cast of 0.45 s, loosed at 0.15 s, the legs at 0.8 of their pace; 24 pages, 4 slots |
| The sword's swings | The combo 4, 4 and 8 in 0.5, 0.5 and 0.75 s, the legs at a quarter of their pace; a lunge out of a dash 8; a running and a sliding attack 4; a jump attack 8, open until it lands; the count kept 1 s; bare hands half the damage and three quarters of the reach; the Iron Sword 32 Sora |
| Energy | 3 charges, one back every 4.5 s; a dash, a jump in the air, a dash in the air and a jump out of a dash a charge each |
| Nightmares | Wisp 32 Life, Wraith 48, Husk 64, Golem 96, Behemoth 200, the Great Golem and the Leviathan 480; poise 1, 3, 3, 4, 6, 8, 8; leaving 2, 4, 4, 10, 8, 48 and 32 Sora as they fall; the Wisp 0.8 of a body's size, the Golem 1.4, the Behemoth 2, the Great Golem 2.4, the Leviathan 3 |
| Foes' blows | A quick blow of 3 in 0.9 s within 2 m, again after 1.5 s; a lunge of 5 in 1.25 s carried at 10 m/s from 3 to 6 m off, again after 3.5 s; a heavy blow of 8 in 1.75 s within 2.25 m, again after 4 s, which no light blow cuts short; two of a band striking at a time; reeling 0.5 s at 6 m/s from a blow |
| Foes' tempers | Waiting its turn the Brute stands off 3 m, the Skirmisher 4.5 m and the Warden 2.5 m; the Skirmisher backs off for 1.5 s under 0.4 of its Life, not again for 6 s; a heavy blow 2, 1.5 and 3 times likelier against a prey that cannot answer |
| Encounters | Lone Wisp 4 Sora over what its foes leave; Husk Pack and Wraith Coven 8; Golem Ambush 14; Warband 16; the Great Golem 64 and a step for the spells |
| The boss | The Great Golem, one foe, a band of its own at the canyon's south end, at (0, 680) |
| Bands | Five on the sand, three in the canyon (the wraiths' patrol, the warband, the boss), two lying in wait on the hills, two in the forest; none in the city; their spots mine |
| Sites to rest at | The Tower's Berth; the canyon's mouth (24, 404), the city's north gate (−352, 1262), the forest's edge (280, 708); found within 2.5 m of the stone, the party arriving 2 m before it; their names placeholders |
| A fall | The Sora carried left where the leader fell, lost on a second fall; the party waking whole 2.5 s after at the last site rested at; the Sora taken back over 0.5 s; half of the Life lost back after a band is beaten |
| Rings | Might +1 damage a blow a tier, Vigor +8 Life a tier, Finesse +1 Dexterity, Reserve (the Hourglass Ring) +1 Intellect; the Eagle Talisman, Beloved Nightsbane and Elk Signet placeholders beside them; 24 Sora each, the Lightning Bolt Ring 48; a tier costs value × tier to raise, up to 5 |
| Values | Life Potion 16 Sora; Tonic of Rebirth 64; the Moon Shard 48 |
| The starting run | The Dreamer, Aeron and Gwendolyn, all three marching, 2 Life Potions, the Iron Sword and four spells of two steps at most set in the four slots; the other eighteen standing in the city to be met |
| Recruits | Eighteen `Npc` nodes at spots of mine, a ring of 15 m round the city's plaza; a body still while the eye is over 64 m off; a recruit at the leader's level |
| Mist | A foe topples over 0.75 s, lies 0.25 s and is gone at 2 s, the mist taking the last of it; a recruit or a companion leaving for the Tower 1 s; the puff three wisps rising 1 m and spreading 0.6 m (times the body's size), growing from 1.4 to 2.6, 45% toward a pale blue-white, from half a metre up the body |
| The HUD | The party, the spells and the Sora up for 4 s after a change and fading over 0.5 s; a fight over 3 s after nothing is after the party; news held 2.5 s, a notice 3 s; the Sora held 0.6 s and counted over 0.9 s |
| Bars of Life | The white held 0.5 s and drained over 0.5 s; a foe's bar 96 × 8 px, 2.1 m over its feet (times its size), up 3 s after a blow, its sum held 1.5 s, gone 1.25 s after its foe, none over a foe more than 48 m from the eye; a boss's sum held 1.5 s, gone 2 s after the band, fading over 0.5 s |
| Faces | A picture 192 px a side, drawn 3 frames after its body is dressed, the body turned 14°; the lens 1 m in front of the head at 1.6 m, looking at 1.57 m; the framing and the light placeholders |
| Feel | Time held at 0.05 speed for 0.06 s on a swing that strikes; a struck body white for 0.25 s |
| PlayerBody speed / sight | 6 m/s / 24 m, relics fading over 8 m past it |
| Lock-on | Takes a foe within 24 m, lets it go past 32 m or 0.75 s out of sight |
| Jumping, dashing and sliding | Jumps at 9 m/s (about 1.7 m held, less let go at once), steering 0.35 in the air, the others 0.12 s a place behind; dashes at 16 m/s for 0.25 s (about 4 m), once more in the air, no oftener than every 0.5 s, sliding instead on ground falling away steeper than 0.15; runs at 1.5 times the pace (9 m/s); a landing heard from 3 m/s; a slide hisses from −18 dB up to full at 16 m/s and lasts at least 0.5 s once a dash starts it; slides from 1.5 m/s at 1.25 times the pace, turning 1.5 a second, pulled 30 m/s² a unit of grade and slowed 4 m/s², up to 16 m/s; climbs past a grade of 0.2 slowing to 0.6, descents to 0.8 |
| Lingering | After the leader has stood 5 s; until they are 9 m off; talked to within 2.5 m; a new pose every 9–18 s, looking up to 1.2 rad either side |
| Wildlife | Kept round the leader every 0.5 s: two flocks 25–50 m off wheeling 6–14 m round 9 m up (bats in the green, gulls over the sands, 1.4 times higher), let go past 120 m; three schools of 4–8 fish 0.4 m long, 8–40 m off where the water is 0.9 m deep, 0.25 m under, scattering within 3.5 m; five frogs 0.22 m long on banks 8–32 m off, croaking every 3–11 s and hopping in within 3.5 m; 160 fireflies in a 52 × 5 × 52 m field over the green |
| Night calls | Every 6–20 s, 16–44 m off and 6 m up: scops owls and tawny owls in the forest, scops owls in the mountains |
| Follower spacing / catch-up | 2 m each / 1.25 × leader speed, a dozen headings weighed, caught up at its slot past 28 m |
| Companions in a fight | Fighting no further than 12 m from the leader; swinging within 1.75 m in bursts of 1 to 3, backing off under 3.5 m to breathe 1 to 2 s; dashing out of a blow by a chance of 0.3 and 0.05 more a point of Dexterity, 0.7 at most, within 0.2 s of being told, not again for 3 s |
| Wading and swimming | Slower the deeper, to 0.55 × at chest deep; swims past 1.45 m (stands again under 1.3 m) at 0.55 × pace, 0.4 m under the surface; the shoulders at least 0.16 m over it |
| The deep sea's guard | Hunts over sea deeper than 17 m; strikes after 4 s; circles from 10 m in to 5 m; sinks away twice as fast |
| A pack | Sees 20 m in a 160° cone ahead of its leader, past nothing solid; hears a walk from 6 m, a run from 12 and a dash, a swing or a landing from 18, a crouch never; shouts bands within 24 m awake; stops 0.75 s on noticing, then runs at 5.5 m/s (the party walks 6); gives up after 3 s unseen and unheard or 32 m from home; wanders 8 m round home at 1.5 m/s, resting 1.5–4 s; comes to blows within 8 m; foes 2 m apart; asleep while the party is over 96 m off |
| Lying in wait | Boulders 1.4 m across (times stature), sunk a quarter, breathing 2.5% at 1.3 rad/s; rouses within 7 m, shaking 12 cm and rising 0.7 m over 1.25 s |
| The world / the Tower | A flat plane 1000 × 2000 m at height 0 (X −500 to 500, Z −400 to 1600), the sea 40 m past its rim at −11 m and the seabed 120 m further at −32 m, mapped 200 m round at 2 m spacing (`world/layout.tres`) / round, its wall 22 m out, a ground floor of 16 m on a 1.2 m base and ten storeys of 12 m over it (137 m to the roof), 24 columns 2 m thick 25 m out, four doorways 4.8 m wide and 7 m high, stairs 4 m wide at 34° a landing of 15° apart, Floor 1's rooms from 9 m out, the lift's shaft 5 m round and the lift at 6 m/s easing over its last 3 m, its riders round its deck over all but the 60° either side of its doorway 2.6 m out, boarding in through the doorway for at most 6 s |
| Exploration camera | 14° over the horizon, 45° around to start, 10 m back (4 m at the lowest tilt, a quarter longer looking down, a fifth longer mounted), FOV 55°, looking 2.2 m over the leader's feet; turned at 120°/s and tilted at 45°/s on the stick, 0.15° and 0.1° a pixel on the mouse (all times the camera sensitivity, a quarter to double), tilt −25° to 60°; its arm a 0.2 m ball swept from the leader's head (1.6 m over their feet), drawn in against anything solid at once and let out at 2 a second, looking 2.2 m over their feet at full reach and at their head as it comes in, the leader faded only under 0.2 m, never under water by 0.25 m; the trees' circle cut round the leader 4 m wide at their middle (1 m over their feet), clear in its inner half, sparing the last 0.5 m in front of them and anything under 0.25 m over their feet, and every leaf within 2 m of the lens (gone by 4 m), dissolving in clumps three to the metre |
| The night | Sand 0.92 shading to 0.84, ambient (0.6, 0.67, 0.9) at 0.9, exposure 0.4, contrast 1.0, saturation 1.15; the moon (0.82, 0.88, 1.0) at 1.4 and the fill (0.5, 0.52, 0.86) at 0.4; bloom from 0.8 at 0.9 intensity, screen blend over levels 2–6; depth fog from 60 m to 4 km, 0.6 at most, the cameras drawing 16 km and the sea 20 km out; volumetric fog 0.006, forward-scattering 0.4, over 48 m, the moon lighting it at 1.5; twin crescent moons 0.03 rad round, 0.085 rad apart, each less a disc 0.9 of its size shifted 0.3 of it, lit at 6 with nothing behind them, a 0.11 rad halo at 0.1; the night deep (0.075, 0.035, 0.115) to a rim of (0.12, 0.06, 0.17) under a first wash at 0.2, watercolour washes of deep blue, violet and rose with pale blooms over it (the band 0.4 wide at 0.5, a warm core); SMAA, nothing that works over time; a star never narrower than 0.8 of a drawn pixel |
| Wet | Up to 0.2 m over the waterline wading, 2.4 m swimming; dry in 45 s; 42% darker, roughness 0.22 below the line; prints as wet as the foot, drying over 25 s; up to 6 drips a second, 3–7 cm, within 0.35 m |
| The pause muffle | A low-pass to 520 Hz, −5 dB and a 16% echo on the music and the ambience, eased over 0.35 s |
| The sea | Level −11 m; waves 0.4 m tall offshore every 7 s, breaking past 0.78 of the depth, their timing wandering along the shore over about 50 m; run-up 0.12 m |
| The water's look | Clear, dimming 0.3 / 0.14 / 0.09 a metre (red, green, blue) along the moonlight's path down (0.6 of the depth) and the eye's back up; reflects at least 60% of what the trace finds; the sky at 0.6, its stars at 1.2 out to 90 m and fading by 320 m; caustics at 0.12 down to 1.5 m; foam blotches from 30 cm across down to a few centimetres, bubbles 12 cm; foam dragged 1.6 m up and back; a cross-train of waves at 0.45 rad, 1.31 × as often and half as high; the sand glistens for 1.5 s after a wave drains, stays soaked over about 9 s and keeps a line of foam over about 3.5 s |
| The surf | A crash on anyone 5 cm to 1.6 m deep as a crest arrives: up to 64 drops at up to 3.2 m/s, a 0.7 m ring; heard from a quarter force; on rock rising steeper than 0.6, 1.4 times higher; along the shore a spot every 8 m within 36 m of the camera, three voices, at 0.7 of the force |
| The water's rings | Limbs press at 0.0006 per m/s within 0.3 m of the surface, a plunge at 0.003 per m/s, the hips' wake 0.0002; foam raised 2.5 a press, keeping 0.99 a step |
| The sand's prints | 0.38 × 0.2 m, 5 cm deep with a narrow rim to 1.5 times out, filling in over 12 s, in a 48 m square of 4.7 cm cells; from the ground, 1 to 2 soft puffs (0.34 m, 24% opaque, 1.6 s) at up to 0.35 m/s forward and 0.12 m/s up, and 2 to 5 grains skidding at up to 0.6 m/s |
| The Tower's grass | Blue, from (0.03, 0.07, 0.2) at the root to (0.32, 0.62, 1.0) at the tip; 160 blades a square metre where the mask is full, 0.38 m tall (±45% by drift) and 4.5 cm wide, growing from 0.12 of the mask to all of it at 0.75; 2 m tiles, 2 segments to 20 m (handing over from 16), half as many of 1 segment and 2 × wider to 42 m, an eighth as many, 3 × wider, from 36 to 100 m; roots in 40% of the light |
| Plants | River weed 0.7 patches a square metre, 8 blades; seagrass 1.1 patches, 10 blades, from 0.45 to 4 m deep; blades of 3 segments to 42 m and of 1 from 36 to 110 m, in 32 m chunks |
| The Tower's growth | 9 channels 35–70 m long, 1.7 m wide at the root, full at the root and half at the tip, forking one step in five up to 4 deep, curling 0.028 rad a metre; sand drifted over about 40% of it in 7 m patches, the rest thinned to 55–100% in 1.6 m ones |
| The grass's bend | A 32 m square of 12.5 cm cells round the leader; feet and knees push within 0.45 m, hips within 0.6 m; springing back over 0.8 s |
| The rock | Blocks 1.1 m (2.5 × taller than wide on the sheer faces), one joint in eight open; grit 4 and 12 cm; rock meshes drawn to 220 m plus their radius, stretched at most 2 ×, sunk to the lowest of 8 points round their foot |
| The scatter | 16 kinds; trees in 64 m cells drawn to 90–110 m at 0.45 of their mesh detail, the rest in 32 m cells to 26–60 m; rosemary 2.6 m apart at 0.22–0.4 of its size to 28 m and tufts 2.4 m apart to 26 m; flowers 0.18–0.32 and maquis 0.55–0.95 of their size; cypresses 0.5–0.68 wide and 2–2.5 times taller, stone pines 0.8–1.05; laid 16 m past their reach on 4 worker threads at once, 2 ms a frame of showing, dithered away over the last fifth of their reach, a late cell fading in over 0.5 s; trunks and boulders solid within 36 m, at most 320; tree shadows from crown blobs (0.36 of the height) with 53% gaps about 1.1 m across; the near cut thinning crowns 2.2 m above the party to a fifth, 5 m nearer the eye than them, only while the view is clouded |
| The land's grass | Persistent terrain canopy to the horizon, with detailed nearby fields: 128 blades a square metre at 0.5 m (±50%) and 6 cm wide, from life 0.5 to full at 0.64, none above 0.88; blended 0.85; near tiles to 34 m, far to 80 m |
| The regions' sounds | The bed changes past 0.8 (sands), between 0.3 and 0.7 (mountains) and under 0.2 (forest), checked every 0.5 s; footfalls on grass from life 0.55 |
| The ground's detail | Patches of 32 × 32 cells; 0.5 m cells within about 64 m of the eye, doubling with every doubling of distance over 7 levels; the last 30% of each level's reach folding into the next; chosen again every 0.5 m of travel; drawn out to 256 m past the heightmap, with a 24 m margin outside the view |
| The brushwork (off) | Sweeps 9 × 2.6 m, bristles 5–11 cm apart, grooves 3.5 mm deep swinging the tone 8%; ripples at 35% under it; light in three values at 0, 0.42 and 1, mixed 20% over the smooth light; the ground map warped 0.9 m |
| Vignette | 0.3 toward the corners, from 55% of the way out |
| Party spacing | Yield inside 1.2 m (more round a mount), stepping aside at 0.5 × the leader's speed |
| The map sheet | 701 × 1201 pixels over the whole canvas, 1400 × 2400 m round (0, 600), north up; the pause map zooming 1.25× a wheel step up to 12×, a drag starting past 4 px (`PanZoom`, the tree of skills' too); pins 6 px wide, grabbed within 14 px |
| The rim | A band 0.18 of the way in from the silhouette, 0.02 soft, 1.4 times the key light's colour, near-white, from a 0.3 facing toward it; only from directional lights over 2.5 |
| Mannequins | Walk from 0.3 m/s, run from 3.2, the walk carrying 1.4 m/s and the run 4.2 at normal speed, clips blended over 0.2 s; plates steel (0.8, 0.82, 0.86) 45% toward the Character's colour, metallic 0.85, roughness 0.36; joints the colour at 0.3, roughness 0.75; a landing and a jump's take-off at 1.8 times; leaning 0.35 rad into a climb and 0.2 back against a descent from a grade of 0.15 to 0.5; swimming sunk 0.7 m under way, 1.2 treading water, never past the shoulders; the sprint carrying 5.25 m/s (so a run at 9 m/s steps quicker than a walk at 6, which plays the run clip) at normal speed, the dash played at 1.5 times |
| Render scale | The 3D at 1080 lines at High (0.8 of them at Medium, 0.6 at Low), never under 0.3 of the window, FSR 1 below 0.95 |
| Tower raise cost | `level × 32` Sora |
| Party / quick and automatic saves kept a journey / ring tiers / written spells | 3 / 3 each / 5 / 24 |
| Title set | The eye 30 m up, the horizon at 0.42 of the screen, the moons at (0.76, 0.17); dunes 3 m high and 26 m apart, crests wandering 9 m over 70 m, sinking into the flat from 200 m to 440 m (further out their crests fall closer than a few pixels and read as stripes) |
| Title lettering | Cinzel Black capitals at 0.105 of screen height, 0.014 of it either side of the horizon, the narrower word spaced out to the width of the wider |
| Title flair | Toward the outer 0.4 of the width; the meld 0.15 of the height deep at the very edge, growing from nothing; the smoke carried outward about 25 px a second at 1080 lines; a meld under 5 px deep left out |

---

## 21. How to add things

Every name, text and number of what stands in the game today is a placeholder: a recipe says
where a thing goes, never what Roberto's should be.

**A movement skill.** A `Skill` `.tres` of kind `MOVEMENT` in
`characters/skills/library/<principium>/`, listed in its principium's `skills`
(`characters/skills/principia/`): it holds its `key`, its name and its words, and nothing of how
it moves. The way of moving is a `MotionState` script in `world/motion/states/` and a node of it
under `Machine` in `world/walker.tscn`, its numbers as exports and its `skill` set to that key.
Its siblings find it by its node's name (a variable on `MotionState`), and whatever goes to it
asks `_open()` first: a press in the tables (crouch in the air to `Slam`, jump held on to `Fly`
and `Glide`), a state that follows from how the walker moves (`WallRun`, `Stride`), or the
choice between a plain state and the one a skill replaces it with (`dash_now()`,
`air_dash_now()`, `slide_now()`: `Charge`, `Blink` and `LongSlide` are the dash's and the
slide's own scripts with other exports). Never a flag on `Walker`. A state that strikes opens
the walker's hit box in its own name and closes only its own opening (`HitBox.open()`,
`HitBox.close()`, `by_whom`).

**A sword skill.** A `Skill` of kind `SWORD` whose `sword` is a `SwordSkill`: swings added to
the combo's end (`extra`, `AttackMove` files in `world/damage/library/`), a heavy swing on an
attack held through a swing (`charged`), a spell loosed by a swing (`looses`, or `looses_slot`
for the one set in a slot of the Grimoire; `loose_on_every`, `loose_share`), a second, lighter
strike (`echo_share`), and `opener_scale`, `keeps_chain`, `poise` and `breaks_on_last`.
Everything the leader knows is merged into one (`SwordSkill.merged()`,
`SkillTree.sword_of()`) and stands on the walker (`Walker.sword`), where `ActionAttack` reads
it (`world/motion/actions/attack.gd`). A behaviour no field says is a new field read there,
never a test for a skill's name.

**A spell skill.** A `Skill` of kind `SPELL` whose `spell_modifier` is a `SpellModifier`
`.tres` in `magic/modifiers/`: its numbers, its `weight` on the cooldown and its `line` for the
Grimoire, and `only_first` when it applies only to spells that begin with one Principium.
`SpellCompiler.compile()` folds it into the plan as it does a ring's (§13a), so the Grimoire's
words and the cast both show it. A behaviour no field says is a new field, read where the plan
is compiled or by the phase it shapes; nothing asks for a skill by its name.

**A skill's place on the tree.** The tree lays itself out from `tree.tres`: three skills a
principium in the order they are reached (`Principium.skills`), a `bond` and its `bond_skills`
where the principium brings something to walk with its bearer, and a bridge on every border
(`bridges`). A node's key is its slot's, and a bridge's its border's, so a save keeps the node
when its skill is renamed or replaced. A bond that brings a feature names it (`brings`); a
skill that needs one, or is a form of one, says so (`needs`, `form_of`).

**A Passive.** A `.tres` on `Passive` in `characters/passives/`: attributes, Life, Energy,
damage on the weapon's blows, and what walks with its bearer. Hang it on a `Ring` or on a
bond's `Skill`.

**A Character's own beast, creature or shape.** A `Beast` in `characters/beasts/` (the model, its
`length`, its clips' names in `clips`, the paces its walk and run carry, the bone that carries the
saddle), or a `Shape` or a `Summon`, then that Character's `mount`, `companion`, `shape` or
`summon`. It replaces the bond's placeholder for them alone, and only while a skill of the
leader's brings one. A new placeholder for everyone goes on the bond's Passive instead.

**A companion to recruit.** A `.tres` in `characters/roster/` whose `id` matches the file name,
listed in the roster of `core/library/start.tres` (the first three set out; `GameState.cast()`
is everyone there is to meet), and an `Npc` (`world/npc.tscn`) with it as `record` and the
RECRUIT role under `Actors` in `world/overworld.tscn`, on dry ground. `NpcHost` does the rest:
the talk, then `SaveData.recruit()`, with `RecruitPanel` asking whose place they take when three
already march. Saves relink it by `id`. Their face needs nothing: it is drawn from their model
(`PortraitStudio.face_of()`), and the Tower's roster lists them as a shape until they are met.

**An NPC.** Its sheet in `characters/npcs/`, then an `Npc` (`world/npc.tscn`) with it as `record`
and a role — a merchant with its `stock` — in the world's `Actors` or the Tower's `Keepers`. The
world hosts whatever `Npc` stands in either.

**A foe.** A `Nightmare` in `characters/nightmares/` with its Life, its poise, the Sora it
leaves (`currency`) and a `temper`: a `FoeTemper` in `world/foes/tempers/`, the blows it has
(`AttackMove` files in `world/damage/library/`) and how it likes to fight. Then an `Encounter`
in `world/library/` listing it, and an `EnemyGroup` (`world/enemy_group.tscn`) under `Actors` in
`overworld.tscn` with a unique `key` and that encounter, with `Marker3D` children named
`Waypoint1…` for a patrol. A new way of fighting is a `FoeState` script under `world/foes/` and
a node of the foe's machine (`world/foe.tscn`), never a flag on `Foe`.

**A boss band.** An `EnemyGroup` with `boss` on. The HUD draws no bars over its foes and stands
the band's Life at the foot of the screen under its encounter's name (`BossBar`, which takes
up the boss band that is `hunting()`), and nothing else about it differs. The Great Golem
(`Boss1`) is the placeholder.

**A step grant.** `SaveData.open_step()` opens one more step for the Grimoire's spells, once
for whatever names itself as the `grant`. A band grants one when its `Encounter` says so
(`opens_step`), a find when its `Pickup` does (`opens_step`), a quest when it is done
(`Quest.opens_step`). `SaveData.step_opened` is what the news line hears.

**A quest.** A `Quest` file in `quests/library/` (its key, title, giver, stages, words and
reward; §15) and its line in `quests/set.tres`; then an `Npc` in the world's `Actors` with its
giver as `record`, `Role.QUEST` and the quest as `quest`. A stage ends on a band's key, a relic's
key or a word with the giver; the watch, the host, the news and the Journal do the rest.

**A HUD bar.** A bar of Life is a `LifeBar` (`interface/widgets/life_bar.gd`): told
`show_life()`, it draws its own dark well, the Life left and what the last blows took in white.
A bar that belongs to something in the world is placed by unprojecting a point over it
(`Foe.crown()`), as `FoeBars` places a `FoeBar`, with no viewport of its own. A bar that belongs
with the party, the spells or the Sora fades with them (`WorldHud.wake()` when it changes), and
everything of the HUD is put away under a page by `WorldHud.step_aside()`. It stands on no
shade: its own well under it, and any word beside it in the skin's World styles. Extend the hud
probe.

**A face.** Whatever shows someone's face asks `PortraitStudio.face_of()` and shows the picture
on a `Face`. A look that changes says so (`Character.look_changed`) and the studio draws the
face again into the picture already given out.

**A spell rule, a nature, a shape, a modifier.** A rule is rewritten in its file
(`magic/library/<nature>/<principium>.tres`: its numbers, its line, its weight; what it does
is its script in `magic/rules/`, which changes the part it is handed and hands on the part
the next step changes). A nature is written by adding its folder with the ten rules; the
Grimoire then lets it be chosen. A shape is a file in `magic/shapes/`, its script under
`world/magic/shapes/` extending `SpellShape`, a look in the set under its key, and a line of
`SpellShape.ORDER`. A modifier is a `SpellModifier` `.tres` named on a `Ring` or a `Skill`
(`spell_modifier`). Run `python3 tests/strings.py` after changing a line.

**A relic.** An article `.tres` in `items/library/`, then a `Pickup` node in `overworld.tscn` with a
unique `key` pointing at it.

**A floor.** A `.tres` in `world/tower/library/`, then its key in `GameState.ROOMS`.

**A tower station.** An instance of `world/tower/tower_station.tscn` under the Tower's `Stations`,
a new `TowerStation.Kind`, and a branch in `Overworld._on_station()` that opens its panel: a
scene that inherits `interface/panels/page_frame.tscn` and a script that extends `PageFrame`,
under the world's `Overlay`, with `open(save_data)` and the frame's `closed` signal (wired to
`_shut()` in `Overworld._wire_tower()`).

**A pause page.** A scene whose root extends `MenuTab` with a `key`, a `title` and a
`refresh(save_data)` override. It names the view it stands on (`view`, a `PanelLayout.View`)
and what stands on each panel (`left_part`, `centre_part`, `right_part` or `wide_part`), which
`lay_out()` fits to the one plan (`Layout.fit()`): a page never places itself. A panel that may
be left out on the menu-view key is `centre_optional` or `right_optional`; a page that draws on
no panel may ask for the world to be `veiled`. Instance it under `Root/Page/Pages` in
`pause.tscn`, or under `Root/Overlay/Dock` when it is `docked`. The menus probe checks every
page's panes against the plan, and refuses a gradient or a rectangle of a colour of its own in
any scene of the interface.

---

## 22. Verification

```bash
GODOT="/Users/grupotaak/Downloads/Jogos/Godot.app/Contents/MacOS/Godot"
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --fixed-fps 60 --quit-after 600
bash ~/Downloads/Skills/robertinho-developer/skills/godot/scripts/audit.sh
python3 ~/Downloads/Skills/robertinho-developer/skills/godot/scripts/lint.py --godot "$GODOT"
```

**The game graphs itself in the debugger.** Run from the editor, Debugger > Monitors shows a
Game category beside the engine's (`DevMonitors`, `core/dev_monitors.gd`, debug builds only): the
world's walkers, the grass tiles drawn in all rings, the scattered instances laid, and the
scatter's cells still waiting or being worked out (`walkers`, `grass_tiles`,
`scatter_instances`, `scatter_waiting`). Each system hands over its own
(`DevMonitors.watch()`) and takes them back as it leaves (`DevMonitors.unwatch()`), so none
outlives what it reads.

**GDScript warnings are kept at zero.** `lint.py` starts a headless editor on a scratch copy of the
project, opens every script through the editor's language server and prints what the editor would
show in yellow or red — the project's own warning settings apply, which include
`untyped_declaration` and `inferred_declaration`, so the engine itself flags a declaration without
an explicit type as it is typed. Shadowing a member or a built-in (`ease`, `basis`, `owner`,
`size`) takes another name; an integer division meant to drop the remainder says so with
`@warning_ignore("integer_division")` on its statement, or halves with `floori(x * 0.5)`. A warning
left standing hides the next one, which is why the count is zero rather than low. It takes about 45
s,
most of it the editor starting.

**The audit runs six checks**, all of them mechanical: no inferred assignment (`:=`), no line past
column 99, banners exactly 99 characters, every `-> void` ending on `pass` with no name over five
underscore-separated words, **a brief comment line directly above every `func`**, and **every
`parent="…"` in a `.tscn` naming a node that scene declares**. The last two were added in the
renaming pass: the comment check once every function had one, and the parent check after a rename
left three state nodes under a parent that no longer existed — Godot rebuilt the missing branch in
silence, and only a probe caught it.

**The suite is committed**: eighteen probes in `tests/probes/`, run with `tests/run.sh` (all of
them, or the ones named). The runner runs each probe headless with `--fixed-fps 60` under a
watchdog that stops one still running after `PROBE_SECONDS` (300) of wall time — never a frame
count, since headless frames spin at about 5 µs each while a scene loads on its thread, and a
probe waiting on a scene change waits on `SceneManager.busy()` with a wall-time cap for the same
reason — and reports each probe's checks and any script errors. It refuses to run at all when
`project.godot` no longer registers the hook below as its last autoload: no probe would be
added, and the suite would pass by checking nothing.

**A test run touches nothing of the player's and nothing of the project** (October 2026, after a
probe's journey turned up on Roberto's title as the newest save: two runs had overlapped, and
one put back a copy of the saves taken while the other's journey was live). The script to run is
named in the run's environment, and **`TestHook`** (`tests/hook.gd`, the last autoload) adds it
beside the game: `project.godot` is never edited, so the game started from the editor while a
run is under way is the plain game. The run's saves and settings live in **a scratch folder of
its own** (`UserData`, `core/user_data.gd`: `SaveManager` and `Settings` ask it where the
player's files are, and a debug build takes the folder a run names in `BSWS_USER_ROOT` in place
of `user://`), empty as a first launch finds it, so no run reads, writes or puts back the
player's saves, runs may overlap, and one cut short leaves nothing behind. The hook refuses to
run a script with no such folder named. A probe or a look that needs a save writes one first
(the folk probe, the screens look); `tests/look.sh` can begin from a copy of the player's own
(`SHOT_PLAYER=1`) to see the game as they have it. **A run's window is the size it names**
(`SHOT_SIZE`, as 1600x900): the hook sets it, since the settings have just set the project's
own and the engine's `--resolution` is lost to that; a size the screen cannot hold comes out
as large as it can.

**A run with a window hears nobody** (November 2026). A look runs while the Mac is in use: its
window takes the focus as it opens, and with it whatever is being typed, and a controller
speaks to every window at once; either one opened the pause menu in the middle of a picture.
The hook swallows every key, button and stick that reaches a windowed run and lets go of every
action it pressed, before anything of the game hears it. A look never presses a key of its
own, so nothing it does is lost; the probes run headless and press their own keys, and are
untouched.

**`tests/look.sh` shoots pictures**, in a window, of a script under `tests/looks/` named as a
probe is, each picture saved under `SHOTS` (`/tmp/bsws_shots`) with a "SHOT" line printed;
`SHOT_TIER` sets the graphics tier (Low by default, Ultra for the sky). Shoot before and after
any change to a look and judge the pictures: a layout check that passes is not one.

- **plain** (`shot.gd`) — the world from an eye to a point, or toward the moon (`SHOT_LIST`,
  `SHOT_OPTIONS`, `SHOT_WAIT`, `SHOT_HUD`, `SHOT_FOV`).
- **`menus`** — the interface, view by view (`SHOT_LIST`, split by `;`): the world's `hud`; a
  pack fought (`fight`), a foe going in `mist` and the placeholder `boss` with its bar; a
  conversation (`talk`, `reply`, and `ride`, the lift's small talk); the Tower's panels
  (`muster`, the party; `unmet`, its roster with those still to meet as shapes; `recruit`, the
  page that asks whose place a recruit takes; `forge`, `berth`, `lift`, `healer`, `smith`,
  `merchant`); the pause `overlay` and its `confirm`; `party`, `named`, `member` and `deck`;
  `inventory` and `ring`; `journal`; `grimoire`; `map`; `skills` (the tree whole), `growing`
  (zoomed on a node) and `listed` (with the list of what is held); and `system`. Asked for
  `stars`, it walks every portrait and says which stars a model hides.
- **`screens`** — what stands outside the pause menu: the `title`, its `menu`, the `newgame`
  page as it opens and with every answer changed (`newpick`), the saves (`load`), the black
  shown while a scene loads (`loading`), and the System page's `sound`, `graphics`, `controls`
  and `access` pockets; asked for `flow` or `fall`, frames of the title apart in time.
- **`sky`** — the night sky alone, by yaw and pitch or toward the moons (`SHOT_DRIFT` for
  frames apart in time), with the GPU's time over it as a "FRAME" line.
- **`foliage`** and **`riding`** — approaches through the trees' old draw boundary with the
  mesh simplification measured, and the riding probe's transitions as real frames.
- **`bench`** — times the frame: at every view of `SHOT_LIST` and every tier of
  `SHOT_TIERS`, with vsync off and no cap, a "BENCH" line of the median frame, the slowest
  tenth, what the renderer says the card and the processor's drawing took, and what was
  drawn (objects, draw calls, triangles). `SHOT_WITHOUT` names nodes of the world to hold
  still one at a time ("Sea,Scatter,GrassBend"): the difference from the line with
  everything is that node's cost, which is how to find what a frame is spent on. A frame
  much longer than the card's and the processor's shares is spent in the game's own scripts.
  `SHOT_FIGHT` (a band's node name, as "Pack4") then times a fight against it through the
  world's own camera, the leader casting from each slot in turn: a "BENCH fight" line of the
  frame, what every node's process took of it (between two clocks that run first and last),
  a physics tick, and the card. On this laptop on battery every frame is held to 60 a
  second, whatever the game asks; a number is the charger's or the battery's, and says so.
- **`effects`** — effects through their lives, each as one sheet of pictures side by side at
  the ages asked (`SHOT_AGES`): `SHOT_EFFECTS` sets scenes off by themselves (a sustained one
  carried across the view, `SHOT_REACH` for its size, `SHOT_TINT` for the element), and
  `SHOT_SPELLS` has the leader cast real spells at two foes standing still
  (each its shape, then its Principia: `"bolt;circle:divergence;bolt:calamity+divergence"`),
  `SHOT_RING` naming a ring worn for it, `SHOT_ELEMENT` the element they are made of and
  `SHOT_ABOVE` looking down on them. `SHOT_ICONS` has the studio draw spells' pictures
  (`"circle:divergence;fire/bolt"`, an element before a `/`) side by side on one sheet,
  which is where a spell's picture is judged. `Trail3D` grows only on drawn frames, so this
  look, not a probe, is where a trail is judged.

The fight of turns took its looks with it: there is no battle plain, loaded or aiming, and no
result screen to shoot.

**What each probe covers.** The combat and rules probes went with the battle; the levels probe
became skills and the kits probe roster.

- **camera** — a camera of its own over a yard: at rest on its subject's head through the
  framing's lens; at a gallop leading them, standing back and opening the lens a little, and
  none of it for a player who asked for less motion; a dip moving the picture down and back,
  and not at all with shake off; a jump lifting what it looks at by less than the jump, and
  back after; a foe locked on left alone while level and tilted after when high overhead.
- **effects** — a plan's element: pure Rún by default, lightning under the arcing ring's
  modifier, the same every time it is compiled, untouched by a modifier that names none, and
  a spell's own element kept under the ring; the eleven elements, each with a core lighter
  than its body and a contrast tone darker;
  a look in the set for every key a shape, the book or the body names; every effect taking
  the colours given on every part and ending (at its time, or only once stopped); the
  studio staging what a plan makes (a circle, three with Divergence, a burst on each with
  Calamity) with fire round a heart left gold, one picture a plan, and a mark for every
  Principium, shape and element; the
  warm-up keeping one hidden, still copy of each; a cast bolt carried by its body in the
  plan's colours, left in the world to die away when the body ends, with the crackle over it
  under the ring; a burst laid on the ground as wide as it reaches.
- **foes** — bands stood in a yard of its own: every foe a body with a machine of its own, the
  leader turning where it stands swinging nobody round it; a foe choosing its blow by how far
  its prey stands and what its temper has, running in for it, two of a band at most striking at
  a time, one hurt enough backing off; a band seeing ahead of its leader but not through a
  wall, hearing a dash behind it and not a crouching walk, its shout rousing a band near it; and
  a foe that falls toppling, lying a moment and going in mist, its body fading while a puff
  rises where it lay, the puff gone a moment after.
- **hud** — the fight's part of the HUD over a yard of its own: a bar of Life showing what a
  blow took in white, holding it and draining it to the red, Life given back filling at once;
  a bar over a foe struck with the damage of its blows summed beside it, leaving a foe that is
  not fighting, standing over every foe of a band that is, gone a moment after its foe falls; a
  boss's band with no bars over its foes, its Life at the foot of the screen's middle under its
  name with the damage summed; the spells at the bottom left with the notices over them; and
  the party, the spells and the Sora going when nothing happens, coming back when Life
  changes, staying while a band is after the party (which the watch says once, and says is over
  only after a moment of calm), and staying always for whoever asked.
- **motion** — a leader and a companion in a yard built for it (level ground, a wall, a ramp, a
  stair, a ledge, a dummy): every way a walker moves and what each costs; the Base Attack out of
  each, its box open only at its mark and striking once, the combo chained in a swing's
  recovery, a swing committed until its window closes, the legs going on under the torso; a
  swing begun in the air ending once landed; a blow on a walker taking Life, setting it reeling
  and cutting its swing short, and a fallen walker raised again; a companion dashing out of a
  blow only by chance; the charges of Energy and their coming back; the second jump, the ledge
  climbed, the wall kicked off, the jump out of a dash, the run after one, the crouch and the
  slide.
- **skills** — the tree: no experience, a level a node the leader buys with Sora, dearer for
  every one taken, everyone else at the leader's level; a node taken only when it touches one
  held or the start; the layout (three skills a path, a bridge on every border, attribute nodes
  between); a skill needing a feature doing nothing without the one that brings it; the Tonic
  of Rebirth giving every node back with the Sora it cost; a save keeping it all. Then every
  skill through its own mechanism, absent for a walker who does not know it and there for one
  who does: the ways of moving in a yard built for them, the sword's on the Base Attack, the
  spells' on the plans compiled and on spells cast at a band; and the hit box closed only by
  whoever opened it.
- **magic** — the ten Principia listed in the order given; a spell as a name, a shape and
  steps in the order written, none twice, a step moved earlier or later, kept by a save with
  all of it, and one saved before shapes read as the shape its first step made; compiling
  pure and priced by the shape and the steps; **a step changing the spell as it stands**: his
  example (a circle with Divergence is three circles and nothing beside them), two orders of
  the same steps giving different plans, Creation making again the spell as it ends up (both
  makings bursting with Calamity after it, the burst twice with Calamity before), Convergence
  joining three beams into one larger beam ahead of the hand and the bursts of three bolts
  into one, and all fifty of a shape and one Principium differing from the bare shape; a ring's and a
  skill's modifiers shaping the plan, a rule reading what they give; his example cast in a
  yard, three circles round the caster and nothing shot; every element in the plan of a
  spell made of it and doing what it says to a foe struck (burning, poisoned, slowed, rooted,
  cursed, thrown back, staggered, arced from, Life given back); every Principium on every shape
  landing on a foe and gone again; what each shape and each step does, measured on the foes it
  meets (a beam stopping at a wall, a glyph set on the foe aimed at, a bolt come back, a burst
  that is three); what the steps build on, cast (three beams rejoining, two of them bent, the
  larger beam held from where they met and alone reaching the foe past it; three bolts flying
  on as one; three circles striking only as one; a beam bursting at its tip, staying where it
  was laid as its caster turns away, drawn back into the hand, its shared blow divided along
  it); the four slots: a press casting on the move, a slot on cooldown refusing, an empty one
  too; and a held beam rooting its caster, turned toward the camera no faster than its turn,
  free once it is out, put out by a reel.
- **roster** — the roster and the Nightmares as authored: the twenty and the Dreamer, two of
  each race, each race starting on its Olrún's principium, starting attributes of eight points
  over a base of 1, every Nightmare with Life and a temper to fight by; one picture of a face a
  Character, drawn again when a look changes, and the shape of someone not met; the Tower's
  roster listing those still to meet after those met; recruiting, and taking a companion's
  place.
- **items** — a potion giving Life back by its tier and a tonic respeccing, both from the bag;
  a mystic or a key item only sitting there; a ring worn by five at most, each adding what it
  gives by its tier: Life, a point of an attribute, or damage to every blow of the weapon.
- **sheet** — every authored resource and scene loading; the twenty deriving their fundamentals
  by the rules; a Dreamer from the new-game page whole; a journey round-tripping what a run
  changes (levels, nodes of the tree, Life lost, rings and their tiers, the steps open); a save
  naming resources by their keys, one of version 10 carried forward; a save of any version
  the game reads loading (`SaveManager.OLDEST` to `SaveManager.VERSION`), one from before or
  after them refused and listed as unreadable; a save landing whole by way of
  a temporary file and read from its backup when torn; journeys listing their saves newest
  first and keeping only the last few quick and automatic ones; an older journey marked as
  ended loading as any other; a journey's line in the player's language; the stored enums
  keeping their numbers; and a new journey starting with the three who set out, one with
  everyone still to be had for the asking.
- **menus** — the two saved themes being what `SkinMaker` builds from today's palette, and no
  scene or script styling a control by hand; every pause page opening and doing its work; every
  Character's constellation standing where it is seen; the Journal; the Grimoire opened by
  itself, on no list of the overlay, writing a spell a Principium at a time, refusing a step
  that is not open and taking it once one opens, written for its price and refused while the
  purse is short, its rows bearing the key of the slot each is set in, set in a slot from the
  D-pad of plates and taken out, rewritten over its own page keeping its slot;
  the Inventory's pockets, a ring put on, a potion, a Tonic of Rebirth; the Map's marks and
  pins, its zoom round the pointer and its drag; **the Skills page** standing the tree between
  its panels, fitted, zoomed and dragged as the map is, walked on the keys, a click that does
  not drag buying the node under it, its list on the right panel when asked for; the Saves
  pocket, the System page's tab row, the Accessibility page; the overlay's keys, the quick
  save, the save on arriving; a beam of light over every pin; **no scene of the interface
  holding a gradient or a rectangle of a colour of its own**; **every page on panels laid to
  the one plan**, inside the margins and over the foot, no two over each other; and every
  button sounding without being told to.
- **folk** — the title, the new game and the sounds: the title before a set of its own with
  nothing standing in it, its dunes, its horizon between two rows of pixels at any window
  size, its lettering, its chart round the moons, its flair on the title's own clock; one star
  falling to where the Dreamer's stands and the constellation unravelling from it; the menu
  keeping the keeper of its focus; the new-game page asking a name, two bodies and the four
  attributes with eight points to spread, and no difficulty, worked by real key presses; a
  Dreamer who starts with the two who set out with them, all three marching; and every sound,
  music and ambience key loading.
- **terrain** — the composed terrain's heights, colour registration, collision and the
  protected plaza.
- **landscape** — the playable world, its Tower, coast, vegetation, shadows and map
  registration: the waves, spray, ripples and reflected night using this world's terrain; the
  two-metre shadow registration and the Tower's long shadow; the map's proportions and its
  registration at both corners; each southern biome's streamed grass, trees and trunk
  collisions; the canyon's rocky floor.
- **foliage** — persistent vegetation, the trees' levels of detail and their coverage across
  streaming boundaries; the canopy sharing the ground's selected geometry; a terrain rebuild
  keeping its cover.
- **riding** — the party's spectral horses through the real input: the animations, the fades,
  the speed and the Tower's restrictions.
- **world** — the camera, the trail, the map and the packs: the mannequins walking and idling,
  the Nightmares the same mannequin in black; prints in the sand and none in water, wading,
  wetness and drying; **a pack that reaches the party coming to blows where it stands**, its
  foes closing a few at a time, each blow shown winding up, a blow taking the leader's Life,
  the lock, the companions fighting of themselves, the Base Attack felling the foes one by one,
  each leaving its Sora, the pack's fall recorded and its own Sora the run's; the battle's music
  and the HUD up while a pack is after the party and the world's music back after; **the leader
  falling**: the Sora carried left there and the party waking at the Tower whole; a find and a
  band each opening a step; **bands in every biome but the city**; **a site to rest at** found as
  the leader reaches it and offering a rest, resting there bringing back a band beaten and not the
  boss, a fall then waking the party at it, the journey keeping all of it, and travel refused in
  a fight and to a site not found and otherwise carrying the party there; the followers round a rock formation; a pack lying in wait as
  rocks; the jump, the dash, the run and the slide; the lingering party; the wildlife; the deep
  sea's guard carrying a swimmer back to the shallows; the mount, the beast, the creature and
  the shape in the world; nobody twitching round as they turn; the camera on the stick and the
  mouse; **a fresh journey having met only the three who set out**, the others standing on dry
  ground to be talked to, the page that asks whose place a recruit takes, the Tower sending
  them off in mist, a companion's place taken, and a recruit joining with nothing asked when
  there is room; and the pause overlay holding every pack where it stands.
- **quests** — the placeholder quest seen through in the world: a word with its giver on the
  city's plaza beginning it in their offer, the news and the Journal saying so; asked again
  before its band is beaten the giver only waiting; the band beaten moving it on to going back,
  the giver named in the Journal's line; a word with the giver again ending it in their
  thanks, with its Sora and a step, once, the Journal saying it is done; a band beaten before a
  quest is begun counting as it opens; and the journey keeping the stage reached.
- **tower** — the Tower standing in the world with no scene ever changing: a new journey
  starting inside it by its door; its residents on solid floor in their circles; the muster
  station's party panel; a talk with a resident; **a panel of the Tower standing as a page
  does**, on the panels every screen stands on; the Healer mending a wound; the forge raising
  the tower for Sora; a night's rest, its page offering the Grimoire and Level Up beside it,
  each opened by itself and back coming back to the rest, pause letting the party go; the
  lectern opening the Grimoire; the lift ridden and called, the party at its seats, its
  elevator talk; Floor 1 the keepers' alone, the mirror, the Merchant and the Smith; the flight
  walked up with the camera inside the walls; out by the doorway with the journey saved; travel
  horses dismissed before the base; and a journey continued from anywhere on the Tower's plan
  standing the party on the stone.

**Three tools read the project rather than run it.** `python3 tests/strings.py` writes the
string table (`locale/messages.pot`) from every text a player reads and lists the short lines
that break the rule on case (§17b): run it when text changes. `python3 tests/doccheck.py` reads
every code span in the design documents and reports the paths, classes, members and calls the
codebase no longer backs; it over-reports (node names, enum members, asset file names), so read
its output rather than gating on it.

Traps this project has already hit are listed in the `robertinho-developer:godot` mode's traps
index (`~/Downloads/Skills/robertinho-developer/skills/godot/references/traps-index.md`); the ones
that bit here were nested enums shadowed by global classes
(an old `Beat` enum on the job, and a `Team` enum on the old battle areas), `%Name` without
`unique_name_in_owner`, a node painted in `_ready()` before
it had its data, and the headless display server refusing physical keycode lookups.

---

## 23. Where things live

The tree is grouped **by layer**, and a folder's general script sits at its root
(`characters/character.gd`, `items/article.gd`) with subfolders holding families of peers.

```
core/        game_state.gd  save_manager.gd  save_data.gd  save_entry.gd  save_keys.gd
             scene_manager.gd/.tscn  settings.gd  graphics.gd  audio_manager.gd  state.gd
             state_machine.gd  physics_layers.gd  ground_ray.gd  space_query.gd
             atomic_file.gd  user_data.gd  dev_monitors.gd
             library/     start.tres (the starting run: the Dreamer and all twenty, of whom
                          the first three set out)
characters/  avatar.gd/.tscn  action_modifier.gd  lean_modifier.gd  gaze_modifier.gd
             ride_modifier.gd  rim.tres  wet.tres  character.gd  nightmare.gd
             creature.gd (the body of a Beast)  summon.gd (a creature)
             character_progress.gd (what a save keeps of a Character)
             attributes.gd  stats.gd  vitals.gd
             beasts/      beast.gd  shape.gd  horse  spectral_horse  lion  stag  stag_shape
                          (.tres, the placeholder mounts, companion and shape)
             summons/     familiar.tres (the placeholder creature)
             races/       race.gd  dreamer  human  faerie  daemon  leshy  dragon  colossus
                          revenant  wyrm  triton  celestial (.tres)
             skills/      skill_tree.gd  skill.gd  skill_node.gd  sword_skill.gd
                          principium.gd  tree.tres
                          principia/  <the ten>.tres
                          library/    <principium>/<skill>.tres, bridges/<skill>.tres
             roster/      dreamer  <the twenty> (.tres)
             npcs/        healer  smith  merchant (.tres)
             nightmares/  wisp  husk  wraith  golem  great_golem  behemoth  leviathan (.tres)
             passives/    passive.gd  might_ring  vigor_ring  finesse_ring  hourglass_ring
                          (.tres, the rings')
items/       article.gd  consumable.gd  general.gd  mystic.gd  key_item.gd  ring.gd  weapon.gd
             item.gd  inventory.gd
             library/     life_potion, rebirth_tonic, moon_shard, sealed_letter, ring_of_might,
                          ring_of_vigor, hourglass_ring, lightning_ring, eagle_talisman,
                          beloved_nightsbane, elk_signet, iron_sword (.tres)
magic/       spell.gd  spell_shape.gd  spell_part.gd  step_rule.gd  spell_modifier.gd
             spell_plan.gd  spell_compiler.gd  spell_element.gd
             shapes/      bolt  beam  wave  circle  glyph  burst (.tres)
             rules/       rule_<what it does>.gd, one a kind of rule
             elements/    regular (pure Rún, gold)  earth  water  fire  air  bolt  poison
                          bramble  blood  dark  light (.tres)
             library/     offensive/  <principium>.tres (the ten rules of a nature)
             modifiers/   arcing (a ring's) and the spell skills' (.tres)
world/       exploration_area.gd  overworld.gd/.tscn  night.tscn  game_environment.gd
             camera_framing.gd  framing.tres (every exploration camera's framing)
             world_camera.gd  walker.gd/.tscn
             motion/      motion_state.gd  action_state.gd  motion_input.gd  input_buffer.gd
                          stamina.gd  motion_trail.gd  jump_ring.gd
                          states/   idle  walk  run  jump  fall  mantle  wall_kick  dash  slide
                                    crouch  swim  ride  down, and the skills' fly  glide  slam
                                    wall_run  stride (.gd)
                          actions/  ready  attack  cast  stagger (.gd)
             damage/      hit_box.gd  hurt_box.gd  attack_move.gd  hit_stop.gd  attack_tokens.gd
                          library/  <the swings and the foes' blows>.tres
             magic/       spell_book.gd  spell_body.gd/.tscn  spell_casting.gd
                          spell_gathering.gd  shapes/  shape_<key>.gd
                          spell_look.gd  spell_look_set.gd
                          looks/    set.tres (a key ▶ a scene)  bolt  wave  field  beat  vortex
                                    burst  split  cast  impact  arc  crackle (.tscn)
             effects/     effect.gd  effect_layer.gd  effect_light.gd  effect_warmup.gd
                          texture_maker.gd  mesh_maker.gd (run with --script)
                          meshes/   band  arc  dome  orb  cone  helix (.res, generated)
                          library/  slash  hit  dust  leap (.tscn)
                          mist_puff.gd/.tscn/.gdshader (the mist a body goes to)
             player_body.gd/.tscn  follower.gd/.tscn  follower_group.gd  party_riding.gd
             companion.gd (a Hunter's animal, beside its keeper)
             encounter.gd  enemy_group.gd/.tscn  foe.gd/.tscn
             foes/        foe_state.gd  keep  chase  circle  strike  retreat  stagger (.gd)
                          foe_temper.gd  tempers/  brute  skirmisher  warden (.tres)
             aggro_watch.gd (whether anything is after the party)
             sora_cache.gd/.tscn (the Sora a fall left behind)
             lock_on.gd  npc.gd/.tscn  npc_host.gd  pickup.gd/.tscn
             rest_site.gd/.tscn (a site to rest at; the Tower is one without a node)
             beacon.gd/.gdshader/.tres (the light over a pin)
             deep_sea_guard.gd/.tscn (the Leviathan's lurking shape and strike)
             night_calls.gd (the owls round the party)
             wildlife/    wildlife.gd  critter.gd  flock.gd  school.gd  frog.gd
             terrain/     terrain.gd/.tscn  surface.tres  terrain_snapshot.gd
                          water_body.gd  sea.tscn  river.gd  water.tres  water_ripples.gd
                          surf.gd/.tscn  scrolling_field.gd  sand_marks.gd/.tscn
                          grass_bend.gd  shader_noise.gd  ground_brush.gd
                          moon_shade.gd  bake_moon_shade.gd/.tscn
                          vegetation.gd  grass_field.gd  flora.gd  flora/ (woods_grass,
                          dry_grass, tower_grass, seagrass .tres)
                          branch_pattern.gd  branching_growth.gd  rock_material.gd
                          scatter.gd  scatter_kind.gd  scatter_placer.gd  scatter_cell.gd
                          distant_trees.gd  prop_mesh.gd  tree_lods/
                          scatter/ (tree and ground-prop resources)
                          plain_maker.gd (writes the maps from world/layout.tres)
                          authoring/  bake_trees.gd  README.md (behind a .gdignore)
                          maps/  height.exr  colour.png  ground.png  terrain.tscn
                                 map.png  desert.png  moon_shade.png
             world_layout.gd  world_biome.gd  layout.tres (the placeholder plane's biomes)
             blocks/      block.gd  stone  sand  grass  wood (.tres, the grounds' paint)
             places/      city  mesas  hills  mountain (.tscn, scenes of blocks)
             library/     wisps  husks  wraiths  warband  golems  great_golem (.tres, the
                          encounters)
             tower/       tower.gd/.tscn  tower_building.gd  tower_shaft.gd  tower_lift.gd
                          tower_station.gd/.tscn  tower_gathering.gd  resident.gd/.tscn
                          tower_floor.gd
                          library/  second.tres  third.tres  fourth.tres
interface/   skin_maker.gd  skin.tres  sand.tres  palette.gd  layout.gd (the one plan of the
             panels)  widgets.gd  focus_keeper.gd  hover_focus.gd  pad_pointer.gd
             silhouette.gdshader  colour_vision.gdshader  marks/ (the theme's SVG shapes;
             spells/ the marks of the Principia, the elements and the shapes, SOURCE.md)
             widgets/ (PanelLayout, PanZoom, SkillChart, SkyChart, PortraitStudio, Face,
                      SpellStudio, SpellIcon, MarkGlyph,
                      LifeBar, ChargeBar, SoraCounter, Badge, PromptButton, KeyCap,
                      Hairline, FitLine, TwinMoons, SectionHead, FallingStar,
                      WordGlow, Headline, CharacterProfile, RulesText, Glossary, ConfirmBox)
             world/       hud.gd/.tscn  party_row.gd  spell_bar.gd  foe_bars.gd  foe_bar.gd
                          boss_bar.gd  lock_mark.gd  map.gd  map_mark.gd
             screens/     title.gd/.tscn  title_stage.gd/.tscn (the set the title stands
                          before)  title_sand.gdshader  title_chart.gdshader
                          horizon_flair.gdshader
             panels/      page_frame (the page every panel of the Tower stands in)  party
                          tower  rest  lift  service  recruit (whose place a recruit takes)
                          new_game (the new-game page) (.gd/.tscn)
             pause/       pause.gd/.tscn  menu_tab.gd  tab_strip.gd  settings_window.gd/.tscn
                          tabs/  sheet (the Party page)  inventory  journal  grimoire  map
                                 skills  system (.gd/.tscn)
                                 flip_card.gd (the Party page's cards)
             saves/       save_browser.gd/.tscn  saves_page.gd
             settings/    page.gd  sound  looks  keys  access (.gd/.tscn) — shared by System
                          and the title's settings window
             dialogue/    conversation.gd/.tscn  bust.gd/.tscn
quests/      quest.gd  quest_stage.gd  quest_set.gd  quest_watch.gd  set.tres (every quest)
             library/     canyon_band (.tres, a placeholder quest)
dialogue/    line.gd  dialogue.gd
             library/     greeting  banter_road  banter_rest  lift_small_talk  lift_silence
                          (.tres, placeholders)
addons/      ground_painter/  plugin.cfg  ground_painter.gd (the editor's ground painter)
assets/      fonts/       Spectral (Regular, SemiBold, Italic)  Zilla Slab (Bold, Medium)
                          Cinzel (variable)  Cinzel-Black.otf  Uncial Antiqua
             audio/       the CC0 placeholder stings, tracks and beds, and the moves'
                          sounds made here + SOURCE.md
             shaders/     spark  lurking_shadow  night_sky  water  water_stars  rim  wet
                          vignette  grass  meadow  grass_canopy  ground  rock  foliage
                          tree_impostor  shadow_proxy  flap  trail  grayscale (.gdshader)
                          noise  wind  swash  water  night_sky  rock  blade  paint  dressing
                          sight  smoke  moon_shade  terrain_relief (.gdshaderinc, shared)
                          ripples  sand_marks  grass_bend (.glsl, the scrolling fields)
                          effects/  effect.gdshaderinc  effect_surface  effect_sprite
                                    effect_ribbon (.gdshader)
             models/      mixamo/  xbot.glb  mixamo_bones.tres  SOURCE.md  moves/ (shared clips)
                          moves/  universal_animation_library(_2).glb  rigify_bones.tres
                                  unreal_bones.tres  SOURCE.md (Quaternius's clips)
                          wildlife/  fish_a/b/c.glb  frog.glb  SOURCE.md
                          beasts/  horse.glb  wolf.glb  stag.glb  SOURCE.md (Quaternius's
                          animals: the placeholder mount, companion and shape)
                          weapons/  sword_1handed.gltf  SOURCE.md (KayKit's sword, the
                          placeholder weapon)
                          buildings/  kaykit/  SOURCE.md
                          nature/  kit/ (Quaternius trees and plants)  scans/ (Poly Haven rock
                          and wood scans)  SOURCE.md (every file's origin and licence)
             textures/    limestone/    marble_cliff_04 (_diff, _nor_gl .jpg)  SOURCE.md
                          effects/      noise.png  shapes.png (generated: four grey pictures
                                        a sheet, one a channel)
                          portraits/    the companions who have art, player_male
                                        player_female (_portrait.png; no longer shown, kept
                                        for Roberto to delete)
                          placeholder/  face_ally.png  face_husk.png  face_wraith.png
documents/   SOURCE.md (the design, Roberto's)  ARCHITECTURE.md  ROADMAP.md
             TERRAIN.md (the heightmap guide)  .gdignore (kept out of the game's resources)
             references/  Class Cards (PT BR).pdf and books on game architecture
tests/       run.sh  probes/  (the committed probe suite, §22)  look.sh  looks/  hook.gd (the
             TestHook autoload, which adds a run's script)  doccheck.py  strings.py
             walk_reach.gd (where a walker can go on a heightmap; kept for Roberto's own
             terrain, nothing runs it on the flat plane)
locale/      messages.pot (the string table, §17b)
```

The fight of turns left no folder behind: the battle, its actions, its interface, the rules,
the Conditions, the elements and the result screen are gone (Roberto, November 2026), and the
local branch `turn-based` keeps the last commit that had them.

---

## 24. Reading the code itself

There is no script index here any more. Every function in the project carries a brief comment line
directly above it (the house style, enforced by the godot mode's audit script), so what a script
does is written beside
the script and cannot drift from it. §23 says where each file lives; the file says what it does.

What stays in this document is what no single function can say: the shape of the layers, the
contracts between them, the decisions and why they were made, the flows that cross several files,
the authored numbers, and the traps. **If a paragraph here only restates one function, it belongs
above that function instead.**

Check it with `python3 tests/doccheck.py`, which reports every path, class, member and call this
document names that the codebase no longer backs.
