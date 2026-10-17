# Black Skies White Sands — Architecture

The map of the game: every layer, every system, and the contracts between them. Read `CLAUDE.md` for
how we work and the `godot-developer` skill for the house style; this document describes what exists.
**The design is `documents/SOURCE.md`** (Roberto's), the single source of truth for gameplay since
October 2026. `documents/ROADMAP.md` is what is built, in order, and what is not.

**The code follows SOURCE.md** since the `[Progression]` branch (October 2026), which rebuilt the
fight and the sheet to it: one Action a turn and a follow-up, four pools spent across fights, an
Identity in place of Classes and Archetypes, the web of principia, a roster of twenty and the
Dreamer. GAME.md, KITS.md and CHARACTERS.md were merged into SOURCE.md and deleted (they are in git
history before `e195335`); a citation of them left here or in a code comment ("GAME.md, Elements")
marks a system that rework did not touch, and points at the older design it was built to.

**What belongs here, and what does not.** Every function in the project carries a brief comment line
directly above it, so what one function does is written beside it and cannot drift. This document is
for what no single function can say: the shape of the layers, the contracts between them, the
decisions and why, the flows that cross several files, the authored numbers, and the traps. A
paragraph that only restates one function belongs above that function instead. `python3
tests/doccheck.py` reports anything here the codebase no longer backs.

Godot 4.8 (dev 7, since the `[Update]` branch of October 2026), GDScript only. The world, the
tower and the battle are 3D (Forward+), measured in metres; every interface is a 2D
`CanvasLayer` over them, stretch mode `canvas_items` at a 1920×1080 reference.

---

## 1. The game

A fantasy RPG on a white-sand desert under a black sky.

- **Overworld.** The player walks the Dreamer across a 3D continent seen from a low camera behind
  the party that they turn and tilt, framed the way Elden Ring frames its rider: the white desert
  round the tower, rocky mountains off to its left cut by trails, and a Mediterranean forest beyond
  them, the whole continent standing over the sea on limestone sides the way the Amalfi Coast
  does, and coming down to it only where sand meets it. The party jumps, dashes (in the air too), runs, slides and swims, and
  lingers when the leader stands a while. The Dreamer sets out with three of the Humans; for this phase of development every
  other companion waits on the roster at the tower and nobody stands in the world to be met
  (GAME.md has recruits in the sands and NPCs who talk and serve, and the scenes for both exist). Packs of Nightmares wander or patrol, see the party in a cone and run it
  down, and in the mountains some lie in wait disguised as boulders.
- **Battle.** Touching a pack starts a turn-based fight right there, in the manner of Clair
  Obscur: Expedition 33 — the party in a line on one side, its enemies in a line on the other, the
  camera close over the acting character's shoulder with the commands on a screen standing beside them. Turns go by
  Dexterity; a turn is **one Action, Defend or an item**, and an Action that bursts an element or
  Breaks a Nightmare earns **a follow-up**. Actions cost **Power**, and **Essence** turns one into
  its **empowered form**; **Guard** is a few barriers, each taking three quarters off one blow and
  spent by it. All three, and Life, are pools spent across fights: half of what a fight cost comes
  back after it, Defend wins a little back in one, and rest refills them.
  Elements leave **stacks**, three at most, and a
  fourth **bursts** them all into a blow and a Condition at a level; a Nightmare's **poise** worn
  away, above all by bursting what it is weak to, **Breaks** it; a fall **scars**. Nothing is
  rolled but criticals, and there is no escape.
- **Tower.** A building of ten floors standing in the world, walked into and up by its stairs
  and a lift with no scene changing, after Elden Ring's (§16). Resting there refills
  every pool and mends every wound; there are no days and no omens (Roberto, October 2026:
  companions are found in the world, their quests done and then recruited). The party is chosen
  here.

Everything drawn is a placeholder — Mixamo mannequins and capsules (`Avatar`, §18), boxes,
cylinders, a generated continent (§15a), and free (CC0) trees, plants and rock scans standing in
for Roberto's meshes (§15a, `assets/models/nature/SOURCE.md`) — except the character portraits,
the night sky and the title lettering. Every number is a placeholder, and so is every name that is
not in SOURCE.md.

---

## 2. The shape of it

```
  core        GameState · SaveManager · SceneManager · AudioManager · Settings · PauseMenu
              SaveData (the save) · State/StateMachine
      |
  interface   Title ──▶ Overworld (a Battle is staged inside it, then struck; the Tower stands in it)
      |
  world       Terrain · Outcrops · Scatter · PlayerBody · FollowerGroup/Follower
              EnemyGroup · Npc · NpcHost · Pickup
  world/tower Tower · TowerBuilding · TowerLift · TowerStation · Resident, a building in the world
      |
  battle      Battle: Formation (two lineups) · TurnCycle · PlayerController · ActionRunner
              BattleCamera · Tactics · Intent · Encounter · BattleRequest/Result
              elements: Element · ElementDose · ElementBrew · ElementBurst
      |
  characters  Entity (an Avatar body) · Character · Nightmare · Race
              web: TraitWeb · Principium · WebNode · WebTrait
              Rule → Passive, Condition
      |
  items       Article → Consumable, General, Mystic, KeyItem, Ring · Item · Inventory
      |
  actions     Action → Ability, Use ──▶ Order ──▶ Outcome
```

**The dependency rule**: each layer knows only the layers below it. `battle/` never reaches into a
save, nor into `GameState`: a `BattleRequest` goes in (the host sets `Battle.request`, carrying the
party, their bag and what a loss costs) and a `BattleResult` comes out (`ended`, which the host
folds into the run with `GameState.finish_battle()`). `world/` knows `core/` and the autoloads; the
world hosts a battle through its public pieces — `hosted`, `request`, `FOOTPRINT` and the `ended`
and `dismissed` signals — and never touches its internals.

**Every scene runs standalone.** `battle.tscn` fights its exported `allies` against its exported
`foes`; `overworld.tscn` calls `GameState.start_run(GameState.new_run())` when no run exists,
and a fresh run starts inside the Tower, so running the world is how the Tower is run. A battle run alone adds
`world/night.tscn` (sky and moon) and a flat `Terrain` (`world/terrain/terrain.tscn` with no
heightmap) itself; a hosted one borrows the world's. This is how everything is tested, and it is
worth keeping.

**The loop.** Title → who you are → World → walk up to recruits and packs → the fight, where it was
met → ResultScreen → back to walking (or home, after a defeat) → through the Tower's door (party,
rest, up its floors) → out again. The pause menu sits over all of it.

---

## 3. The decisions everything is built to

| Decision | Choice |
| --- | --- |
| Design source | `documents/SOURCE.md`, which merged GAME.md and the drafts. Anything the obsolete RPG document had that GAME.md does not is gone: areas, reach, positioning, hazards and field reactions, Move, armaments, armors, amulets, throwing, Guard, escape, battlefield events, the old kits |
| Exploration view | An angled follow camera low enough to show almost to the horizon, which the player turns and tilts round the party with the mouse (its pointer hidden while exploring) or the right stick; movement is always screen-relative |
| Battlefield | Two lines 12 m apart, each bowed back up to 2 m in its middle (the enemies' 1 m), 4 m between neighbouring enemies and 6 m between allies (more for a bigger body), on a 20 × 24 m footprint |
| Battle view | The camera is always tied to a character and moves with what the player is doing (Roberto, September 2026, after Clair Obscur and Persona): close over the acting ally's shoulder, in the closest shot that keeps every enemy and their plate clear of the command screen beside them, and swinging round behind them to keep a single aimed enemy straight ahead; back over the shoulder, leaning at the target, as an action plays; in front of an acting enemy from the party's side. The menus never cover an enemy or their plate. The look is the interface's own language, sky and sand (§17), portraits and sliding cards |
| Commands | A menu on a screen standing in the scene just right of the acting character, after Expedition 33: pages of four entries, one a wide card — **Actions** (a second page of them once a Character has more than four) and **Items** — with **Defend** at its foot. There is no Attack. Nothing on it takes the keyboard focus, and a keyboard and a controller can do exactly the same things (Roberto, October 2026): **1 2 3 4, or Square Triangle Circle Cross, take up the entry in that slot**, and the same key again commits it; left and right (A D, the D-pad, the stick) turn the page; up and down look from one entry to the next, the keywords of the one looked at explained beside the page, and scroll the bag past four; **Empower** (Shift, L2) turns every card into its empowered form, priced in Essence too, and back; **Defend** is Space or R2. Every key is named beside what it does, in the words of whichever device was last touched. Once a card is taken, the whole screen steps aside: **only the aim is left**, with the camera drawn in close behind the actor, and nothing of what the action would do is shown. The button names stand in for icons until those are drawn |
| Targets | **Q and E (Circle and Cross) are the battle's Cancel and Confirm** (Roberto, October 2026, so they work the way a player expects): Confirm takes up the card looked at and, once one is held, commits it; Cancel lets it go. Once an action is taken up, **left and right walk the aim** from one target to the next; a red mark on the chest of whatever it lands on (moonlight on a friend); **the action's own slot key again commits it** too, another slot's takes that one up instead, and down lets it go. **The camera stays on whoever's turn it is**: there is no watching another ally. The acting ally readies the action in a looping pose and turns to face the target. The mouse points through the enemies' plates and the party's cards, never the 3D bodies |
| A turn | One Action, Defend or an item (SOURCE.md, Actions); an Action that bursts an element or Breaks a Nightmare earns one more, a follow-up, and Branching a critical too. A reaction earns nothing. The turn ends as soon as it is spent |
| Turn order | Rounds sorted by Dexterity; everyone acts once a round, shown across the top |
| Fundamentals | Life `30 + Strength × level`; Guard `1 + Dexterity` barriers, each taking three quarters off one blow and spent by it; Power `3 + Intellect`, paying Actions; Essence `3 + Psyche`, paying empowered forms. All four are pools spent across fights: after one, each gets back half of what it lost, rounded up; Defend restores a Guard and a Power; rest refills all (SOURCE.md, Fundamentals) |
| Elements | Laid on enemies only. Three stacks at most, doing nothing until a fourth bursts them all: a triangular blow and the element's Condition at a level that wears down a turn — **on the burster when it is a boon, on the target when it is a harm** (Roberto, October 2026); bursts go left to right and chain; some actions spend stacks instead. The ten Conditions the elements leave are the only ones there are, save a character's own |
| Falls | A fall scars an attribute rolled at random (two for a Revenant); scars stay until a healer takes them; a fourth fall costs a companion (by difficulty) and sends the Dreamer home |
| Encounters | Packs wander or patrol, see in a cone and chase; touching starts the fight where it happens. No ambush (dropped, September 2026), no escape |
| Party | The Dreamer and up to three companions; everyone else waits at the tower. For this developmental phase every companion is on the roster from the start (§13) |
| Growth | An Identity (two affinities, starting attributes, a Passive and four Actions) for each Character, and one web of principia for everyone, two Trait points a level from 0 to 20 (§13) |
| Gear | Up to five rings each; armament and armor are part of a Character's outfit |
| Terrain | One heightmap in metres (a float EXR) and one ground map whose alpha is the region (desert, mountains, forest); a fight lies over the ground as it is (§15a) |
| Dressing | Trees, plants, roots and boulders are placed by rules from the ground map in cells streamed round the party, each model one `MultiMesh` a cell, in the manner of Horizon Zero Dawn's procedural placement; nothing of it is saved (§15a) |

---

## 4. Autoloads

Registered in this order in `project.godot`; order matters because later ones use earlier ones.
The last, `TestHook` (`tests/hook.gd`), is not the game's: it adds the script a test run names
and does nothing otherwise (§22).

### GameState — `core/game_state.gd`

The live run and the bridge between scenes.

| Member | Meaning |
| --- | --- |
| `save_data: SaveData` | The run in progress (also the save payload) |
| `battle_request: BattleRequest` | The fight about to be fought, or `null`; `in_battle()` asks whether one is staged |
| `result: BattleResult` | What the last battle returned |

It starts and ends runs (`start_run`, `new_run`, `begin_journey()` from New Game, which saves at
once so the journey is listed from the start, and `end_journey()` for a Dreamer fallen on Dusk),
rests everyone (`rest()`), holds the battle in flight (`start_battle`, `finish_battle`), and loads
the authored libraries the New Game page and the tower ask for. **Saving**: `save_game(kind,
picture)`, `quick_save()`, `autosave(forced)` and `load_save(path)`; `can_save()` says whether the
run may be saved now (a run going, no fight staged, no scene loading, and somewhere to name), and
`place_name()` names where the party stands, from the scene's own `place()` (the overworld's
region, `Overworld.PLACES`, or "The Tower" while the party is inside it — placeholder names). It
counts the run's **play time** while a scene with a `place()` is up, under the pause menu too.
**Crossing into another area saves on its own**: walking over the Tower's threshold either way
(`Overworld._cross_threshold()`) or from one region of the world into another autosaves, no sooner
than `AUTOSAVE_GAP` (30 s) after the last, and so does a night's rest at the tower. Each call says what it does above itself in
`core/game_state.gd`.

### SaveManager — `core/save_manager.gd`

**Saves after Baldur's Gate 3** (Roberto, October 2026): any number of them, kept in **journeys**,
one for each journey begun from New Game and named on the lists by its Dreamer. A journey is a
folder, `user://saves/<journey>/`, the journey's name the moment it began in hexadecimal and a
random tail (`new_journey()`); a save is `<kind>-<unix ms>.json` in it, so how and when it was made
are both in its name (the moment never shared by two saves of any kind, `_stamp_taken()`, or two
made in the same millisecond list in no fixed order), with a picture of the moment beside it (`<same>.jpg`, 384 px wide, taken by
`capture()`; the pause menu takes it as it opens, so it shows the world without the menu). The
kinds are `SaveEntry.Kind`: **MANUAL** (made on the Saves page, all kept), **QUICK** (the quick save
key, the last `QUICK_KEPT` 3 kept) and **AUTO** (crossings, rests and New Game, the last
`AUTO_KEPT` 3 kept), the oldest let go as a new one lands (`_prune()`). `VERSION = 11`.

`save(save_data, kind, place, picture) -> SaveEntry` (a run with no journey is given one),
`load_save(path) -> SaveData` (the run knows its journey by the folder), `delete(path)` (its
backup and picture too, and the folder once it is empty), `delete_journey(journey)`, and for the
lists `entries(journey)` (every save of one journey or of all, newest first), `journeys()` (the
one played last first), `latest(journey, kind)` and `describe(path) -> SaveEntry` (`core/save_entry.gd`:
journey, kind, when, play time, place, leader, level, difficulty), read from the file's fields
alone without rebuilding a run, and remembered until the file changes (`_stamp_of()`: its time and
length). **A journey ends** when its Dreamer falls on Dusk: `end_journey()` writes `ended.json` in
its folder, and its saves stay listed but none of them loads (`SaveEntry.playable()`).

Every write goes through **`AtomicFile`** (`core/atomic_file.gd`): the text goes to a `.tmp` file,
the file it replaces (if any) becomes the `.bak`, and only then does the new file take the name, so
a crash or a full disk mid-save leaves nothing half-written. A save whose file will not parse is
read from its `.bak`, with a warning; one refused for its version is not, since its backup would be
an older run. Settings are written the same way. Shape in §14.

### SceneManager — `core/scene_manager.tscn`

A `CanvasLayer` at layer 128 holding a black `ColorRect`. `go_to(path, fade)` fades out over a
time (`FADE_TIME` 0.25 s unless the caller asks for longer, as the title does), shows **the twin
moons glowing at the bottom right of the black** while the scene loads (`%Moons`, a `TwinMoons`
with `glow`, in place of the word "Loading…"; Roberto, October 2026; a first load compiles what
the world draws, three to five seconds on an M4, longer from the editor), swaps the scene, waits
two frames, fades back, and ignores calls while `busy()`. **The scene's files load on a worker thread**
(`ResourceLoader.load_threaded_request()`, polled a frame at a time), so the window keeps drawing
and answering while they do: the world takes about 3.6 s to arrive, of which 0.66 s is its files
(now off the main thread), 0.07 s instancing, 1.2 s its `_ready()` (the terrain, mostly) and 1.6 s
its first frame (shaders compiling); only the last three still hold the main thread; **a scene that cannot be loaded says so** on the black
("Could not load …", `FAILED_HOLD` 3 s) and pushes the error to the Output, rather than leaving
the screen black. Routes:
`TITLE` and `WORLD` (the Tower is in the world, §16). `swap(rearrange)` fades out, calls
`rearrange`, and fades back without changing scene — the world stages and strikes its fights with
it — and waits its turn instead of dropping when a fade is already running.

### AudioManager — `core/audio_manager.gd`

Creates the `Music` and `Sound` buses at runtime and plays through 8 voices. `play_sound(key)` resolves a
`Dictionary[StringName, AudioStream]`; an unmapped key is silently skipped, so every call site can
exist before its audio does. The voices go round-robin, so a ninth sound cuts the oldest, and **a
key asked for twice in one frame plays once** — a blow landing on four foes would otherwise stack
four copies louder and take half the voices. Keys in use: `hit`, `crit`, `fell`, `turn`, `pick`, `shift`, `weather`,
`gather`, `raise`, `rest`, `won`, the moves' `jump`, `land`, `dash` and `slide` (a loop, one of
`LOOPING_STINGS`, which a walker plays on a 3D voice of its own for as long as it slides), the
interface's (below), plus `play_music(&"title")`.

**Every interface sounds, and no screen has to remember to.** The manager listens to the tree
from `_enter_tree()` (an autoload enters ahead of the pause menu and of every scene; from
`_ready()` it would miss the buttons those are born with) and wires every control that joins it
(`_on_node_added()`): a button sounds when pressed, a picker when an item is chosen, a row of tabs
when turned, a slider as it moves, and every viewport's focus as it moves (`gui_focus_changed`,
the battle's `Board` included) — only when the player's hand moved it (a key, a button or a stick
within the last frame, `_input()`), so a menu setting its own focus as it opens is silent, and a
click, which moves the focus and presses at once, sounds as the press. The sounds: `move` (the
focus, a look, an aim, a slider), `confirm` (the common press), `back`, `page` (a page or a pocket
turned), `open` and `close` (the pause menu, the settings, the title's menu), `refuse` (anything
that could not be done), and one each for what is unique: `defend`, `empower` and `empower_off`
(the toggle, and `empower` again when an empowered action goes off), `equip` and `unequip` (a
ring on or off, a ring raised a tier, a key bound), `use` (an item, the Tonic), `save`, `start` (a
run loaded or begun), with `raise`, `rest` and `gather` kept for a level taken or a floor raised,
a rest or a heal, and a purchase. **A press's own sound takes the common one's place**: a button
may name its sound (`give_sound(button, key)`, as every Shut and Back does), or its handler may
play one (`play_press(key)`); the common press waits for the end of the frame
(`_common_press()`) and is dropped when anything else of the interface has sounded by then.
Whatever takes keys without a button (the battle menu's slots, pages and aim, the pause key,
the conversation) calls `play_press()` or `play_sound(MOVE_SOUND)` itself. `last_press` names
the last one played, which the probes read (a headless run has no audio clock, so a voice never
stops "playing"). All fifteen are synthesized stand-ins (`assets/audio/SOURCE.md`).

**Music crossfades.** Two players take turns: `play_music(key)` hands the new track to the idle one,
raises it from silence over `FADE_TIME` (1.5 s) while the other falls, and stops the loser at the
end; a repeat of what is already playing is still ignored. `fade_music(seconds)` takes the music down
without replacing it — what the victory beat uses — and `stop_music()` cuts both at once.

**Ambience beds** run the same way on a second pair of players, on their own `Ambience` bus (sent
into `Sound`, so the Sound volume governs them) at
`BED_LEVEL` (−12 dB) under everything else, crossfading over 2.5 s: `play_ambience(&"sands")` in the
world, `&"tower"` on both tower floors, `&"battle"` in a fight, and `play_ambience(&"")` anywhere that
wants silence (the title), which fades the bed out. The world picks its bed by the region under
the party (`Overworld.BEDS`: `sands`, `mountains`, `forest`), checked every `BED_CHECK` (0.5 s)
and changed only once the region is well past halfway, so a walk along a border does not flicker.

**The pause menu muffles, it does not stop.** The AudioManager runs through a pause
(`PROCESS_MODE_ALWAYS`), so the music and the bed play on behind the pause menu, and the menu's
own sounds are heard. `muffle(true)` (the pause menu calls it on opening and `muffle(false)` on
closing) eases a low-pass (`MUFFLE_CUTOFF`, 520 Hz), a drop in level (`MUFFLE_DROP`, −5 dB) and a
small room's echo (`MUFFLE_ECHO`) onto the `Music` and `Ambience` buses over `MUFFLE_TIME`
(0.35 s), as if heard through a wall; the effects are switched off again once cleared, so they
cost nothing unheard.

**Footfalls** are per material. `GROUNDS` names the surfaces (`sand`, `stone`, `grass`, `water`) and `TREADS` how many
variants each has; `get_footstep(ground, index)` hands back one, cycling by index rather than rolling, so a
walk sounds the same twice. `Walker` counts stride distance, and every `STRIDE` (2 m) rays straight
down, reads the collider's group against `GROUNDS` — the tower floors are in `stone`, and on the
terrain the ground map decides (`Terrain.footing_at()`: rock or the mountains' scree is `stone`,
thick life is `grass`, the rest `sand`) — and falls back to its own exported `ground`; a walker wading more than 8 cm
deep (`WADE_HEARD`) splashes instead (`water`), before any ray. It plays through an
`AudioStreamPlayer3D` it makes the first time it needs one, so followers are heard where
they are, and a walker never pays for the node until it takes a step.

**Placeholder audio is in the game.** `PLACEHOLDER_STINGS` / `PLACEHOLDER_TRACKS` name one file per
key under `assets/audio/`, loaded on `_ready` **only for keys nobody has filled**, so anything Roberto
sets in the inspector or in code wins. The stings are **CC0** cuts from Kenney's free packs; the
ambience beds are **synthesized placeholders** (a script, not a library: seamless by construction,
which is what a looping bed needs; the mountains' is a hollow wind, the forest's leaves and birds); the music is four **CC0** pieces from OpenGameArt, one per place — `title` (*Fantasy: Rising Moon*),
`hub` for the tower and its floors (*Tragic Ambient Main Menu*), `world` for the sands
(*Lonelyhood*) and `battle` (*Medieval: Battle*) — real compositions, not the looping jingle that
had to be muted. `AudioManager.play_music()` ignores a repeat of what is already playing, so moving between
places never restarts a track, and the world puts its own back when a fight is struck.
`assets/audio/SOURCE.md` records every file's origin and the libraries worth raiding next.

### Fonts

Three voices, all under the SIL Open Font License 1.1 with their licence texts in `assets/fonts/`,
and every one of them reaches a control through the theme (§17, the interface's look), never a
node: **Cinzel** (the variable face at its plain weight, 400, spaced) for the few words a whole
screen turns on — a page's name, the round, Victory — and **Cinzel Black** for the title lettering
alone; **Zilla Slab**, bold and medium, for names, numbers, keys and every button, after the class
cards; and **Spectral**, regular, semibold and italic, for everything read. Swapping a face is one
line in `SkinMaker`. **Two things the engine does not do with a face as asked** (found in October
2026, measuring candidates for the title): an axis named by its four letters as text, `"wght"`,
is silently not taken (its tag, `TextServer.name_to_tag()`, or its long name, `"weight"`, is), so
the display face was asked for 600 from the start and always drawn at 400; `SkinMaker._varied()`
now hands axes over by tag, and `DISPLAY_WEIGHT` says the 400 every page has been seen and judged
in, 600 being one number away should Roberto want it. And the slab's tabular figures (`tnum` on
`Kit.figures`) reach only text that holds a letter: the face registers them under the Latin script
alone, and a line of digits by themselves is not Latin to the shaper, so a number standing alone
keeps its proportional figures (its GSUB table, read directly: `tnum` under `latn`, only `zero`
under the default script).

### Settings — `core/settings.gd`

`user://settings.json`: three bus volumes, the language (§17b), fullscreen, window size, the
Accessibility page's (`colour_vision` and `vision_strength`, laid on by `apply_vision()`;
`screen_shake`, `hit_stop`, `keep_running`, `invert_turn`, `invert_tilt`, the plain switches set by
`set_switch()`), how fast the mouse
and the right stick turn the camera (`camera_sensitivity`, a share of the usual speed from a quarter to double,
set on the Controls page and read by `WorldCamera`), the **graphics options** (`graphics`, an
index for each of `Graphics.OPTIONS`; below) and the key bindings.
A binding saved under an action since renamed is read under its new name (`RENAMED_ACTIONS`:
`slide` became `dash`). `rebind(action, event)` erases that action's events and seats the new one; `clashes(action)` reports a
duplicate binding; `reset_bindings()` reloads the project map. Emits `changed()`. `BattleCamera.jolt()` obeys `screen_shake`.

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
| Vertical sync, Frame rate limit | Off, On; Unlimited, 30, 60, 120 | `apply_pacing()` |

**The tiers.** Low: 648 lines, FXAA, short shadows, distance fog, less drawn. Medium: 864 lines,
SMAA. High: 1080 lines, the volumetric haze, short contact shadows, everything drawn. Ultra: 1296 lines scaled with
MetalFX where there is Metal, anisotropic 16x, and the engine's heaviest lighting — **which is
what "ray tracing" comes to in Godot 4.8**, whose renderer has no hardware ray tracing: `sdfgi`
(light bounced off the world — the moon off the white sand into what stands on it, and into the
haze), `ssil` (light bounced between near things on screen), `ssr` (the world mirrored in what
is glossy: the mannequins' steel) and ambient occlusion. Low is the default (Roberto's call, so
the game runs while he debugs).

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

**`GameEnvironment` (`world/game_environment.gd`) is the one place a graphics option reaches the world.** It is the script on
every `WorldEnvironment` (the shared night), holds an exported `lamp` and `hazy`, and
on `_ready` and on every `Settings.changed` pushes the options at the environment, the moon and
the renderer (`apply_settings()`, the table above). The shadows' reach is a share of what the
scene was authored with, and the haze is switched only where the scene had it (kept in the
environment's own meta, since every scene that wears the night shares the one resource). The authored environments carry the richer look — SSAO, bloom, ACES
tonemapping and a touch of contrast and saturation — and the toggles only switch parts of it off.
It also lays the place's **vignette**: a `CanvasLayer` at layer −1 (over the 3D, under every
interface) with a `ColorRect` running `assets/shaders/vignette.gdshader`, its strength and tint
exported per environment (`vignette`, `vignette_tint`; 0 lays none). Its layer is `shade`.
Nothing is painted over the picture: the painted look (a Kuwahara filter) was retired in the
graphics pass that brought the rock and the grass up, because it smeared exactly the detail they
add; the paint is laid on the surfaces instead (the brushwork, §18).

### PauseMenu — `interface/pause/pause.tscn`

Layer 64, `PROCESS_MODE_ALWAYS`, so it runs while `get_tree().paused` is true. It says when it
opens and closes (`shown`), which every `PlayerBody` holds still on (`Hold.MENU`). The quick
save and quick load keys answer here, the menu open or not, with a passing line at the top
(`say()`). Details in §17.

---

## 5. The action pipeline

Every action in a battle goes through one pipeline, and nothing else mutates the fight.

```
Action.orders(actor, battle, empower) -> Array[Order]   what could be done, plain or empowered
order.action.outcome(order, battle) -> Outcome           what it would do        (read-only)
Battle.commit(outcome)                                   hands it to the runner
ActionRunner.push(outcome)                               what actually happens   (the only mutation)
```

Because the same `outcome()` feeds the enemy's scoring, its declared intents and the real
execution, what is said can never disagree with what happens. An outcome that would change nothing is refused, so
neither the player nor the AI can spend Power on air. **Nothing in combat is rolled but critical
hits** (SOURCE.md, Actions): the Skills, their Tests and Contests and the d20 went in September 2026,
when Roberto cut them for simplicity; every effect lands, bent only by Guard, resistances and
immunities.

### Action — `actions/action.gd`

| Export | Meaning |
| --- | --- |
| `target: Target` | `FOE`, `FOES` (every enemy), `ALLY`, `ALLIES` (the whole party), `SELF` |
| `form: Form` | What kind of Action it is (SOURCE.md, Actions): `STRIKE`, `HEX`, `WARD`, `AID`, `CALL`, `SHIFT`. Traits answer to it (a Strike's crits, an Aid's reach); `form_of(actor)` may differ from the authored one (an `Echo` is the form of what it repeats) |
| `cost: int` | The Power it costs; `price(actor)` takes the actor's Confluence off (§7) |
| `attribute` | The attribute that drives it: its damage and mending scale by it, and a fall to it scars it |
| `pose: Pose` | How the actor plays it: `STRIKE`, `CAST` (the hand held out), or `AUTO` (a strike at a foe, a gesture otherwise) |
| `delivery: Delivery` | How it is acted out (§8): `MELEE` (the actor runs up and strikes), `RANGED` (it stays and looses something), `IN_PLACE`, or `AUTO` — in place when it is not hostile, in melee by Strength or Dexterity, at range by Intellect or Psyche. It changes nothing an action does, only how it is shown; `delivered(order)` reads it |
| `empowered: Action` | Its own empowered form, when it has one |

**Every Action is paid in Power, and Power is a pool** (SOURCE.md, Fundamentals): nothing refills
it at the top of a turn. Each Identity has one Action that costs nothing, so nobody is ever left
with nothing to do. **Any Action may be empowered**, for as much Essence as it costs Power, at
least 1 (`essence_cost()`): into its own `empowered` form when it has one, and otherwise in **the
default way**, half again as strong (`EMPOWER_SCALE`, carried on `Order.boosted` and
`Order.scale`) and laying a stack of one of the user's two affinities (`Battle.affinity_for()`,
rolled once a turn). A unit that may pays the Essence it is short of in Life
(`Entity.essence_reach()`), and one with Blood Magic pays Power in Life (`Entity.power_reach()`).
`orders(actor, battle, true)` offers the empowered orders, each naming this as its `base` and
carrying the Essence, and only when the actor has it; it also refuses what the actor's passives
forbid (`Entity.forbids()`, a keystone's price). `outcome()` is
`resolve()` plus the actor's rule riders, what the levels it wears take for acting (Spark's bite,
Vampirism's share of the damage it deals, §7), and every rule of the actor's shaping it
(`Rule.shape_outcome()`, §8). Hooks a subclass overrides: `targets()`, `resolve()`,
`delivered()` (the Item's is its effect's, a drink's in place) and `on_felled()` (what follows a
blow of its that puts its target down, queued by the runner as a reaction). `lent(order, action,
battle)` is what having another action done in this one's name comes to, which is how the Item
uses an article's effect and how an `Echo` repeats an Action.

### Ability — `actions/types/ability.gd`

**Every authored action is an `Ability`**: every Identity's four, every Action a web gift grants,
the Nightmares', every empowered form (a sub-resource of the action it belongs to), and the effect
an item has when used. It is told apart by data alone: `harm + attribute × might` for a blow and
`crit` for its critical chance, `doses` for the stacks it lays on an **enemy** (§7; an action aimed
at a friend lays nothing, whatever its data says), `mend` and `restores` for a pool it gives back,
and its `rules` text when written by hand (below).

A blow on a target is `(harm + attribute × might + the actor's bonus) × (1 + spend_bonus × the
stacks spent) × the verbs below × its Miasma × the target's frailty` (`damage_on()`,
`Entity.weathered()`), **and then it meets the target's Guard**. **Anything genuinely new** is
still a new `Action` subclass overriding `targets()` and `resolve()`, as `Use`, `Echo` and
`Defend` are.

**Guard is barriers** (Roberto, October 2026; it was a share of every blow): a unit has so many
(`Entity.guard` of `guard_whole()`), and **a blow that meets one loses three quarters of itself
to it and spends it** (`Entity.BARRIER_SHARE`). A strike, a splash, a burst, a creature's bite
and a Condition's answer are all blows; what burns or drains at the top of a turn is not; a blow
that `pierces` meets no barrier and spends none. **A blow meets Guard at one place, where it is
written into an outcome** (`Outcome.strike(blow)`, which every maker of a blow calls in place of
appending to `blows`): the blows of an outcome are written in the order they land, so the third
of an action knows the two before it claimed a barrier each (`Hit.barred`, `Hit.bar()`), and the
preview, the planner and the runner read the same numbers. It is also where a blow meets a
guardian's cover (Stand Before), a parry (`Hit.parry()`, with its riposte, which the runner
answers) and a share of a barrier given back to the striker. `OutcomeApplier` spends the barrier
as the blow lands (`Entity.spend_guard()`), `EntityState` carries the barriers through the
planner's play-out, and the planner counts a barrier spent as worth `Tactics.GUARD_WORTH` beside
the blow. What multiplied the old percentage multiplies what one barrier takes instead, never
past the whole blow (`Entity.barrier_share()`). Guard is a pool like the others, spent across
fights; a `shields` verb or Vanquish may raise it above its whole for the fight
(`PoolChange.shield()`). **The three quarters are Roberto's; the rest of the numbers are
placeholders.**

**The verbs kits are written in** are more exports on the same class, in seven inspector groups —
whom it suits, blows, how hard, elements, help, gifts, Conditions and features — each plain data
and off unless set, so an Action is authored in the inspector and never in code. The class's
header comment lists every one with what it does; it is the reference, and this document does not
repeat it. `EVERY` (9) stands for "all of them" wherever a verb counts. They grew from the old
kits' twenty to some seventy with the Identities and the web's gifts; the generator that wrote the
kits (below, §21) reads them by name.

A **`ConditionDose`** (`characters/conditions/condition_dose.gd`) is a Condition, the level it goes
on at (0 for its own turns), whether it goes on the user, and whether it grows; `change_on()` makes
the `ConditionChange`, which remembers who laid it (`by()`). **`Echo`** (`actions/types/echo.gd`)
repeats an Action already taken: by default the last one anyone else on the user's side took this
round (`ActionRunner.last_action_beside()`, never an item or another Echo), or the user's own last
(`own`), at a `share` of its strength — aimed afresh, in its plain form or, when it `empowers`, its
empowered one, through `Action.lent()`; with nothing to repeat it offers nothing. **`Defend`**
(`actions/types/defend.gd`) is what everyone may do with a turn instead of an Action: free, never
empowered, a barrier and a Power back. A hostile action aimed at a side where someone wears a
mirror (`Condition.reflect`, §7; `Entity.mirror()`) lands that share of itself on its own user
instead, once (`_turn_back()`), and whatever that bursts is the mirror's bearer's; one aimed by a
misdirected user (Mutiny) or first at a glamour (Qinoa's Glamour) lands on the user's own neighbour.

**Rules text is whole sentences** (`summary()`): an Ability's own `rules` when one is written —
translated as it stands, then filled from `rule_values()` by name (`{damage}`, `{driver}`,
`{laid}`, `{spent}`, `{bonus}`, `{purge}`, `{cost}`, `{essence}` … every name in `RULE_VALUES`) —
and otherwise one standard sentence for each thing it does ("Deals {damage} damage plus
{driver}.", "Lays {laid}.", "Takes one stack of the last element off each ally."). Each is one
entry in the string table. An Action empowered the default way reads its plain text with the
default's sentence after it (`Action.empowered_summary()`).

**Where this is heading.** The class is a fixed pipeline of optional verbs behind some seventy
exports: every new verb is an export, a branch and a sentence. It held the Identities and the
web, many of whose Traits act at other moments than an action's own resolution, by moving those
into the rule hooks (§8). If SOURCE.md keeps adding verbs, they should become a list of small effect
resources an action is composed of, each writing into the Outcome (ROADMAP.md).

### Use — `actions/types/use.gd`

The Item command (free, and never empowered: SOURCE.md, The turn; any of the party). The article used rides on `Order.option` (its path)
and `targets_for(actor, battle, option)` aims it: a potion or an elixir at an ally, an item with an
`effect` (a grenade, a mystic item) as its effect aims. A potion restores `amount × tier`; an
elixir puts its `boost` on for the rest of the battle (one Condition an article, made once and kept, `Consumable.lift()`, so a second drink changes nothing); an effect resolves free through `Action.lent()`, since the item pays.
The item is spent through a `Reward` marked `lost`. Tonics and key items stay in the bag, and a foe
has no bag to reach into.

### Order — `actions/order.gd`

`actor`, `action` (the empowered form itself when one is used), `target` (null for a whole side),
`free` (costs nothing: a granted action), `option`, and for an empowered form its `base` (the
Action as listed) and the `essence` it costs. `Order.on()`, `Order.everyone()`,
`empowered_from()`; `listed()` is what the player picked off the list.

### Outcome — `actions/outcome.gd`

| Field | Holds |
| --- | --- |
| `blows: Array[Hit]` | Hits on Life, each with the `attribute` a fall to it would scar; a burst's is `reflex` |
| `flows: Array[PoolChange]` | Pools drained or restored (Life, Power, Essence), with a note |
| `doses: Array[ElementChange]` | Element stacks laid, spent, cleansed or taken by a burst (`burst` holds how many burst) |
| `effects: Array[ConditionChange]` | Conditions gained or lost, a burst's at its `level` |
| `gains: Array[Reward]` | Items spent from the bag |
| `changes: Array[StateChange]` | What a feature or a gift keeps changed: a shape taken or left, a beast set on someone, a creature called or hurried on, a decoy set down, a unit delayed, an intent averted, a round rewound (§13) |
| `cost`, `essence` | The Power and the Essence it costs |

Queries: `kills()` (blows on a mount first, a fall endured counted), `expected()` (critical-weighted), `barren()`, `touched()` (everyone it lands
on, which the aim lights), `lines()` (what it does as text, for the probes).

---

## 6. The formation — `battle/formation.gd`

The battlefield is **two lineups** (GAME.md, Battlefield): the party at `x = −LINE_GAP / 2` in the
stage's own frame, its enemies at `+LINE_GAP / 2` (12 m apart, so the fight shows more of the
place round it), each side one beside the other along z, in roster order, spaced `SPACING` (4 m)
apart, the party `PARTY_SPACING` (6 m) so the close shot over one ally's shoulder shows no other,
and more for a bigger body (`stature`), and **bowed into a gentle arc**: the middle of a line
drawn back from the other side by up to `ARC_DEPTH` (2 m, `FOE_ARC` 1 m for the enemies), its ends
forward, the way a party stands rather than a rank on parade. `seat_of(unit)` is the
one rule for where anyone stands; `arrange()` puts everyone there at once, and `march_in()` walks
both sides on from where they stood in the world (or from the wings) and returns how long it takes.
Nobody moves during a fight; the fallen keep their places, a companion lying where they fell.
**A line longer than the stage is wide stands closer to fit it** (`LINE_SPAN`, 24 m: five allies,
with a creature summoned, stand 4.8 m apart). The Formation also stands the animals that fight
beside their owners (`escort()`; §13): a `Creature` a step behind and to one side of its owner's
seat (`ESCORT_BACK`, `ESCORT_ASIDE`; an ally's stands on their left, away from the camera, which
looks over their right shoulder), which takes no place in the line, walks on with its owner,
and leaps at whoever it is sent to bite and back (`pounce()`).

**Where a unit stands is never a rule.** There is no reach and no adjacency: any action can be aimed
at any living unit its `target` allows. `Battle.FOOTPRINT` (20 × 24 m) is the ground the two lines
need, which the world keeps dry, gentle and clear (§15).

---

## 7. Conditions and elements

### Conditions — `characters/conditions/`

A `Condition` is a `Rule` a unit wears, and its `wear` says how it goes:

| `wear` | Worn | Goes |
| --- | --- | --- |
| `TURNS` | For so many of **its own turns** (`turns`; 0 lasts until lifted) | Counted down at the start of the bearer's turn, after skips are read, so one that must last through the bearer's next turn needs `turns 2` |
| `LEVEL` | At a level, a burst's stacks | Loses a level at the end of each of the bearer's turns, gone at none |
| `TURN_END` | At a level | Gone when the bearer's next turn ends (Fracture) |
| `NEXT_ACTION` | At a level | Gone the next time the bearer pays for an Action (Confluence) |
| `THIS_TURN` | At a level | Gone the next time the bearer pays for an Action, or when this turn of theirs ends, whichever comes first — even one that landed during it (Momentum) |
| `KEPT` | At a level | Never: a counter kept for the whole fight until something spends it (Stanza) |

The enum is stored as its number in every Condition file, so it is **append-only**.

A Condition that lands during its bearer's own turn is spared that turn's end. A levelled one landing
on a unit already wearing it keeps the higher level. `bane` marks the harmful ones (what a cleanse
takes, what a burst puts on its target, and what a Human takes a level lighter), `skips` costs the
bearer its turn (Broken). What a levelled one does is its numbers times its level (`Entity.level_of()`):
`power_drain` (Power off the next turn's start), `cost_cut` (Power off the next Action),
`burn_share` and `glow_share` (a share of Life lost or healed at the turn's start), `guard_step`
(barriers the bearer's Guard holds whole: those a level adds arrive standing and go as it fades,
those a level takes do not come back), `harm_step` (a share of the damage the bearer deals), `leech_share` (a share of the
damage it deals, healed), `spark` (Life lost whenever it acts) and `sap` (Essence lost at the
turn's start).

**The Conditions are the ten the bursts leave, below, and no others** (Roberto, October 2026),
save **Broken** (§8), which is the Break mechanic and not a kit's to give, and those that belong
to one Identity (SOURCE.md, Characters): Drawn (Aeron), Mirrored and Mirrored Whole (Gwendolyn),
Dance (Illyas), Hold the Line (Danteros), En Garde (Velyar), Crow (Eldryn), Coiled (Nyrun),
Stand Before (Dorn), Pale Vow (Amphelise), Bond (Etheldred), Static (Ozydias), Inspired
(Neserettia), Harpooned (Mitros) and Misdirected (Qinoa) — §13. The rules probe reads the folder
and fails on any other file. An Action may still put one of the ten on outright, at a level
(`grants`), as Aeron's empowered Toriad gives Ether. An elixir's boost is the Item's own, a
Condition built for the article and never authored.

**Three things a Condition does answer to whoever laid it**, whom the bearer remembers
(`Entity.layers`, written when the Condition lands, `ConditionChange.land()`; forgotten when it
lifts; read by `laid_by()`, null once they have fallen):

- **`draws`**: every single-target hostile intent the bearer has declared turns onto whoever laid
  it (`Battle.draw_intents()` → `Intent.retarget()`, which works the step's outcome and forecast
  out again), both when the Condition lands and whenever the bearer declares while wearing it —
  a taunt (Drawn).
- **`reflect`**: an enemy's Action aimed at the bearer's side lands that share of itself on its own
  user instead, a mirror (Mirrored a half, Mirrored Whole all of it); one aimed at the whole side
  is turned back once, not once for everyone it would have hit.
- **`answer`**: an `Ability` whoever laid it follows every blow an enemy deals the bearer with
  (`on_struck()`), a strike of their own marked `reflex` so it sets nothing further off (Marked).

An `Ability` may also be aimed only at whoever wears a given Condition (`hunts`, §5).

### Elements — `battle/elements/`

An `Element` resource per element (`earth.tres` …), looked up by key through `Element.of()`, which
keeps each once loaded. **Elements are laid on enemies, and stacks do nothing until they burst**
(GAME.md, Elements):

- **At most three.** A combatant carries at most `Element.STACK_CAP` (3) stacks of one element, in
  the order its elements were first laid (`Entity.stacks`, an ordered dictionary; an element that
  comes to nothing leaves the row, so its next stacks go at the end). Stacks never wear off on
  their own.
- **The burst.** A dose that would take an element past three bursts every stack of it, those there
  and those laid, however many: a blow of the **triangular number** of the stacks (4 → 10,
  5 → 15, 6 → 21) times the burster's **unit** (their score in the element's `attribute`, halved:
  `BURST_SHARE` 0.5, at least 1), which meets the target's Guard as any blow does; and the element's Condition at a
  level of that many.
- **Who wears it follows its nature, and nothing else.** A boon (a Condition whose `bane` is off:
  Confluence, Ether, Vampirism, Dawn) goes to **whoever set the burst off**; a harm (Fracture,
  Blaze, Spark, Miasma, Entanglement, Night) to **whoever burst** (`Element.boon()`, read off the
  Condition, so no element can be authored against the rule). Light's burst strikes nobody: it
  heals its burster instead (`heals`). `Ability` lays doses only on a unit hostile to its user, so
  nobody lays an element on their own side; the rules probe checks all ten.
- **Order and chains.** `ElementBrew.of()` lands an Action's doses in the order the target already
  carries its elements, left to right, then any new one in the order the Action lays them, so a
  target with 3 Bolt and 3 Fire hit by an Action laying Fire then Bolt bursts the Bolt first. Each
  burst after the first on the same target deals half again the one before (`CHAIN_STEP`).
- **Resisted, weak.** A Nightmare `resists` an element at half its stacks, rounded down, and is
  `weak_to` another: each stack of it laid wears a point of its poise, and bursting it as many as
  the stacks burst (§8).
- **Pure, and written down in one place.** `ElementBrew.of()` works a laying out and changes
  nothing; `record(outcome)` writes it into an Outcome — the stacks, each burst's blow or mend and
  its Condition — so an action's own doses, a mirror's turned-back ones and a Leshy's thorns all burst
  the same way. `ElementBrew.bursting()` is the brew of bursting what a target carries on the spot
  (Detonate).

| Element | Burst Condition, on | Each level |
| --- | --- | --- |
| Earth | Fracture, target | A Power less at the start of its next turn; clears when that turn ends |
| Water | Confluence, burster | A Power off its next Action; clears once it acts |
| Fire | Blaze, target | 2% of its Life burned at the start of each turn |
| Air | Ether, burster | A barrier of Guard, standing |
| Bolt | Spark, target | 1 Life lost whenever it acts |
| Poison | Miasma, target | 5% less damage dealt |
| Bramble | Entanglement, target | A barrier of Guard lost |
| Blood | Vampirism, burster | 5% of the damage it deals, healed |
| Dark | Night, target | An Essence sapped at the start of each turn |
| Light | Dawn, burster (its burst heals the burster) | 5% of their Life healed at the start of each turn |

Each resource carries `condition`, `heals` (Light), `worth` (what a stack is worth to the planner)
and `attribute`. The percentages are
placeholders (GAME.md, Percentages). The reaction table of pairings (nullify, double, the old
bursts) went with the September 2026 rework; the burst is the one way elements pay out now.

---

## 8. Rules and the runner

### Rules — `characters/rules/rule.gd`

**`Rule`** is the one interface behind everything that bends a fight without being an action:
`Passive` (an Identity's, a Trait's and a ring's) and `Condition` both extend it. What they share
is on `Rule` — the name and its words, `hurt_scale` (how much harder blows land on the bearer:
Broken 1.5), `boost` (added to the bearer's attributes: Inspired, an elixir) — and **the hooks
for the moments of a fight**, each handing back an order-less `Outcome` that becomes a reaction
job, or nothing: `on_struck()`, `on_vanquish()` (the bearer put an enemy down), `on_felled()`
(anyone fell), `on_critical()`, `on_acted()`, `on_dosed()` (stacks laid), `on_turn_opened()`,
`on_turn_closed()`, `on_fight_opened()` and `on_round_closed()`; and two that answer at once,
`strike_doses()` (stacks every Strike of the bearer's lays) and `shape_outcome()` (the bearer's
rules bending one of their own Actions before anyone reads it: preview, planner and runner
alike). The runner and the turn cycle call them for every unit's every rule (`Entity.rules()`);
the reactions they hand back are `reflex`, so they earn no follow-up and set off nothing more.

**A `Passive` is plain numbers and switches** (`characters/passives/passive.gd`), each off unless
set, so one is authored in the inspector: about a hundred of them, in groups (numbers added to
pools and blows, how Strikes and Aid land, bursts, what is forbidden, answers, the features'
creatures and shapes), the class's header and its groups being the reference. **An `Entity` never
walks its passives**: `Passive.merged()` sums them into one when it is built (`_gift`), by
reflection over the fields — a switch is on if any has it on, a number is added, a scale (idle at
1.0) multiplied, and the few in `MAX_FIELDS` take the highest — and every time what it wears
changes `_tally()` works out again the totals of its Conditions (frailty, the boosts, the barriers
of Guard they add or take, Miasma, Confluence, Vampirism, Spark, Fracture, the turn lost, the
mirror) and the list `rules()` hands out, so `damage_on()` reads fields, not lists. A Passive with
a rule of its own beyond its numbers is a script extending it in `characters/passives/kinds/`
(most Identity Passives: `VanquishPassive` for the Dreamer, `AnswerPassive` for Danteros and so on),
and `rules()` hands out every passive one by one beside the Conditions worn, so each answers the
hooks for its own numbers while the reads go to the sum. A
`Passive` with `per_tier` grows with the tier of the ring that carries it: `at_tier(tier)` hands
back a copy with its numbers multiplied, so the authored file is never written to.

### The runner — `battle/action_runner.gd`, `battle/action_job.gd`

`ActionRunner` holds a stack of `ActionJob`s, one outcome each; reactions push on top, run, and the
job underneath resumes. **The field changes in one place, shared with the planner**:
`OutcomeApplier.apply()` (`battle/outcome_applier.gd`) lands an outcome on its units, in order —
blows (critical rolled when the battle's dice are handed in, a guardian's cover and a parry spent,
Life taken, poise worn), flows, doses (poise worn by a weak element: a point
a stack laid, as many as a burst takes), Conditions (`ConditionChange.land()`: a burst's at its
level, whoever laid it remembered) and what a feature or a gift keeps (`StateChange.land()`) — touching
no view and emitting nothing, and says what it did (`AppliedOutcome`). The runner's `_apply()`
calls it with the dice and then shows and answers that record: the poise and Break popups and
`broke`, `struck` and the target's rules answering each blow, `flowed`, `dosed`, a drawing
Condition turning the bearer's intents, spent items out of the bag, a creature hurried on handed to
the turn order. The planner's play-out (`Tactics.suppose()`) calls the same applier without dice,
so a plan can no longer drift from what happens: it sees a Break coming. Anyone at 0 Life
falls (`felled`), with a beat of its own; a blow that fells asks its action what follows
(`Action.on_felled()`) and every rule's `on_felled()` and `on_vanquish()`; and once an order aimed
at one enemy has landed, the actor's beast bites that enemy (`_follow()`, §13). `push()` pays the
action's Power and Essence (`Entity.spend()`, which also takes Confluence off), counts it against
the turn (`TurnCycle.taken`), notes what acting spends beside (`Entity.acted()`: a rider's charge)
and records the order for the round (`last_action_beside()`); `react()` queues without paying.
**An order the turn's actor gave earns a follow-up** (`_earns()`) when it bursts an element or
Breaks a Nightmare, or lands a critical for one with Branching; a reaction never does
(`ActionJob.given`). `last_laid` is the element laid last this round.

**A job acts its action out by how it is delivered** (`Action.delivered()`), and the outcome lands
where the acting says:

| Delivery | What plays | The outcome lands |
| --- | --- | --- |
| `MELEE` | The actor runs up to within `STRIKE_GAP` (1.5 m, times the target's stature) of whoever it lands on (`EntityView.run_to()`, an even sprint at `RUN_SPEED` held between `RUN_LEAST` and `RUN_MOST`; `charged`), swings, **jumps back home** `RECOVER_TIME` after the blow (`EntityView.hop_to()`: an arc, in the air's pose, never turning, so they keep facing whom they struck; `HOP_SPEED` held between `HOP_LEAST` and `HOP_MOST`; `withdrew`) and is seated exactly where they stood, facing their enemies, the run never faster than `RUN_LIMIT` (three quarters) of what the body takes for a teleport (`Avatar.LEAP`). With less than `RUN_SHORT` left to run the target is struck from where the actor stands | `STRIKE_SHARE` of the way through the swing |
| `RANGED` | The cast plays where the actor stands and, `RELEASE_SHARE` of the way through it, a `Projectile` flies from their chest to every target's (`loosed`, which the battle adds to the scene), all arriving together | As it arrives, `flight` after the release (the farthest target's distance at `SHOT_SPEED`, held between `FLIGHT_LEAST` and `FLIGHT_MOST`) |
| `IN_PLACE` | The action plays where the actor stands | `STRIKE_SHARE` of the way through it |

A reaction with nobody acting it (a burst, a turn's upkeep) keeps its short beat; a beast's bite is a pounce (`pounced`, `POUNCE_TIME` each way, the bite landing as it arrives); one that is
someone's blow from afar (Danteros answering a blow struck at him, a Condition's `answer`) looses
a bolt that lands with it — unless they already stand at the target (`_within_reach()`: they ran
in to strike it themselves), when the seat the bolt would leave from is empty and the answer is a
second swing where they stand (`EntityView.strike()`).

**Staging is marks on a clock, never an `await`.** When a job first moves, `_stage()` works every
moment out — `strike_at`, `loose_at`, `land_at`, `back_at`, `wind` — from the clip's length
(`EntityView.action_time()` → `Avatar.mood_time()`, which plays nothing) and the distances, and
`_effect()` counts them on the job's own clock, so nothing shown ever decides what happens or when:
a reaction pushed on top simply stops the clock under it, and a fall adds `FELL_TIME` to the marks
still to come. **`instant`** skips all of it — every mark stays at nothing and the outcome lands at
once — which is what `resolve_all()` (the probes' fast-forward) and `TurnCycle.rush()` set. The
`Projectile` (`battle/projectile.gd`) flies on its own clock along a low arc and tells nobody when
it arrives; it is a placeholder for the real effects, a glowing sphere with a streak and a burst in
the colour of the first element the action lays. The streak is a `Trail3D` (Godot 4.8: a ribbon
laid behind a moving node, turned to the eye) in `assets/shaders/trail.gdshader`, which raises
the trail's colour past 1 so it blooms, since a trail's own colours stop at 1; it grows only where
frames are drawn (it steps on the renderer's `frame_pre_draw`), so a headless probe sees it at
no length. The bolt moves every drawn frame, so it is drawn without physics interpolation.

**Break** (GAME.md): a Nightmare's `poise` loses a point for every stack laid of an element it is
`weak_to`, as many as the stacks when it bursts, 1 for a critical, 1 for a blow of at least
`Nightmare.heavy()` (a quarter of its Life unless authored), and whatever the blow's action wears
outright (`Hit.wear`, Sunder). At none it wears **Broken** (skips its next turn, `hurt_scale 1.5`)
and the runner emits `broke` (which earns the turn a follow-up, above). Once
that turn has passed, `TurnCycle.open_turn()` makes its poise whole again and marks it `rallied`,
which sorts it first in the next round. Characters have no poise. (GAME.md called this Fracture until September 2026; Fracture
is Earth's burst now.)

---

## 9. Turn flow — `battle/turn_cycle.gd`, `battle/phases/`

`TurnCycle` is a `StateMachine` over the house `State` pair in `core/`.

| State | Enter | Process → |
| --- | --- | --- |
| `Opening` | `Battle.open_stage()`: both sides walk on; holds for the walk | `Round` |
| `Round` | `open_round()`: number up, every unit's round remembered (`Entity.remember_round()`, for Rewind), the fight-opened hooks on the first, creatures regrown (Regrowth), queue sorted by Dexterity (`cut_in()` puts a unit at its head mid-round: a creature hurried on, an ally hastened) | `Turn` |
| `Turn` | — | verdict → `Finish`; queue empty → `Close`; else `open_turn(unit)`, then `Player` or `Enemy`, or the next unit when it `skips`; a unit the AI plays (a creature, a Nightmare) goes to `Enemy` |
| `Player` | Hands the unit to `PlayerController` | waits on the runner; once the turn has taken all it `allowed()` (or the unit fell) → `Turn` |
| `Enemy` | Holds a beat | asks `Tactics.plan()` (which holds to the declared intent first, §12) and `commit()`s it, and plans again once it has played; no plan, or as many Actions as the unit acts a turn (`Nightmare.actions_per_turn`: a boss's two) and a follow-up earned, → `Turn` |
| `Close` | `close_round()`: every rule's `on_round_closed()` | `Round` |
| `Finish` | Sleeps the controller, `Battle.hail()`, holds, then `Battle.finish()` | — |

`open_turn()` refills nothing (SOURCE.md, The pools): it opens the unit's turn
(`Entity.begin_turn()`: Fracture takes its Power, the turn's counters cleared), notes whether it
`skips` (Broken, or a Titan's even rounds), queues its **upkeep** (`Entity.upkeep()`: a passive's
regrowth, and the levels it wears — Blaze burns, Dawn heals, Night saps), the bite of a beast set
on someone (`Entity.hunt()`), every rule's `on_turn_opened()` and the Actions it has waiting to
sound again (`_play_echoes()`, at `ECHO_SHARE`), counts down what it wears for turns, and restores
a Broken unit's poise once its lost turn has passed. `close_turn()` runs every rule's
`on_turn_closed()`, notes what the turn did (`Entity.end_turn()`: Defend taken, for Patience) and
wears its levels down (`Entity.wear_down()`: a level off each burst Condition, Fracture gone, both
sparing what landed that very turn). `TurnCycle.ordered()`
sorts by `initiative` (Dexterity), ties allies first, then roster order — after any unit just back
from being Broken. The staging beats (`turn_pause`, `action_pause`, `enemy_pause`, `march_time`,
`victory_pause`) are exports; `rush()` zeroes them for probes.

**A turn is one Action, Defend or an item** (SOURCE.md, The turn; it was any number until End
Turn, September 2026). `TurnCycle.taken` counts what the turn has given, `allowed()` what it may:
one, a boss's two, and one more once `follow_up` is earned (the runner's `_earns()`, §8), which only
the first Action of a turn can earn. The menu comes back up between the Action and its follow-up,
with "Follow-Up" across the screen.

Objectives are nodes under `%Goals`: `ObjectiveEliminate` (win when no foe stands) and
`ObjectiveWipe` (lose when no ally stands), gathered once when the battle is built and asked
through `Battle.stands(team)`, which allocates nothing, since every phase asks every frame.
`Battle.verdict()` returns `0` lost, `1` won, `-1` still going; the Dreamer banished (§14) is a
loss.

---

## 10. Player control — `battle/controller/`

`PlayerController` is a `StateMachine` driving exactly the ally whose turn it is.

| State | Behaviour |
| --- | --- |
| `Idle` | Not the player's turn; lets go of everything |
| `Chosen` | The battle menu is up and nothing is held; the menu's keys are the HUD's (§17) |
| `Aiming` | An action is held: left and right walk `aimed` along `candidates()`; `move_down` lets the action go (Cancel and Confirm are the HUD's, `battle_cancel` and `battle_confirm`); on its way out the state says `picked(null)`, once. Whatever it takes it marks handled |
| `Busy` | Waits on the runner, then back to `Chosen` while the turn still allows an Action (a follow-up) |

`aim_with(action, option, empower)` takes an action up (the HUD calls it; the Item's option names the
article), in its empowered form when asked and it has one. **What it could be aimed at is worked
out once, there** — its orders, and `candidates()`, the units they name one by one, left to right
as they stand on screen — since nothing on the field moves while the player aims; taking up what
is already held (`holds()`) changes nothing, and neither does an action with nothing to aim at.
`press()` commits whatever is aimed at through `give()`, which says `committed` and hands the
outcome to `Battle.commit()`: **the HUD calls it when the held action's own slot key is pressed
again**, and the Battle when a plate or a card is clicked. `refresh_targets()` lights every unit
the action can reach (`LIT`) and everyone it would land on as it is aimed now (`HOVER`,
`Outcome.touched()`) — the ring under the body in the aim's gold, and the plate or the card banded
in gold (faintly gold while it is only lit) and turned over onto the sand where it lands. `hover()` moves the
aim and says `glanced`, which the Battle answers by repainting the cards and leaning the camera;
nothing is worked out while the player merely waits. **Defend** is an Action like the others to
the controller (`Entity.defending()`), aimed at its user and taken up from the menu's foot or its
key (`BattleHud.take_defend()`), the same key again committing it.

**The mouse points through 2D only**: an enemy's plate and a party card emit `pointed` and
`picked`, which the Battle turns into `hover()` and `press()`; hovering a 3D body picks nothing.
**The camera stays on whoever's turn it is**; a click on an ally's card with nothing held does
nothing (watching another ally was taken out, October 2026, to free Q and E).

**Readying and facing.** While an action is aimed the actor holds it in a looping ready pose
(`EntityView.ready_for()`, `READY_POSES` by the action's `pose`: crouched to spring for a blow, a
hand held out for a cast, the item held up for the Item — placeholder clips from the shared
library) and turns to square up to whoever is aimed at (`Battle._lean()`), or to the middle
of the enemies for an action on a whole side. When the action plays it turns to its target again
(`_on_began()`), so a strike lands the way it is aimed.

---

## 11. The battle scene — `battle/battle.gd`, `battle.tscn`

```
Battle (Node3D)
├── Camera (BattleCamera)
├── Runner (ActionRunner)
├── Formation (Formation)
├── Entities (Node3D)                 the units, built from characters/entity.tscn
├── Cycle (TurnCycle) + Opening/Round/Turn/Player/Enemy/Close/Finish
├── Controller (PlayerController) + Idle/Chosen/Aiming/Busy
├── Goals + Rout/Wipe
└── Hud (BattleHud), Result (ResultScreen)
    (+ Night and a flat Terrain when the battle runs alone)
```

**Alone or hosted.** With `hosted` false, `_ready()` adds `world/night.tscn` and a flat terrain,
fights the exported `allies` and `foes`, and Continue goes back to the title. The world
sets `hosted`, places the node where the pack was touched, at the mean height of the ground under
its footprint and turned so the party's side faces the way it came (§15); the battle then borrows
the world's sky and ground, and Continue only emits `dismissed`. The host hands it the fight's
`request` before it enters the tree — the encounter, the seed, where everyone stood, the party it
enlists, the bag its items come out of and whether a loss is for good (`permadeath`) — and with
none it fights its exported allies as practice, and Continue goes back to the title.

**The camera** (`battle/battle_camera.gd`) works in the stage's frame and eases between its shots,
**moving with what the player is doing**. While an acting ally's command screen is up it is
**browsing** (`browse()`, driven by `BattleHud.page_opened`, the controller's `picked` and
`Battle._shot()`) and takes the **room shot** (`battle/room_shot.gd`), which is Expedition 33's
frame found by search rather than by hand: close behind the ally and to their right, the command
screen standing just right of them at their shoulder, the enemies ahead. `RoomShot.solve()` tries
seats from 4 m back outward (`BACKS`), at each seat a shot with no other ally in it before one
that shows them, looks down from 8° to 20°, turns either side, the screen at the shoulder or up
to three quarters of a metre higher (`RISES`) and at three scales, and takes the first shot in
which the ally's head is in the frame's lower left (left of `SITTER_RIGHT`, a quarter of the
width, and under `SITTER_ROOF`: **the ally stands large at the bottom left**, the frame's middle
the enemies'; Roberto, October 2026, after a search that put being alone in the shot before
being near turned the camera and slid the ally toward the middle, and a screen held to the
shoulder kept the near, level seats from fitting over the party's cards), the
screen stands whole between the turn order and the party's cards
(`ROOF`, `FLOOR`) clear of the ally's upper body, and every enemy stands whole in frame under the
turn order (`FOE_ROOF`, an eighth of the frame down: what the turn order's portraits and their two
lines of marks reach, now that the round stands at its head and not under it) with **its body,
plate and intent clear of the screen** (`label_extent()` of its `EntityView`, at their own size
on screen, **the plate counted with both its lines of marks at their full room whether it shows
them or not**, so a stack or a Condition landing never changes what the shot is solved from and
the camera holds still). It is solved only when what it depends on changes (the ally, what they face, how much of the
screen `BattleHud.board_used()` says is in use, the lens, the window, where everyone stands and
how big the plates are: `_refresh_room()` hashes them), and takes about a tenth of a millisecond;
`room_fits()` says whether any shot fitted, and when none does it keeps the farthest, steepest
one. `board_frame()` and `board_metres()` hand the `CommandScreen` where to stand and how large.
**While the ally aims** an action (`take_aim()`, driven by the controller's `picked`) the command
screen is gone and the camera draws in behind their shoulder as if helping them sight it
(`aim_back` 3.75 m, `aim_side` 1.75 m, `aim_high` 2.1 m, which keeps them on the left of the frame), looking straight at the chest of
whatever they aim at (`Battle._lean()` follows the target), which swings round with the aim. An action that starts playing takes it
back over the shoulder (`over_back`, `over_side`, `over_high`), leaning at the target. **While an
ally's action is acted out it chases** (`chase()`, `_chase_shot()`): right behind an ally running in
to strike (the runner's `charged`: `chase_back` 5 m behind, `chase_side` 1 m to their right,
`chase_high` 2 m up, looking at the chest of whom they run at, easing fast at `CHASE_EASE`) until
they jump back (`withdrew`), and after a single bolt an ally looses the moment it leaves them
(`loosed`: `shot_back` 2.5 m behind it and `shot_high` 0.5 m over it) until the stack settles. Every shot over an ally's shoulder rises by how high they ride
(`_lift()`: a rider's seat on their mount), so a mount never stands between the camera and what
is aimed at. The
way it is headed is kept once it is all but there, so the shot does not spin as it arrives. A
foe's action, and a volley at a whole side, are watched from the shot already up. In front of
an acting **foe** it sits behind the party looking past them at it. The **field** shot frames the
walk-on. **The closing shot** (`frame_victory()`, `Shot.VICTORY`) is a cut to the front of the
winners where they gather to pose, as far out as frames them all (4 to 14 m), a little aside and
1.5 m up, looking 1 m over their feet, then drifting a quarter radian round them as it settles.
It is framed on where they gather, never on where the last blow left them: framed on the latter,
they walked home out of the shot and left the camera facing the wrong way. It leans toward whatever is aimed at (`mark()`), pushes in on a fall (`punch()`),
shakes on a critical (`jolt()`, which the setting turns off), and never sinks into the ground;
`snap()` puts it at its goal at once.

**Every foe says what its whole next turn will be** (GAME.md, Intents). `Battle.declare(unit)`
asks the brain for its turn, action after action, each an `Intent` (`battle/intent.gd`: an action, plain
or empowered, whom it names, and its forecast), and keeps them in order on `Entity.declared`; the
party declares nothing. It runs for every foe when a round opens, for a foe when its turn closes,
and again for anyone one of whose actions names someone who falls (except the unit acting, which
replaces the step as it comes). A foe that wears a Condition that `draws` (§7) has every
single-target hostile step turned onto whoever laid it (`draw_intents()` → `Intent.retarget()`, worked
out on the Power its turn will open with), when the Condition lands and whenever it declares. A foe
that had nothing worth declaring when it last tried (every blow of its would have come back off a
mirror) tries again at every turn that opens (`_on_turn_opened()`), so nobody acts unannounced. `show_intents()` repaints it: a line over the foe's plate for
every action ("Bleeding Crunch > Hero", the same action at the same mark running on as one line,
"×3", ", Empowered" when it will be, "(n)" added when anyone in the party has Foresight), and on
the party card of everyone any of them means harm **a red alert naming it** ("! Targeted by Husk,
Wraith", `Entity.threats`, `PartyCards._warn()`). An action on every enemy names the whole party. The line along the ground and the red ring under the target that used to show it
were dropped (Roberto: the words over the foe already say it).

**The fight narrates itself** — every action (said to be empowered when it is), burst, spending,
Break and fall is told in the log — and **feels** its blows: a flash and a number on every hit
(orange on a critical), **a hit-stop and a jolt on every blow** (`_hitstop()`: time all but stopped, `STOP_SCALE`, for `HIT_STOP`, longer on a critical and longest on a fall, a longer stop taking a shorter one's place; never while the runner acts nothing out), the element's name floating
up with its stacks, and "FIRE BURST 4" over whoever a burst goes off on. `_on_felled` lays a
companion down, sinks anything else, and pushes the camera in.

**Closing.** `hail()` puts the battle's interface and every plate away (`EntityView.quiet`), cuts
to the closing shot, and walks each winner to where its side gathers to pose
(`Formation.gather_seats()`: in the order they stand, 2.25 m apart, more for anyone bigger,
centred on their line's middle), where they turn to the camera and a won party strikes its
victory pose (`Avatar.celebrate()`). `finish()` then builds a `BattleResult` (who fell and to
what attribute, what each Character has left, the spoils) and emits `ended` with it, which the
host has wired to `GameState.finish_battle()` (recording the experience the win gave and what the
party held before it, `experience` and `experience_before`), and shows the `ResultScreen`.

---

## 12. Enemy tactics — `battle/tactics/tactics.gd`

A `Tactics` resource sits on a Nightmare (or a Character the AI plays). `plan(actor, battle)` takes
the next step of what it declared (`hold_to()`): the step itself while its mark still stands and it
can be paid for, else the best action that takes its place, else the step is dropped. A unit that
declared nothing takes the best of every order of every action, plain and empowered
(`Action.orders(actor, battle, empower)`), resolved through `outcome()` and scored — or nothing,
when nothing beats `stir_edge`. The enemy phase takes a step off `Entity.declared` with every action
it commits, and ends the turn once none is left.

```
score = worth(outcome) + kills × kill_weight − Power × cost_weight − Essence × essence_weight

worth = expected damage × harm_weight          capped at what the target can still take, the spill
                                                 at spill_weight; negated and doubled on your side
      + flows                                    drained at harm_weight, mended at mend_weight
      + doses                                    stacks × the element's worth × element_weight,
                                                 good on a foe; a burst's stacks count for
                                                 nothing, its blow and its Condition carry it
      + conditions                               the attributes it boosts, and a levelled one's
                                                 Guard, damage, Power, Essence and Life for the
                                                 levels it adds
```

**Saying it first.** `declare()` plays the unit's next turn out: every unit's state is saved
(`Entity.state()`, a typed `EntityState`: pools, poise, falls survived, stacks, Conditions and
who laid them, the bodies, the counters the Traits keep — **a new thing an action can change is
added there, once, or the planner leaks it**) and made `quiet` (no `changed`, no popups), the
unit's turn opened as it would be (`begin_turn()`), and then, as many times as it acts a turn
(`actions_per_turn()`: one, a boss's two), the best action worth over
`DECLARE_EDGE` is taken and played out on the field (`Tactics.suppose()`: the actor pays, and
the outcome lands through the runner's own `OutcomeApplier`, its blows at their plain amount), so the next step is worked out on the field the last one leaves — stacks laid by one step
can burst in the next. Then everything is put back (`restore()`, and `quiet` as it was). Nothing on
the field is ever seen changing. **What the actor's allies have declared is worked out once for
all the outcomes weighed in a sitting** (`_best()` hands `score()` the claims and the harm owed).
**Allies plan around each other**: harm another has declared on a unit is spent from what it can
still take, and a Condition another has promised is worth nothing twice.

| Brain | Differs by |
| --- | --- |
| `brute.tres` | The defaults |
| `stalker.tres`, `caster.tres` | The defaults (their Spell and Defiance weights went with the rework) |
| `warden.tres` | `stir_edge 8.0` — acts only for a real gain |
| `skirmisher.tres` | `element_weight 1.5` |
| `mender.tres` | `mend_weight 3.0`, `harm_weight 0.5` |

A unit plans and declares in a few milliseconds at most on this Mac; the combat probe fails over 12.
`declare()` is the heavy path and the one timed (`Tactics.last_plan_ms`, the `plan_ms` monitor).
What keeps it light is on the `Entity`: its scores are cached when it is built, its passives summed
into one, and what it wears tallied whenever that changes (§8), so one blow's worth of `damage_on()`
allocates nothing.

---

## 13. Characters, Nightmares and units

The sheet follows SOURCE.md (Characters, Progression, Identities). Three objects, deliberately
separate:

| Object | Lives | Holds |
| --- | --- | --- |
| `Character` (`characters/character.gd`) | Authored in `characters/roster/` (and `characters/npcs/`), copied into the run | Name, cognomen, story, portrait, gender, model, outfit (a name only, today), race, and **their Identity**: two `affinities` (element keys), `base` attributes, an `identity_passive` and four `identity_actions`; then `gained_actions` (a questline's), `taken` (the web's node keys), level, what each of the four pools lost (`life_lost`, `guard_lost`, `power_lost`, `essence_lost`), scars, up to five `rings` (`RING_SLOTS`; `wear()`, `strip()`, `ring_room()`, every one's passive counted), `in_party` |
| `Nightmare` (`characters/nightmare.gd`) | On disk, shared | Life, Power, Essence, Guard and attributes outright; poise and `heavy_blow`; `weak_to` and `resists` (element keys); immunities; its actions and `actions_per_turn`; its brain; experience, Sora and loot; `stature` |
| `Entity` (node) | One battle | Its four pools as they stand, stacks in order, Conditions (for turns or at a level) and who laid them (`layers`), poise, the intent it declared, its Actions (`menu(group)`), the counters its Traits keep (blows taken, parries, what struck it last), and what all it carries adds up to, worked out once and kept (§8) — built from a `character`, a `nightmare`, **or** a `summon` and the `master` that called it; every change emits `changed`. `state()` and `restore()` hand the planner a typed `EntityState` (§12) |
| `EntityView` (its child `View`) | One battle | How that Entity looks: the body and its poses, the ring, the plate with a line of one icon for every stack and under it a line of a chip for every Condition (`mark_stacks()`, `mark_conditions()`, `stack_icon()`, placeholder discs with the element's initial), the intent line, floating numbers, the head turned toward whoever is acting or aimed at (`_gaze_target()`), the flash and the fall, turning and walking it; repaints on `changed`, never changes the fight |

**Attributes** (`characters/attributes.gd`): Strength, Dexterity, Intellect and Psyche, red,
green, blue and yellow. `Character.attributes()` is the Identity's `base` (twelve points, each at
least 1: SOURCE.md's starting attributes, which already hold the 1), what the web's nodes add
(`TraitWeb.boost_of()`: the entry's +1 to each of its principium's two, a minor's +1), and −1 for
every scar. The Dreamer's `base` is what the player spread on the New Game page: 1 each and
eight more (`Character.SPREAD`).

**Fundamentals**, from `Stats.derive(character)` (SOURCE.md, Fundamentals):

```
life       = 30 + Strength × level        × the passives' life share, + their vigour
guard      = 1 + Dexterity                barriers, + the passives' bonus
power      = 3 + Intellect                pays Actions (none with Blood Magic: Life pays)
essence    = 3 + Psyche                   pays empowered forms
initiative = Dexterity                    Nightmares' too, from their attributes
```

All four are **pools spent across fights**: the Character keeps what each lost
(`pool_lost()`, `set_pool_lost()`), a fight hands them back what it left
(`SaveData.apply_result()`), `recover_after_fight()` then gives each back half of what it lost,
rounded up, and rest gives back everything (`rest()`).

**The Identity is the kit** (SOURCE.md, Identity): four Actions, exactly one of them costing no
Power (the dependable one, which a creature acts with), and a Passive. `Character.actions()` is the
Identity's four, then what the web's gifts grant (`TraitWeb.gifts_of()`), then `gained_actions`,
`ACTIONS_MOST` (8) at most, which the battle menu shows four a page; `all_actions()` adds Defend and
the Item (`BASE_ACTIONS`); `passives()` is the Identity Passive, every Trait's that works (below)
and one a ring worn, at its tier; `gift()` is them merged (§8). **There is no Attack**, no class,
no archetype and no Skill: the `[Progression]` branch took `characters/vocations/`,
`characters/archetypes/`, the race Passives and the trait trees out whole.

**A race** (`characters/races/`) is now where a Character starts on the web (`Race.principium`)
and the colour of its people's stars (`tint`, `shines`); the Dreamer's race has no principium and
starts at the Dream, `immortal`. The eleven are Dreamer, Human, Faerie, Daemon, Leshy, Dragon
(Drake until October 2026), Colossus, Revenant, Wyrm, Triton and Celestial; the extra scar a
Revenant takes for a fall is the race's (SOURCE.md, Races).

### The web of principia — `characters/web/`

**One web for everyone** (SOURCE.md, The web of principia). The authored part is small:
`web.tres` (`TraitWeb`) names the ten `Principium`s (`principia/<key>.tres`: name, its god, the two
attributes it leads with, its `place` round the circle, 0 at the top and clockwise, its tint, and
its Traits — a `gift`, the notables, the keystones) and the ten bridges between neighbours. **Every
node is laid out in code**, from one template a wedge (`TraitWeb._lay_wedge()`, `_lay_dream()`,
`_lay_bridge()`): a `WebNode` has a key (`<principium>/<slot>` after the template's `SLOTS`, `dream`,
`dream/<attribute>`, `bridge/<trait>`), a `kind`
(`START`, `ENTRY`, `MINOR`, `NOTABLE`, `GIFT`, `KEYSTONE`, `BRIDGE`, `DREAM`), where it stands and
what it touches; 323 nodes, built once and kept (`TraitWeb.web()`). A save holds node keys only,
so a Trait can change, or move, without touching a journey. The template's distances are the
document's: about three points from an entry to its first notable, six to the gift, eight to ten
to a keystone, seven to a bridge.

A `WebTrait` (`characters/web/traits/<principium>/<key>.tres`, `characters/web/traits/bridges/`) is a node's meaning: its
`passive`, an Action it `grants` (a gift's), the feature it `brings` (`beast`, `creature`,
`shape`, `decoy`), the features it `needs` (it does nothing until one of their gifts is taken,
`TraitWeb.working()`), and the feature it is a form of (`form_of`: Mounted is a form of the beast,
and forms of one feature exclude each other). The rules are `TraitWeb.may_take()`: a node touching
one held or the start, a point free (`Character.trait_points()`: `POINTS_A_LEVEL` 2 a level, less
those spent), no form against another held. `Character.take_node()` takes one; the Tonic of
Rebirth (`reborn()`) gives every point back.

**The web's numbers are mine, as placeholders, and its names SOURCE.md's**: every notable and
keystone, and the gifts, are named and described there; the minors (+1 to an attribute, or a
small share), the bridges' Traits and every number are drafts beside it. The generators that wrote
the Traits and the Identities from SOURCE.md live outside the project (§21).

### The roster's Identities

`characters/roster/<id>.tres` holds SOURCE.md's twenty and the Dreamer, two of each race —
Humans Aeron and Gwendolyn, Faeries Sharona and Illyas, Daemons Danteros and Lunarica, Leshy
Velyar and Amora, Dragons Eldryn and Nyrun, Colossi Ur and Dorn, Revenants Amphelise and Etheldred,
Wyrms Ozydias and Neserettia, Tritons Mitros and Melodia, Celestials Astraros and Qinoa — each with
the Identity SOURCE.md gives them: their affinities, starting attributes, Identity Passive
(`characters/passives/identity/<id>.tres`, a script in `characters/passives/kinds/` when it answers a hook)
and four Actions (`actions/library/characters/<id>_<action>.tres`, each with an empowered form
where SOURCE.md writes one). Their Conditions are §7's. The Dreamer's four are SOURCE.md's too, and
their Passive is **Vanquish** (a placeholder name). `Character.template(id)` loads one; a run always
holds a `copied()` one. A Character without a portrait wears the blank face. `characters/npcs/`
holds the NPCs' sheets (the Healer, the Smith, the Merchant), races only.

### Bodies and stances — the beast, the creature, the shape, the decoy

SOURCE.md's **Bodies and Stances**: a feature is brought by a principium's gift — **Beast**
(Domination), **Summon** (Creation), **Shift** (Change) and **Image** (Divergence) — and shaped by
that wedge's other Traits. The thing itself (a beast, a creature, a shape) is a placeholder
**that belongs to the Trait, not the Character**, until a Character has their own. Four are built:

| | Fight | World | Placeholder |
| --- | --- | --- | --- |
| **Beast** (Domination's gift) | At its owner's side, no combatant and never a target; it bites whoever its owner has just struck with an Action on one enemy; set on an enemy (`sics`), it bites it at the top of each of its owner's turns. **Mounted** instead: ridden, standing in the line with half its rider's Life and taking blows aimed at them first; the first Strike each turn is a charge (half again, a point of poise); when it falls the rider fights on foot. A Mounted rider keeps no beast at their side | A beast keeps beside its owner; a rider rides: faster, jumping higher, steered like a horse, never dashing or sliding; the leader gets down and up at the feature key | A lion (a wolf's model, tinted), a horse |
| **Summon** (Creation's gift) | **A creature that is not there until it is called**: Summon calls it to stand as a fifth in the line at half its owner's Life, or, if it stands, has it act at once. It takes a turn after its owner's, played by the AI, with their dependable Action on half their attributes. Brood makes it three that share the Life and bite lightly; Titan doubles its Life and turns its Action on every enemy, but it acts only every other round; Soul Bound has it take the blow that would put its owner down. On the bridges beside Creation, Exoskeleton folds it round its owner, out of the line, its Life over theirs and acting after each of their Actions, and Regrowth brings it back once a fight, at a quarter of its Life | It follows behind the party's people | The characters' model in magenta |
| **Shift** (Change's gift) | Changes its user into their beast shape and back: Strikes scale with Strength, each barrier takes half again off a blow, no Item; Second Skin gives a fifth of the user's whole Life above it while it lasts; Shapeless (a bridge) leaves a decoy where they stood | The leader shifts at the feature key; one who follows shifts when the party runs | A stag |
| **Image** (Divergence's gift) | Sets a decoy of its user beside them, two at most, that takes no turns: enemies may name it as they would its user, and the first Action to land on it bursts it, laying two stacks of an affinity of its user's on whoever struck (`decoy_hits` for those whose Traits make it last) | — | The characters' model in its own colour |

**The data.** A `Beast` (`characters/beasts/beast.gd`) is a creature that is not a person: its
model, its length in metres, which of its clips is which, how fast its walk and its run carry
it, and where a rider sits. A `Shape` (`shape.gd`) is a Beast with the Guard scale and the pace it
gives. A `Summon` (`characters/summon.gd`) is a tint, a stature, Actions when it has its own, the
share of its owner it is (`share_for()`, `actions_for()`), and whether it is a `decoy`. The gift's
`Passive` names one (`mount`, `companion` with its `bite`, `summon`, `shape`, `decoy`: the first
of each kept by `merged()`), and **a Character's own takes its place** when they have one
(`Character.mount`, `companion`, `summon`, `shape`; read through `ridden()`, `kept()`,
`summoned()`, `worn_shape()`, which answer null for anyone whose Traits bring none, and `kept()`
null for a rider).

**The bodies.** A `Creature` (`characters/creature.gd`) wears a Beast: fitted to its length,
turned to face -z, walking or running by the pace it measures itself at (as an Avatar does), with
`act()` (a strike, a flinch; asked again while it plays, the clip starts over), `fall()` and `rise()`, tinted, faded and flashed like the bodies
beside it, and `seat_point()`, the saddle, read off the bone that carries it and raised by the
Beast's `seat_rise` to its back. **It swims** (`afloat`): its feet hang `Beast.swim_sunk` under
the surface (`swim_depth()`), it paddles with its `swim` clip (the walk, slowed, until an animal
has one of its own) and bobs; `Avatar._float()` sinks a mount or a shape to that depth under its
rider, who stays in the saddle above the water, and a `Companion` does the same for itself. An `Avatar` rides
one (`ride()`, `dismount()`, `unhorse()`: the mount stays down where it fell, cut loose from the body's frame, and fades): its hips
are kept on the seat as the gait moves it (`_sit()`), it plays the library's seated `Driving`
loop, hands out as on reins, and `RideModifier` (`characters/ride_modifier.gd`) turns its thighs
and shins astride over whatever clip plays, so a rider strikes and casts from the saddle with the
clips everyone has. It becomes one (`shift()`, `unshift()`): the model hidden, the Creature
moving, striking and falling for it. A mounted or shifted body leaves no prints
(`feet()`, `limbs()` are empty). A summoned creature is the mannequin painted `flat`.

**In a fight** these are states the Entity keeps, **not Conditions** (SOURCE.md: a stance is
never cleansed): `mounted` and `mount_life`, `charged` (the charge used this turn, given back as
the next opens), `shifted` and `skin_life` (Second Skin), `prey` and `prey_bleeds` on whoever set
a beast and `hounds` on whoever it is set on (every one set on it, so two may hold the same
enemy), `shell_life` (an Exoskeleton's), and for a creature or a decoy its `summon`, its `master`
and `gone` (not standing: not yet called, or fallen) — the third thing an Entity is built from,
beside a Character and a Nightmare. Every one is in `EntityState`, with `down`, so the planner's
play-out puts them back, and it saves `Battle.everyone()`, the fallen too, since a plan may call
a fallen creature back. **A shape never rides**: `astride()` is mounted and not shifted, and it is
what the mount's Life, the charge and the body go by. `wound()` feeds, in order, an Exoskeleton's
shell, the mount, the shape's second skin, and then the unit; `buffer()` is what stands between a
blow and the unit's own Life, which `Hit.lethal()`, `Outcome.kills()` and the planner's
`_blow_worth()` count. `charging(action)` says whether an action would be the charge, and
`Ability.resolve()` makes the first blow it lands one (`_charge()`); `acted(order)`, called by the
runner's `push()` and the planner's `suppose()` alike, spends it. `score()`, `barrier_share()` and
`driver_of()` answer for the shape while `shifted`. `states()` names them for the card, and
`EntityView.mark_conditions()` shows each as a chip before the Conditions.

**What an Action changes in them is a record**, `StateChange` (`actions/records/state_change.gd`,
`Outcome.changes`): `SHIFT`, `SIC`, `CALL` (a creature called, or back at so much Life), `HASTEN`
(one acts at once), `DECOY`, `SHELL`, and the gifts' `DELAY`, `GLAMOUR`, `REWIND` and `AVERT` —
landed by `land()`, which the runner and the planner share; the runner alone hands a `HASTEN` to
the turn order (`TurnCycle.cut_in()`), seats a creature called (`Battle.reseat()`) and sets a
decoy (`Battle.set_decoy()`). `Ability` writes them from its feature verbs (`shifts`, `sics` and
`sic_bleeds`, `calls` with `call_share` and `call_turns`, `decoys`) and refuses outright for a user
with no shape, beast or creature (`_able()`), who is offered no aim for it either (`aims()`), in
whoever's name it would be done: an `Echo` repeating Sic for someone with no beast has nothing to
aim at, and one that can carries the change across (`Action.lent()` copies `changes`).

**The beast's bite** is a reaction: after an order aimed at one enemy has landed, the runner asks
the actor for it (`_follow()`, `Entity.bite()`; never after an item, and never for a rider), and at
the top of its owner's turn the cycle asks for the one on its prey (`Entity.hunt()`). The blow is
`reflex`, so nothing answers it, and `fanged`, so it is staged as a pounce (`pounced`,
`Formation.pounce()`: the Creature leaps to the target, bites as it arrives and leaps back). The
Creature itself is the Formation's (`escort()`, `escort_of()`, `dismiss()`, `lay_down()`): it
stands a step behind and to one side of its owner's seat, walks on with them, and is no child of
`%Entities`, so nothing that counts combatants counts it. An Exoskeleton's creature follows its
owner's Actions the same way (`Entity.shell_follow()`).

**A creature and a decoy** are Entities under `%Entities` with `summon` and `master` set:
`Battle.attend(unit)`, which every `Entity.rebuild()` calls, adds a unit's creatures (three of a
brood) **uncalled**, `gone` until Summon calls them, and takes away what its Traits no longer bring
(the beast too), so a kit changed on the field is followed. A creature ranks after everyone's
people (`Battle.SUMMON_RANK`) and a decoy just beside whoever set it (`Entity.line_place()`), and
the line draws its seats closer to fit (`Formation.LINE_SPAN`); `TurnCycle.ordered()` puts a
creature's turn right after its owner's and gives a decoy none. Both are allies in every way but
four: `Battle.stands()` and `party_size()` leave them out (a party is down when its people are),
`Ability._helps()` keeps the party's help off them, and `BattleResult` keeps nothing of them.
When one falls it is `gone` and sinks like a Nightmare; `Entity.revive()` with `EntityView.rise()`
brings a creature back. **The AI plays a creature** (`PhaseTurn` sends it to `PhaseEnemy`, on the
`Summon`'s own `tactics` or `Entity.FALLBACK_TACTICS`), so a creature's turn asks nothing of the player — my reading of
"it takes a turn after its owner's" in SOURCE.md, Roberto's to overrule.

**In the world** a `Walker` is told what its Character's Traits give it (`ways(mount,
shape)`, from `ExplorationArea._muster()` for the leader and `FollowerGroup.form(leader, party,
afield)` for the others). Inside the Tower it is `indoors`: it keeps its mount for later rather
than sitting on it, and the feature key changes only its shape, so indoors nobody rides (§16,
where the `MountStable` takes and brings the mounts at the doors); a shape, a beast and a
creature come in with the party (Roberto, October 2026: only mounts wait
outside). A beast stands on whatever floor is under it near its keeper's height
(`Companion._floor_under()`), even at rest, so it climbs the Tower and rides the lift beside them.
Told the same again it stays as it is, so a leader who got down, or took their shape, is not put
back when the trail re-forms after a fight; and `form()` keeps the body of whoever already
follows where they stand, making only newcomers at their places (`FollowerGroup.regroup()` stands
everyone at their places at once). `saddle()` puts it on a mount: `gait()` a quarter
faster (not while swimming, when the mount swims under its rider no faster than a person), the jump a quarter higher, no dash and no slide, and `_reined()` in place of the grip —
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
so its place passing close by never swings it round; and the stable's mounts turn smoothly, only on a real step,
and steer round the Tower along their ring with a pull back onto it rather than across an edge.
The world probe counts the flicks of everyone as the party walks, stops and turns; the tower
probe those of a mount brought round.

**Scars** (`characters/scar.gd`) are −1 to one attribute, **rolled at random for each fall**
(SOURCE.md, Falling: `Battle._on_felled()` rolls it on the battle's seeded dice and notes it on
`Entity.falls`; a Revenant takes two). `BattleResult.fell` hands them to the save, a list a
Character. They stay until a healer takes them away (`SaveData.heal()`, §15).
`Character.doomed()` is true at three.

### Items — `items/`

| Class | Category | What it is |
| --- | --- | --- |
| `Consumable` | Consumable | A potion (`restores` a pool by `amount × tier`), an elixir (`boost`, for the rest of a battle) or a tonic; `rebirth` marks the Tonic of Rebirth. `fights()` and `calm_use()` say where it can be used |
| `General` | General | Grenades and simple goods: their `effect` is an Ability (the grenade: 8 to every enemy, a stack of Fire) |
| `Mystic` | Mystic | Things that bear on the story, with an optional `effect` |
| `KeyItem` | Key | A quest's own, never used in a fight |
| `Ring` | Ring | The one thing worn: a `passive` multiplied by the ring's tier; `raise_cost(tier)` is what a smith asks |

**An `Item` is an article at a `tier`, with a `count`**; rings never stack, everything else stacks
by article and tier. The `Inventory` is the party's: `currency` (Sora) and `items`.

### Nightmares

Authored placeholders, all numbers the balance pass's: **Wisp** (the easy one near the tower),
**Husk** (Bleeding Crunch, Ravage and Snap), **Wraith** (Chill, Hex and Veil), **Behemoth** (stature 2;
Crush and Tremor), the **Leviathan** out at sea (Bite and Undertow) and the **Golem** (stature 1.4;
Stone Fist, a blow laying earth, and Rockslide on the whole party), who lies in wait as a boulder
in the mountains' basins, three to a `Golem Ambush` (`world/library/golems.tres`). **Their numbers
were set again for the pools that last across fights** (October 2026): each has one Action that
costs no Power, as an Identity does, so it never stands idle; the bosses, the Behemoth and the
Leviathan, act twice a turn (`actions_per_turn`); their Life, Power, Guard and poise are mine,
placeholders for Roberto's balance pass:

| Nightmare | Life | Power | Guard | Poise | Acts a turn |
| --- | --- | --- | --- | --- | --- |
| Wisp | 32 | 3 | 0 | 1 | 1 |
| Wraith | 48 | 5 | 2 | 3 | 1 |
| Husk | 64 | 4 | 1 | 3 | 1 |
| Golem | 96 | 4 | 3 | 4 | 1 |
| Behemoth | 200 | 6 | 3 | 6 | 2 |
| Leviathan | 480 | 8 | 4 | 8 | 2 |

An `Encounter`
lists its Nightmares and any **villains** — full Characters fighting on the foes' side with their
own kits and brains.

### Who the game starts with

**For this developmental phase, everyone** (Roberto's call, overriding SOURCE.md's Dreamer alone
for now): `core/library/start.tres` lists the Dreamer, every one of the twenty and two potions, and
`GameState.new_run()` sets the first four of that list marching — the Dreamer with **Aeron**,
**Gwendolyn** and **Sharona** (my pick of a party that covers a front line, a mirror and a healer;
reordering the list changes it); the other seventeen wait at the tower because a party is four
(`SaveData.PARTY_SIZE`), and are swapped in through the PartyPanel. Everyone starts at level 0
with their start on the web and nothing taken. Reordering that
list is how the starting party changes. The recruiting itself stays built: an `Npc` recruit set
down in the world (§15) still joins when spoken to; recruits come from the world and its quests
alone, the omens that brought strangers to the tower having been taken out. A recruit joins the party while it has
room and waits at the tower otherwise. `NewGamePanel` asks for a name, a body, how the Dreamer's
eight points are spread over their attributes, and a difficulty; `Character.dreamer()` makes the
player — race Dreamer (immortal, starting at the Dream), the Dreamer's Identity, cognomen
**"Vanquisher of the Night"**. **The leader is locked into the party**.

---

## 14. SaveData and persistence

`SaveData` (`core/save_data.gd`) is both the run and the save.

| Field | Holds |
| --- | --- |
| `experience`, `tower_level` | The run's counters; experience is the party's |
| `play_time: float` | Seconds the journey has been played (GameState counts it) |
| `difficulty: Difficulty` | `DAWN`, `TWILIGHT` or `DUSK`, chosen at New Game |
| `over: bool` | The Dreamer died on Dusk: the run is finished and its journey ended |
| `journey: String` | The journey the run belongs to; not stored, since the save's folder says it |
| `roster: Array[Character]` | Everyone met; `roster[0]` is the leader |
| `inventory: Inventory` | The party's shared purse and bag: `sora` and `items` |
| `found`, `cleared: Array[StringName]` | Relic and pack keys already dealt with |
| `abroad: bool`, `spot: Vector2` | Whether the PlayerBody is out in the desert, and where (x and z on the sand, in metres) |
| `pins: Array[Vector2]` | The marks the player has set on the Map page, in the same world metres |
| `flags`, `quests: Dictionary[StringName, int]` | The story's own record: a number a key (`flag()`, `set_flag()`), and the stage each quest has reached, only ever forward (`quest_stage()`, `advance_quest()`); nothing sets them yet — the quest-gated keepers and the dialogue will |

**It says what changed as it changes**: its mutators emit typed signals — `party_changed`,
`bag_changed`, `tower_raised(level)`, `relic_found(key)`, `encounter_cleared(key)`,
`flag_set(key, value)`, `quest_advanced(key, stage)` — so a screen or a system listens rather
than being told by whoever made the change (the world HUD repaints the Sora on `bag_changed`).

**Levelling is the party's and synchronised** (SOURCE.md, Progression). `party_level()` (and
`level_for()` for any sum, which the result screen's bar reads as it fills) turns the shared
`experience` into a level from 0 (the step to the next costs `step_after(level)`, `LEVEL_STEP 100 ×
(level + 1)`, capped at `Character.LEVEL_CAP` 20), `toward()` is the progress into the next, and
`pending(one)` how many levels a Character — any Character on the roster, marching or not — still
owes. The player takes them when they choose, on the Party page: `Character.level_up()` raises the
level, which brings `POINTS_A_LEVEL` (2) Trait points, spent on the web page a node at a time
(§13, §17). **The Tonic of Rebirth** (`Character.reborn()`) gives every point back; the levels
stay. Recruits arrive at level 0 and owe the difference.

**Difficulty never touches a stat.** The three modes change **only what a fall costs** (the table
below). What makes a fight harder is **which foes are in it** — every encounter is authored by
hand. `BattleRequest.against()` carries the encounter, its key, a seed from that key and how many
encounters the run has cleared (so the same pack at the same point of a run replays alike) and
where everyone stood.

**Death and difficulty.** `SaveData.apply_result()` sends every fall through `_wound()`, which
gives **the scar the battle rolled for it** (`BattleResult.fell`) and follows the
difficulty (`SaveData.MODES` / `MODE_LINES`):

| Difficulty | A companion falls | A companion's fourth fall | The Dreamer's fourth fall |
| --- | --- | --- | --- |
| **Dawn** | Takes a scar | Nothing more; nobody dies | Banished: the battle ends and they wake at the tower |
| **Twilight** | Takes a scar | **Lost for good** | Banished |
| **Dusk** | **Dies at once** | — | **Dies**: `BattleResult.perished`, `over` set, Game Over |

GAME.md asks for difficulties that make deaths not permanent; these three are Roberto's earlier
call (September 2026) and stand. The lost are removed from the roster and listed in
`BattleResult.lost_forever`; each scar taken is written in `BattleResult.scars` for the result
screen. On Dusk the battle lets a fallen companion sink like a Nightmare (`Battle.permadeath`).
**Game Over**: the ResultScreen reads "Game Over", its button returns to the title, and the journey
is ended (`GameState.end_journey()`), so none of its saves loads again.

`apply_result()` is the battle's only write-back: everyone keeps what each of the four pools lost,
and then gets back half of it, rounded up (`Character.recover_after_fight()`); the fallen take
their scar and come out at 1 Life; a win adds the encounter's and the slain Nightmares' experience, records the pack as cleared
and banks the Sora and loot; a loss sets `abroad` false, which sends the party home.

**What the NPCs do to a run**: `recruit(one)` (a copy joins, into the party while there is room),
`heal(one)` (every scar gone), `wear_ring()` (into the next free of five slots, refused when none is) /
`take_ring(one, ring)` / `bearer_of()` / `rings()`,
`raise_ring_cost()` / `raise_ring()` (a smith raises a ring a tier, up to `RING_TIER_CAP`), and
`buy(article)` (a merchant).

**Where the party stands.** The world sets `abroad` when it loads and writes `spot` every physics
frame while the leader walks, so a save made anywhere in the sands comes back to the same place.
Entering the tower, resting and a defeat clear `abroad`, which brings the party back at the door.

### The save file

`user://saves/<journey>/<kind>-<unix ms>.json`, `VERSION = 12` (10 to 11 names resources by their
keys rather than their paths, and adds the story's flags and quests; 11 to 12 carries a Character
from a class and archetypes to an Identity and the web), storing only what cannot be derived — the
`place` is the one exception, kept so a list can name where a save was made without loading the
world:

```json
{ "version": 12, "play_time": 4312.5, "place": "The White Desert",
  "experience": 120, "sora": 72, "tower": 3,
  "difficulty": 1, "over": false,
  "found": ["shard_dune"], "cleared": ["wisp_east"],
  "abroad": true, "spot": [26.0, -12.5], "pins": [[-30.0, 20.0]],
  "inventory": [ { "article": "life_potion", "tier": 1, "count": 2 } ],
  "flags": { "met_smith": 1 }, "quests": { "smith_forge": 2 },
  "roster": [
    { "id": "dreamer", "name": "Roberto", "face": "player_male_portrait", "gender": 1,
      "race": "dreamer", "base": [3, 3, 3, 3],
      "party": true, "level": 2, "lost": [0, 1, 2, 0],
      "taken": ["dream/psyche", "creation/link_in"], "rings": [],
      "scars": [ { "name": "Strength scar", "attribute": 0 } ] },
    { "id": "sharona", "party": true, "level": 2, "lost": [5, 0, 1, 2],
      "taken": ["regression/inner_1", "regression/inner_2", "regression/n_inner"],
      "rings": [{ "article": "ring_of_vigor", "tier": 3, "count": 1 }],
      "scars": [] } ] }
```

**A Character is saved as their progress** (`CharacterProgress`, `characters/character_progress.gd`,
the one list of what a run changes on a Character: `pack()`, `unpack()`): **the Dreamer in full**
(name, face, gender, race, and their `base`, the points spread at New Game) because the player made
it; **everyone else relinked by `id`** from `characters/roster/<id>.tres`, only what the run
changed laid over the copy (level, what each pool lost, the nodes taken, scars, rings), so an edit
to a template reaches every journey. A node the web no longer has is dropped as it is read, and
its point comes back. The
Character keeps its progress fields at runtime (moving them into a resource of their own would
touch every reader of a level or a wound for no gain the save does not already have). **The game's
resources are saved by key** (`SaveKeys`, `core/save_keys.gd`): a file's name without its
extension, found again in its kind's folder (races, articles, faces), so a
save never holds where a file lies and moving a kind's folder is one line (`FOLDERS`); renaming a
file renames its key; an item says how it is kept
(`Item.packed()`, `Item.unpacked()`); the web's nodes by their keys (§13).

**A save of another version is refused, never half-read.** `readable()` takes a version from
`OLDEST` (10) to `VERSION` (12): the steps that once carried saves up from version 2 (the renames,
the regroup's moved paths, the gear the rework dropped, the three slots of before the journeys)
were taken out in October 2026, when no save older than 10 was left to carry. `_migrate()` raises
a copy a version at a time: 10 to 11 turns every path into its key
(`CharacterProgress.carried_forward()`, `carried_items()`), and 11 to 12 carries a Character to an
Identity (`carried_to_identities()`: the class, the archetypes and their points gone, the level one
lower since levels begin at 0, nothing taken on the web, the Life and Essence still down kept as
what those pools lost); the sheet probe loads a version-10 save through both.

**Enums are stored as their numbers** (`difficulty`, `gender`, a scar's `attribute`), so their
members only ever go on the end: moving or removing one would turn every old save's number into a
different member without a word. The sheet probe pins the numbers of `SaveData.Difficulty`,
`Character.Gender` and `Attributes.Kind`, so a reorder fails a check instead of a player's save.

---

## 15. The overworld — `world/`

`overworld.tscn` is one 3D scene on a heightmap terrain (§15a); Roberto's terrain replaces the
placeholder continent by replacing its files.

**Every place the party walks is an `ExplorationArea`** (`world/exploration_area.gd`): today only
the world (`Overworld`) extends it, the Tower standing inside it (§16); a dungeon or another land
would be another. It holds what each has — the `%Actors`, `%Player`, `%Followers`, `%Camera`, `%Hud`, `%Conversation`
and `%Service` of the scene, the run (`_take_run()`, which starts a fresh one when the area is
opened on its own from the editor), the party formed behind its leader (`_muster(afield)`, out in
the world with their mounts, shapes and animals) and the NPCs' host (`_host_npcs()`) — and
`place()`, the area's name in a save, which `GameState.place_name()` asks of whichever area is
running. Each area calls these steps in the order its own setting up needs.

```
World (Node3D)
├── Night (world/night.tscn)         the sky shader, the moon and a faint fill light
├── Terrain (world/terrain)          the heightmap ground and its collision (§15a)
├── Outcrops (world/terrain)         the rock meshes standing on it: formations, crags, sea rocks
├── Growth (BranchingGrowth)         the blue grass spreading from the Tower over the sand (§15a)
├── GrassField (world/terrain)       the Tower's blue grass, laid round the camera (§15a)
├── Meadow (GrassField)              the green grass of the mountains and the forest, one field (§15a)
├── Scatter (world/terrain)          trees, bushes, rosemary, roots and boulders, in cells (§15a)
├── Vegetation (world/terrain)       weed in the rivers and seagrass offshore (§15a)
├── GrassBend (world/terrain)        where walkers have pushed the grass aside (§15a)
├── Sea (world/terrain/sea.tscn)     the sea round the continent, a WaterBody, and its shore (§15a)
├── Inland (Node3D)                  Pool1..9 (pool.tscn) and River, River2, River3 (river.tscn)
├── Ripples (WaterRipples)           the rings and foam bodies leave on the water (§15a)
├── Wildlife (world/wildlife)        flocks, fish, frogs and fireflies kept round the party
├── NightCalls (world)               owls calling from the trees round the party (§18)
├── Surf (world/terrain)             the waves crashing on whoever stands in them, on rock and
│                                    along the nearby shore (§15a)
├── SandMarks (world/terrain)        the prints feet leave in the sand, their puffs, grains, slides
├── DeepSeaGuard (world)             what rises against a swimmer out over the deep sea (§15a)
├── LavaField (world/terrain)        the volcano's lava: its map, lights, embers, steam, burn (§15a)
├── Camera (Camera3D, WorldCamera)   the low, turnable follow camera
├── Actors (Node3D)
│   ├── Tower (tower.tscn, §16)
│   ├── PlayerBody (CharacterBody3D)
│   ├── FollowerGroup (Node3D)              spawns the followers
│   ├── Pack1..5 (EnemyGroup)               Pack4 walks a route of Waypoint markers
│   ├── Golems1..5 (EnemyGroup, dormant)    lying in wait as boulders in the mountains' basins
│   └── Relic1..4
├── Battle                           only while a fight is staged
├── Hud (WorldHud)                   the interact prompt, news, what was just taken
├── Conversation                     the Hades-style talk (§17a)
└── Overlay                          what an NPC does after the talk (Service), and the Tower's
                                     panels: Muster, Forge, Berth and Lift (§16)
```

- **`WorldCamera`** (`world/world_camera.gd`) frames the party **the way Elden Ring frames its
  rider**: behind and a little over the leader, looking just past their head (`lift` 2.2 m over
  their feet) so they stand low on the screen with the world ahead of them, at a tilt of 14° over
  the horizon, a bearing of 45° to start, an arm of 10 m (Roberto, October 2026: 13 m felt too
  distant and 4.5 m too close, with the party beside the leader to keep in view) and a 55° lens; **a
  fifth longer on a mount** (`MOUNTED_REACH`), easing out as the leader mounts and in as they get
  down, so the horse is seen whole. **One framing serves every
  place** — the sands and the Tower's halls — read from `world/framing.tres` (`CameraFraming`), so
  tuning it tunes them all; indoors its arm stops at the walls like at any other stone.
  **The player turns and tilts it** with **the mouse** (`MOUSE_TURN` 0.15° a pixel, `MOUSE_TILT`
  0.1°) or **the right stick** (`turn_left`/`turn_right`, `tilt_up`/`tilt_down`) at `TURN_RATE`
  (120° a second) and `TILT_RATE` (45°), easing there (`TURN_EASE`), the tilt held between
  `TILT_LEAST` (−25°) and `TILT_MOST` (60°). **Tilted down to look up, it swings under toward the
  leader's feet and shows the sky**: the arm draws in from `distance` at the framing's own tilt to
  `near_distance` (5 m) at the lowest (`_reach()`), and lengthens a quarter looking down. **It rides a
  spring arm, as Elden Ring's does, turning about the leader's head**: the focus is their head
  (`CameraFraming.pivot`, 1.6 m over their feet, higher on a mount), and the arm runs from it up to
  the height the framing looks from (`lift`, 2.4 m) and out along the angle and bearing
  (`_arm_vector()`). A ball `ARM_RADIUS` (0.2 m) wide is swept along it (`_free_arm()`,
  `cast_motion()`) and stops at the first solid thing in its way — the ground, rock, the tower, any
  wall: `ARM_MASK`, the World and Ground layers — and the camera sits there, in front of it, drawn
  in at once and let back out slowly (`ARM_EASE`) once the way is clear (`arm_length()`,
  `full_reach()`); a ray along the same line catches what the ball already touches where it starts,
  and the arm never comes in past what stopped it. Its focus trails the leader by an easing, but
  **not in height while something carries them** (`_carried()`: the platform under them moving,
  the Tower's lift), where it follows exactly: trailing the lift would sink the focus into the deck
  going up, snapping it back over and over, and leave it over their head going down. **What it
  looks at comes down with it**
  (`_place()`): 2.2 m over the leader's feet at full reach, their head as the arm comes in, so the
  camera always looks the same way and, hemmed in by a wall, ends close in front of their face
  looking at it (Roberto, October 2026: it used to collapse onto a point over their head, which hid
  them). The leader fades only once the camera is all but inside their head (`NEAR_FADE`, 0.2 m).
  **It never shows what lies under the ground**: the ball keeps it 0.2 m off every surface, the arm
  stops short of any water's surface under its end (`_above_water()`), and an eased focus that
  cuts a corner into a rock is put back on the leader's head at once (`_buried()`); the terrain
  probe stands it at 1,296 places, turns and tilts round cliffs, dunes, the tower, the forest and a
  pool and fails on any under the ground, inside rock, under water or behind something solid.
  **Nothing solid is ever seen through or faded**
  (Roberto, October 2026: the tower faded, and the circle cut the dunes): the arm is the line from
  the camera to the leader, so whatever would hide them brings the camera in front of it instead.
  **The mouse is the camera's while exploring**: it captures and hides
  its pointer whenever it may turn (`_hold_mouse()`), and shows it again the moment the party is
  held, the pause menu opens, or the camera leaves the scene. `turn()`, `tilt()`, `face()` and
  `pitch_to()` do it from code. Walking reads the camera's right and back each frame, so up is
  always up the screen, however turned. `yaw()` is the bearing in radians.
  **Trees are the one thing the arm passes, and the one thing opened round the party**
  (`assets/shaders/sight.gdshaderinc`, included by `foliage.gdshader` and acting on the kinds with
  a crown, `crowned`): a tree's trunk stands on the Barriers layer, which walkers bump into
  and the arm ignores, so a forest never shoves the camera into the party's backs; instead every
  fragment of a tree inside the cone from the camera to the leader's middle — `Overworld.SIGHT_BODY`:
  4 m round them at their middle, 1 m over their feet, clear in its inner half and thinning out to
  a soft rim, and more than 0.5 m nearer the camera along it than they are — is opened, and so is
  any leaf within `SIGHT_LENS` (2 m) of the lens, thinning out to twice that, so a crown overhead or
  layer on layer of leaves never hides them. **It dissolves in clumps, never in a screen of
  pixels**: where a tree is only partly covered it is cut against a noise fixed to the tree itself
  (`SIGHT_GRAIN`, three to the metre), so it thins away a few leaves at a time; a per-pixel dither
  there showed as a grid, the 3D being drawn at fewer lines than the screen and scaled up. Nothing lower than a quarter metre over their feet is cut. It is measured
  along the line to the camera, not over the map, and set every frame from the leader's drawn
  position (`Overworld._open_sight()`: `sight_eye`, `sight_feet`, `sight_body`, all zero while a
  fight stands). The camera is placed before anything else runs its frame
  (`WorldCamera.PLACED_FIRST`): read a frame late, the cone's tip trailed the turning camera and
  the cut slid behind whatever it was cutting. What still dithers by the pixel (a cell fading in at
  the edge of what is drawn, grass handing over to the far ring) cuts against `dither()` in
  noise.gdshaderinc, interleaved gradient noise, in place of the 4 × 4 ordered pattern whose
  sixteen cells showed as a grid.
- **Movement is interpolated.** The project turns on physics interpolation
  (`physics/common/physics_interpolation`): walkers move in the 60 Hz physics step and every frame
  draws them between their last two steps, so walking is smooth on a 120 Hz screen, where it used to
  stutter. Two rules come with it. **Anything moved every frame rather than every step** — a camera, a
  tweened battle unit, a billboard, a bobbing relic — is set `physics_interpolation_mode` OFF, or it
  lags a step behind itself (`battle.tscn`, the world camera, residents, pickups, the dust and the
  title's camera are). **Anything teleported calls `reset_physics_interpolation()`**, or it glides
  from where it was. The world camera eases toward the leader's *interpolated* transform, so it
  follows what is drawn rather than the step.
- **`PlayerBody`** is a `Walker` — a `CharacterBody3D` with gravity that turns to face where it goes.
  WASD is read against the current camera's right and back vectors, so up is always up the screen,
  eased toward `speed 6` m/s. **Whatever stops the player owns its hold**: `freeze(reason)` and
  `thaw(reason)` take a `PlayerBody.Hold` (`BANTER`, `RESIDENT`, `NPC`, `PANEL`, `BATTLE`, `DOOR`,
  `MENU` — the pause menu's, taken on its `shown` signal),
  one per system that can stop them, and `is_frozen()` is true while any is held — so a talk
  ending under a panel, or a panel closing during a fight, never hands the player back early, and a
  mistyped reason fails to compile rather than leaving them frozen. `shelter(time)` makes it
  untouchable for a moment, and `touchable()` is what the packs ask. **It jumps** on `jump` (Space, Cross; `Walker.jump()`: `JUMP_SPEED` 9 m/s,
  about 1.7 m (Roberto, October 2026: a bit higher than the 1.3 m it was), steering only `AIR_GRIP` in the air; walking off an edge falls the same way) and
  emits `jumped`. **It dashes** on a tap of `dash` (Shift, Circle; `Walker.dash()`): a burst of
  `DASH_SPEED` 16 m/s for `DASH_TIME` (0.25 s, about 4 m) the way the stick points, or the way it
  faces, no oftener than every `DASH_REST`; **once in the air** too, hanging there while it lasts,
  which a landing gives back; and on ground that falls away along that way (steeper than
  `DASH_SLIDE_FROM`, −0.15) **a dash drops into a slide** instead, which carries it down the slope
  (sets off at the dash's half speed or its own, turns only slowly, `SLIDE_STEER`, is pulled faster
  by `SLIDE_PULL` a unit of grade and slowed by `SLIDE_FRICTION` on the level, up to `SLIDE_MOST`
  16 m/s, ends of itself below `SLIDE_LEAST`, and after `SLIDE_HOLD` ends when the button is let
  go). It emits `dashed`. **Held, `dash` runs**: `PlayerBody.pace()` is half again the walk
  (`RUN_SCALE`), and the body sprints. **Slopes change the walk**: `grade` is the rise over run
  along the way it goes, and a climb steeper than `CLIMB_FROM` (0.2) slows it toward `CLIMB_SLOW`,
  a descent toward `DESCENT_SLOW`. **Stairs do not** (Roberto, October 2026): on built stone
  (`on_stairs()`, a short ray under the feet finding the group `stone`: the Tower's stairs, its
  base, its floors; rayed, since a walker standing still touches nothing to read it off) a walker keeps its full pace, a dash is a dash, and no slide starts or goes on — stairs
  are walked, run and dashed, slopes slid. Every walker tells its body how it moves each step
  (`Avatar.set_motion()` with an `Avatar.Motion`: `GROUND`, `SPRINT`, `DASH`, `AIR`, `SLIDE`, `SWIM`), so the body plays the take-off,
  the jump's loop and the landing, the dash, the sprint, the slide, and leans into a climb or back
  against a descent (§18). **Moves are heard as moves**: a slide or a dash lays no footfalls, the
  jump, the landing (from a fall faster than `LAND_HEARD`) and the dash play sounds of their own,
  and a slide hisses for as long as it lasts, louder the faster (`_hush_slide()`); the footfalls
  used to run on at eight a second under a slide.
- **`FollowerGroup` and `Follower`.** One follower per party member after the leader, each holding a
  **slot in a diamond** the way Final Fantasy XV marches: `PlayerBody.slot_for(place)` gives the two
  flanks (`SLOT_BACK 1.75` m behind, `SLOT_ASIDE 1.75` m aside) and the tail (`SLOT_TAIL 3.5` m
  behind), all in the leader's own frame, so the shape turns with them. A follower *gravitates*
  toward its slot — it is never pinned to it — catching up at `1.25 ×` the leader's speed.
  `FollowerGroup.form()` rebuilds the line whenever the party changes.
- **Nobody stands inside anyone.** A follower's mask takes in the world, the leader and the other
  followers, so the bodies are solid; the leader's does not, so the party never blocks the player.
  Instead each follower **yields**, the way the reference project's NPCs do: `crowd_push()` sums an
  away-vector from everyone inside `PERSONAL 1.2` m, weighted by how close they are, and the steering
  adds it at `0.5 ×` the leader's speed once it is worth more than `YIELD_STIR 0.15`. Walk into a
  marcher and they step aside.
- **They walk into place, they do not rain down.** `Follower.setup()` places each one on its slot and drops it
  onto the floor the **leader** stands on: `_grounded()` rays only from half a metre above to
  `GROUND_DROP 1.2` m below that height and only accepts an up-facing surface, so a deck overhead or
  a ramp buried under the floor can never claim it — the bug that put the party on the tower's
  second floor, or dropped it out of the world. With no floor there at all it musters on the leader.
- **They go round what is in the way** (context steering, `Follower._steer()`). Every tick a
  follower scores a dozen headings by how far each leads toward its slot, less how much stands in
  its way — a prop or wall within `PROBE 1.6` m, ground that rises more than a walker climbs or is
  too steep to stand on at 0.6 and 1.2 m ahead, or someone of the party standing that way — and
  walks the best. One that still stalls against something follows along it to the clearer side
  for a second, and one left more than `LOST 28` m behind catches up at its slot. A follower put
  down outright (catching up, the trail forming, after the lift) is set where its body fits and
  the leader can see it (`Follower._fitting()`), on the way from its slot toward the leader: the
  Tower's walls are shells, so a body set down inside one touches nothing and could never get out. Circling a rock
  formation's cliff, the old seek-and-push left a follower 48 m behind for most of the walk; now
  none strays past 3.2 m (the world probe checks it).
- **They are not twitchy.** Following has hysteresis: a follower starts walking only when its slot is
  `SETTLE 0.6` m away and stops again within `REST 0.25` m, so a step by the leader no longer
  shuffles the whole line.
- **They jump, dash, run and slide with the leader**: each springs or dashes a beat after them
  (`JUMP_LAG` 0.12 s a place in the trail, on `PlayerBody.jumped` and `dashed`), runs while the
  leader runs (catching up at `SPEED_EDGE` times the leader's `pace()`), and slides while the
  leader slides.
- **They linger.** Once the leader has stood still `LINGER_AFTER` (5 s) and a follower has come to
  rest, it **lingers**: it stays where it is whatever the leader does, each on its own, never
  talking and never turned to the others, until the leader walks off further than `LINGER_REACH`
  (9 m), when it runs after them. It holds **one pose of its own on a loop, and never changes it**
  (Roberto, October 2026: one animation for their personality; `Character.linger()`: the
  Character's own `linger_pose` once Roberto sets it, otherwise a placeholder picked from its
  set for the attribute their Identity leads with, `Character.RESTING_BY_LEAD`: Strength's guard,
  folded arms and raised shield, Dexterity's squat, crouch ready to spring and folded arms,
  Intellect's spell held in the hands, torch and squat, Psyche's kneel, lantern and folded arms), turning slowly to look
  a way of its own (`GAZE_SWING` either side). The same pose is the one it stands in on the Party
  page's profile. **A lingering
  companion can be talked to**: within `Overworld.TALK_REACH` (2.5 m) the prompt offers "Talk with
  …", and the talk opens the Hades-style conversation between the leader and them, the two turned
  to each other, with the next of the placeholder banters (`Overworld.BANTERS`,
  `dialogue/library/banter_*.tres`, Roberto's to write).
- **Everyone faces where they walk.** `Walker._turn()` eases the body's yaw toward its motion every
  frame, and `floor_snap_length` keeps them on slopes, so the tower stair can be climbed.
- **The map.** `WorldMap` (`interface/world/map.gd`) draws one **pre-rendered aerial image** of the
  whole continent (`world/terrain/gaea/baked/map.png`) and paints marks on it from world coordinates,
  each name in the `Tag` face with an ink outline so it reads on sand and sea alike. The picture is
  drawn only inside its own four corners (`_sheet_outline()`), and the map past them is filled with
  the mean colour of the picture's edges (`_sea()`): drawn over the whole map, zoomed out it
  smeared its edge pixels across the dark in streaks.
  **It is the pause menu's map and the only one**: the corner map over the world, which followed
  the party inside a compass ring, was let go (Roberto, October 2026: the continent is too large
  for it to say much, and the map is a key away), and with it the setting that held it still.
  **It shows only the way**: the Tower and the party, never a pack or a relic (Roberto, October
  2026: "just an orientation visual"), and the player's **pins**, in the beacons' pale blue
  (`Palette.BEACON`). **Every pin also stands a beam of light in the world** (`Beacon`,
  `world/beacon.gd`, after Elden Ring's beacons): an upright quad on the ground at the pin, turned
  to the camera about its own axis, brightest down its middle and at its foot, never fogged and
  widened with distance so it reads from across the map (`world/beacon.gdshader`; colour, width
  and fade in `world/beacon.tres`, a placeholder look). The overworld raises them as it loads and
  again whenever the pause menu closes, since its Map is where pins are set
  (`Overworld._raise_beacons()`). The pause menu's Map page shows the whole sheet and
  **zooms and drags** like an image program's hand tool: the wheel and a pinch zoom round the
  pointer (`zoom_at()`, up to `ZOOM_MOST` 12×), a drag or a two-finger swipe slides it
  (`pan_by()`), held on the sheet, and in marker mode (`marking`) a click that did not drag sets
  or lifts a pin; the page's own keys zoom and show the whole map again (§17). The sheet is drawn as one textured polygon (the
  circle, or the page's rectangle) whose corners carry the sheet's coordinates, so turning,
  zooming and panning are all one mapping.
  **The Gaea baker paints the sheet**, north up (`WorldMap.sheet_turn` 0°), from the same
  height and colour fields it exports. Its rectangular world extent is `WorldMap.sheet_size`
  (4608 × 10240 m), centred at `WorldMap.sheet_middle` (0, 3072). The mapping preserves equal
  scale on both axes instead of stretching the long continent into a square. No window is
  needed to rebuild it.
  It fills the **Map page** of the pause menu, where `pinning` is on: clicking the
  sands drops a pin, clicking a pin lifts it, and the pins live on the run (`SaveData.map_pins`,
  saved). Elden Ring's "find the map fragments" comes later; today the whole sheet is shown.
- **`EnemyGroup`** (`world/enemy_group.gd`, the overworld's `Pack1..5`) is a pack that **travels
  together** (GAME.md, Encounters): one `Avatar` for every foe of its `Encounter` (`figures`, the
  Nightmares then the villains), the first leading and the rest in a loose wedge behind, tinted and
  scaled by stature. Its moods: **CALM** — it wanders round `home` within `wander_radius`, pausing
  between walks, or walks its route when it has `Marker3D` children named `Waypoint…`; **ALERT** —
  it has seen the party and stops to face them for `alert_time`; **CHASE** — it runs at them at
  `chase_speed`; **RETURN** — it lost them for `lost_time`, strayed past `leash` from home, or the
  party became untouchable, and walks home. **It sees only in a cone** (`sight_range`,
  `sight_angle`) in front of it, never behind, so the party can walk up on it unseen. Touching
  (`touch_range`, any figure) emits `engaged(group)`. It walks on the ground (`Terrain.ground_at()`) and only where the world's
  `_walkable()` lets it — dry enough to stand, not a cliff — so it never wades after the party. Its
  figures have no collision.
  **A pack can lie in wait** (`dormant`, the mountains' `Golems1..5`), after the reference
  project's golems: in **DORMANT** each foe lies as a boulder (`guise`, a rock scan sized by
  `guise_size` and the foe's stature, painted with the ground's own stone and sunk a quarter into
  the ground), its figures hidden, the pack still and off the map, with only a slow
  breath out of step between the rocks to give it away. Once the party is within `rouse_range`
  (7 m) it goes **ROUSING**: the rocks shake and rise over `rouse_time` (1.25 s), nothing stops
  it, and then the foes stand where they lay and **CHASE**. Back home after a chase it lies down
  again. Its basin is a clearing in the rock with rough boulders strewn round its rim, so
  the golems' rocks are among others.
- **`Npc`** (`world/npc.gd`/`.tscn`) is someone standing in the world who talks: a `Character`
  sheet (GAME.md gives everyone one), a `role` and, for a merchant, its `stock`. A **recruit** joins
  the roster once spoken to, and is not placed again once the run has them; a **healer** takes scars
  away, a **smith** raises a ring's tier and a **merchant** sells, each through the `ServicePanel`
  after the talk. **`NpcHost`** (`world/npc_host.gd`) is the one flow for every NPC, the world's
  and the Tower's: what the prompt offers as the party walks up (`cue()`, which the world shows,
  §16), the `Conversation`, then the recruit or the service. It acts only on talks it started, so
  the Tower's residents can share its `Conversation`. **For this developmental phase no NPC
  stands in the open world**: the Healer, the Smith and the Merchant keep Floor 1 of the Tower,
  and every companion already on the roster waits there too (§13, §16).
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
  taken is in the bag it opens on.
- **`TowerStation`** (`world/tower/tower_station.tscn`) is an `Area3D` reach box with a tinted plinth and a floating
  name; the world's tower door hides both.
- **Sight.** Relics fade in within the PlayerBody's `sight` (24 m) over an 8 m band, and out
  beyond it. Packs are never faded: they are seen from as far as anything is (Roberto, October
  2026), and the probe checks one is whole from 60 m off.
- **Bounds.** There are no walls anywhere, visible or not. The continent is ringed by the sea; the
  party can wade out and swim, and what stops them going far is shown, not blocked: out over the
  deep sea something vast circles closer and strikes (§15a).
- **Every body is a `Avatar`** (`characters/avatar.tscn`), the same stand-in the battle uses.

**Battles happen where the pack is touched.** A pack engaging:

1. freezes the PlayerBody, takes the bearing and holds the sands still (`Actors` is disabled, so
   nothing walks, bobs or triggers);
2. `GameState.start_battle()` records the encounter and where everyone stood;
   `SceneManager.swap()` fades to black and `_host()` instances `battle.tscn` with `hosted`, on the
   pack's spot, turned to the bearing; the walkers, the pack, the HUD and whatever stands on the
   battlefield (props, relics, another pack) are hidden, and everyone walks on from where they stood;
3. the battle's camera takes over and the fight runs;
4. on `dismissed`: a banishment travels to the tower; a defeat (`abroad` false) reloads the world
   with the party at the door; a win cuts back — the stage is freed, the beaten pack removed,
   everything shown again, the parade re-formed, the Eye made current, and the PlayerBody granted a
   2 s respite, which also turns every chasing pack back home.

**Choosing the site** is `BattleSite`'s (`world/battle_site.gd`), a plain object the Overworld
builds over its terrain, its waters and its physics world (`BattleSite.over()`, kept as
`Overworld.site`) and asks when a pack touches the party; the probes ask it the same questions of
the whole map. **The bearing**: the battlefield is centred on the pack and turned so its local +x —
the foes' side — runs from the leader to the pack (`BattleSite.bearing_toward()`). When the ground that way is not
**usable and gentle**, it turns a sixteenth of a turn at a time either way, out to an eighth, and
takes the first bearing that is; failing that, the gentlest usable one. A court is **usable** when
it stands on ground at least `SHORE_MARGIN` (0.3 m) above every water (`BattleSite.is_dry()`: the
`is_dry()` of the sea, each pool and the river) and **gentle** when it lies within `COURT_RELIEF`
(1.5 m) of its own level with nothing under it steeper than `STAGE_STEEP` (35°). Only the court is
asked, since nobody walks the march lanes past it any more. Whatever overlaps it on the World and
Roamers layers (`BattleSite.blockers()`, a shape query as tall as any relief, which cannot find the ground
because the terrain is on its own layer) hides for the fight. The terrain probe checks every
pack's home from eight directions, so a pack Roberto places where no battlefield fits is caught
before it is played; a pack touched elsewhere on its rounds, somewhere wet, falls back to
`BattleSite.clearing()`, which searches eight directions every 4 m out to 48 m for the nearest usable,
gentle spot. (The court words above name the footprint, `COURT_SIZE`; it holds two lineups now.)
`BattleSite.covers()` says what stands on a staged court, for hiding it. Nothing is levelled for
the fight (§15a).

Collision layers, named in `project.godot` and once in code, in `PhysicsLayers`
(`core/physics_layers.gd`), so no script spells a bit by hand: **1** World (the tower and its
floors), **2** PlayerBody, **3** Roamers, **4** Followers, **5** Barriers (solid to whoever walks and
passed by the camera's arm: a tree's trunk, and the invisible height kept over a hall's low near
walls so nobody jumps out, which used to stop the camera's arm short against nothing it could
show), **6** Ground (the terrain and the shore, §15a). Walkers mask World, Barriers and Ground; station and relic
areas watch the PlayerBody only. `GroundRay` (`core/ground_ray.gd`) is the one ray anything casts
to find the ground under a point — a battle's units, borders and camera — so a fight stands on
whatever the Ground layer holds.

**Every physics query in the game goes through `SpaceQuery`** (`core/space_query.gd`): a ray
(`ray()`, `blocked()`), a point (`inside()`), a shape set down (`overlaps()`, `overlapped()`) or
swept (`sweep()`), each answering a typed result rather than a Dictionary. It uses Godot 4.8's
queries that write into a result kept for reuse (`intersect_ray_into()` and its kin), and keeps
one query and one result of each kind for the whole game, so the rays cast every frame (the
camera's arm, a follower's way ahead, a footfall's ground) allocate nothing. That holds only
because every query runs on the main thread and none inside another: **a result is read at
once and never kept**, since the next query writes over it (a helper that needs an answer past
another query copies out the number, as `Follower._floor_under()` does, a point or
`Vector3.INF`). The probes keep their own direct queries, as an independent check.

---

## 15a. The terrain — `world/terrain/`

**The Gaea assembly** (`world/terrain/gaea/`) supplies the playable overworld's terrain.
`bake.py` composes the seven archived independent height/colour exports with the placements,
elevation transforms and feathered coverage masks in `layout.json`. Height and colour share
their transforms; overlap colours blend in linear light, while region/life controls remain
separate. Its float32 EXR, sRGB colour image, RGBA control map and generated terrain scene
(`world/terrain/gaea/baked/terrain.tscn`) cover 4608 × 10240 m on a 2305 × 5121 grid at 2 m.
Source footprints remain square; directional fades
keep the north–south canyon open and the coastal cliff outside the mountain's core. Exclusive
source interiors are preserved, overlap heights receive local smoothing, and a protected Tower
plaza stays at zero. Southern beaches use the desert's colour tinted golden, with a gentle
height ramp, damp sand and grass exclusion; their grading keeps the waterline's position.
The continent's curved outline is independent of the source bounds (`landmass` in the layout),
with a shared shore and seabed profile. Only uncovered connecting ground is extrapolated from
neighbouring sources. Curved fades and diagonal placement blend the hills into the forest and
bring some ridge and cliff relief into their northern slopes. Beach widths vary along the coast.
`overworld.tscn` instances that generated terrain. The Tower and protected plaza stand at the
white desert's centre, world origin; existing nearby encounters and pickups keep their positions.
The existing sea, sky reflections, surf, foam, shore sounds, ripples and sand marks read the new
terrain. Hills and forest grow the existing Meadow grass and streamed placeholder trees from
the generated control map. Distant trees use 512 m chunks and omit an unused per-instance fade;
the larger world's shader uniform capacity is 262144 slots.
There are no inland lakes or rivers. The old Outcrops has no layout and the old LavaField has
neither map nor layout, so those placeholders cannot overlay the authored ground. Moon shadows
are rebaked into `world/terrain/gaea/baked/moon_shade.png`, including the Tower; their shader
registration derives spacing from the terrain extent and image dimensions rather than assuming
one metre. The pause map uses the baked rectangular `map.png`, with matching bounds and uniform
scale on both axes. `preview.tscn` remains a terrain-only inspection camera. The combination
draft is never a bake input; the larger continent's traversal routes and encounters remain
authoring work rather than a promise that every imported cliff is climbable.
`world/terrain/gaea/README.md` documents the pipeline;
`tests/terrain_bake_test.py`, the `gaea` probe and the playable `landscape` probe verify it.
The terrain probe uses `tests/fixtures/legacy_overworld.tscn` for its archived procedural-map
regressions; the world and menus probes exercise the new playable continent.

**Imported ground colour** is `Terrain.colour_map`, independently optional from `ground_map`.
The terrain shader samples it as `source_color` without brush warping, aligned to height samples,
and replaces procedural albedo while keeping normal detail, roughness and lighting. CPU reads
use `colour_at()` with bilinear interpolation in linear light; the cache is invalidated when
the texture changes. `dust_at()` derives its dust tint from it. Without a colour map the existing
procedural material remains active, including in standalone battles.

**The ground is one heightmap.** `Terrain` (`world/terrain/terrain.gd`, `terrain.tscn`) builds
everything from its `heightmap`: a float EXR in metres. The current map is the Gaea bake above;
the archived procedural map is `world/terrain/height.exr`, **6657 × 4289 samples at `pixel_size`
0.5 m** (3328 × 2144 m), centred on (−512, 0, −144). What makes a
good one — format, orientation, the rules the game relies on, and how to export from Blender or a
terrain tool — is `documents/TERRAIN.md`, written for Roberto. The placeholder continent is
written into that same file by `world/terrain/placeholder_world.gd`, so replacing it is replacing
files.

**The archived placeholder continent** is laid out north up (`u` east, `v` north; world x = u, z = −v), four
regions melted into one coast (a smooth union, `UNION` 140 m, cut by coves): **the white desert**
round the tower (`DESERT_RADII` 780 × 640 m, twice the width it had, Roberto, October 2026) with
dunes 80 m apart rising from about a metre near the tower to ±4 m, taller toward the east, fields
of big dunes to about 30 m and flats of crescent dunes to 9 m, every dune easing out over the last
`SHORE_DUNES` before the sea so the sand runs down as a beach about 120 m wide; four dry lakes
crusted with salt, seven pools and six clusters of rock formations; **the mountains** to its west
(`RANGE_MIDDLE`), foothills of 24 m rising to massifs (`PEAK` 200, which the slope cap and the
trails' walls hold to about 75 m: ground between two trails 150 m apart can rise no more than
about 60 m over them at a walkable slope), cut by **valleys** along three trails and their connectors — a flat
floor 22 m wide (`VALLEY_HALF`), graded at most 0.08, with a packed-dirt path 3.6 m wide down its
middle (`PATH_HALF`) and grassy verges either side — that open every hundred metres or so into
seven round basins 60 to 68 m across (their floors weighing `BASIN_HOLD` times a trail's, so no
trail crossing one tilts it), two of them holding tarns; and **the forest** (`WOODS_MIDDLE`,
430 × 560 m) wrapping round the mountains' far end, hills of 16 m on a 10 m base, lush soil
(`WOODS_LIFE` 0.78), and two rivers (trails there are narrow, `TRAIL_HALF`, the floor a valley's
only in the mountains); and **the volcano** (Roberto, October 2026: "a volcano biome with lava
lakes and rivers just like Mt. Gelmir") north of the mountains, joined to them and to the forest
by land: a cone (`VOLCANO_MIDDLE` (−880, 620), `VOLCANO_RADII` 360 × 300 m, `VOLCANO_PEAK` 170 m,
which the slope cap holds to about 115) scored by gullies, a crater 70 m round and 28 m deep in
its top holding a lake of lava, three flows (`LAVAS`) from vents just outside its rim down its
flanks, two into lakes on level benches at its foot (`_volcano_land()`) and one to the sea, black
ash and basalt for ground with nothing growing on it, and rock all round its coast, never a beach.
It counts among the mountains in the ground map's region (0.5) and plays their ambience; the lava
map says it is volcanic (`_volcanic()` folds it into the regions as mountains, `_land()` gives it
its own ground). Where it stands is a placeholder of mine, north for room; the map grew north to
hold it. **The lava is laid after the water is settled** (`_lay_lava()`): a lake's surface stands
`LAVA_LAKE_SINK` (1 m) under the lowest ground just past its shore, a flow's `LAVA_SINK` (1.5 m)
under the land down its course (eased, never rising, no lower than a lake it runs into or the
sea); the ground under them is flattened to their surface and their banks raised into a levee
1.5 m over it across `LAVA_EDGE` (2 m), falling back to the land over `LAVA_LEVEE` (3 m), the
lowest of them where two meet; then the map is capped once more. It writes **the lava map**
(`world/terrain/lava.png`, 1024 × 1024, a texel a metre round the volcano, its square in
`lava.tres`): red how much of a texel is lava, green how much of its glow reaches the ground
(falling off over `LAVA_GLOW`, 30 m), blue how volcanic the ground is, alpha how hot the lava runs
(cooling down a flow to `LAVA_COOLEST` 0.45 by 600 m, the lakes 0.9); and its layout
(`LavaLayout`): the lakes and their levels, a glow every 24 m down each flow, the vents and the
mouths. The layout was first drawn in the fixed camera's 45° frame, which wasted
half the square heightmap; north up, the map is a rectangle 1.4 times the old one's samples for a
desert four times the area. **The valleys' walls are gentle and capped**: from the floor they ramp
up over `RANGE_WALL` (26 m) to at most `WALL_CAP` (7 m) above it, then rise no steeper than
`WALL_SLOPE` (0.55, about 29°) toward the peaks, and crags stand at least `CRAG_CLEAR` (36 m) off
a path, so walking a valley is never walking a slot between cliffs. The first cut (5 m trails
between walls capped at 10 m and 40°) read, in Roberto's words, as a mess with hardly a path worth
taking. **A trail's bed follows the land's lower
envelope** (`_trail_beds()`: averaged along it but never above the land, a cove's beach
included, then lowered wherever it would climb or fall steeper than its grade), so it runs in a
cutting through a rise and never along an embankment over a dip, which the cap would leave a
narrow ridge.
**The lava** (`LavaField`, `world/terrain/lava_field.tscn`; `assets/shaders/lava.gdshaderinc`)
was drawn after research, as the water was (80.lv, "Making Lava for Games"; Clark, "Volcanoes and
the Color of Lava"; the USGS on pāhoehoe): lava at 1000–1200 °C glows red to red-orange, the
yellow-white of photographs being only a camera's saturation; it wears a skin of dark, glassy
basalt broken into plates, the red showing through the cracks between them, wider where it runs
hotter; the plates ride the flow, faster where it is steeper and in a flow's middle; a lake crusts
over and barely stirs. The ground's shader lays it where the map's red says (`lay_volcano()`):
plates 1.6 m across (`lava_plates()`, a Voronoi pattern, the crack where the two nearest cells
meet), carried down the slope of the ground under them by the flow-map method (two copies swapped
every 7 s, each phase offset by a slow noise so the swaps never pulse together), torn open over
molten patches where it runs hot (`lava_surface()`), coloured on a blackbody ramp from a dull red
to a yellowish orange (`lava_colour()`) and given off as emission well over 1, so the bloom takes
it; the crust is near black and glassy, its plates' edges rounding down into the cracks, and
thicker toward the banks (the map read at a coarse mip). Round it the ground gives off its glow in
the lava's colour (the map's green), and on the volcano the ground is ash and the rock basalt
(`volcanic_ground()`), the rock's shader blackening the outcrops and boulders there and taking the
glow too. `LavaField` hands the map to the shaders (`lava_map`, `lava_area`), stands a warm light
(no shadow, faded out past 160 m) over every glow and round every lake, sends embers up from the
vents and lakes and steam up where a flow meets the sea (its `Ember` and `Steam` children are the
looks, copied to every spot), and **burns**: the leader stepping onto lava is set back where they
last stood clear of it (1.5 m all round), the party regrouped and "The lava burns." told across
the top (`Overworld._on_burned()`) — the limit shown in the world rather than a wall, and no
damage until the rules say what lava does. The scatter is kept off it
(`ScatterPlacer.keep_off_lava()`), and the place reads as "The Volcano" (a placeholder) while the
leader stands on its ground; it has no ambience of its own yet.
**No slope on land is steeper than `CAP_SLOPE` (0.8, 39°)** (Roberto, October 2026: no abrupt
falls a walker cannot climb back up). Once the bands are built, the master caps the whole map
(`_cap_slopes()`): the land beside a trail's bed is raised wherever it lies lower than that slope
allows (so no bed runs along a drop), then whatever stands steeper over the ground round it is
lowered — each a cone of that slope found by two sweeps over the map (`_sweep_cone()`, as a
distance field is; about 8 s). Under the sea it reads the ground no lower than `CAP_UNDER` (2 m)
under the surface, so the coast comes down to the water no steeper either. The water is then
settled into what the cap left (`_settle_water()`): every river's water stands under the lowest
ground within `RIVER_DRAWN` (11.5 m, where the River node draws it) that is not its own channel,
less its lip, never rising downstream and smoothed; every pool's under its lowest rim; their beds
and bowls are dug again under the new water, their **banks laid back** no steeper than
`BANK_GRADE` (0.3: a pool's beyond a flat apron, a river's for `RIVER_RAMP`, 18 m, but never into
a pool's apron, `POOL_KEEP`, so no river pulls a pool's water down), and the map is capped once
more; then, since capping round what was dug can lower a bank under its water again, the water is
settled a second time (`SETTLE_ROUNDS`), its beds and bowls alone dug under it and the map capped
round them, which only brings a bank down toward its own water's level. Without the laid-back
banks a pool settled metres down sat in a crater of the cap's slope and a river in a trench. The terrain probe
holds the result to it: from the Tower's door, on a 2 m grid (`tests/walk_reach.gd`, `WalkReach`),
walking up to 45° or a jump's height, falling and swimming short of the deep, **no reachable cell
drops to a neighbour it could not climb back up to, onto land or into the sea, and none is a pit**
(the map before had about 15 km of such ledges). Only the rock meshes stand sheer. The crags and
sea cliffs, which once stood on faces steeper than 1, now stand on the cap's faces
(`CRAG_STEEP` 0.6 every `CRAG_STEP` 40 m, `COAST_STEEP` 0.55 every `SEA_CLIFF_STEP` 28 m), about
350 meshes in all.
**The continent stands high over the sea on rocky sides** (Roberto's call, after the Amalfi
Coast): the sea lies at `SEA_LEVEL` −11 m, well under the land, and everywhere but the desert the
coast is a rocky side (`_coast()`, `_cliffy()`): the land rounds over a shoulder `SHOULDER` 12 m
wide, the grass giving way to scrub and rock showing through it in patches (the rock comes in by
slope gradually outside the mountains, `_finish_row()`), into a face whose run is `CLIFF_RUN` of
its height (at least `CLIFF_LEAST` 6 m tall) down to deep water at its foot, with limestone faces
stood along it as meshes (`_stand_sea_cliffs()`). **The land comes down to the sea only where
sand meets it**: all along the desert, and in the coves the coast cuts in and wherever a river
reaches the sea, as a beach rising no steeper than `BEACH_GRADE` (0.1) from a 14 m low beach, and
running at most `BEACH_MOST` (240 m) inland, twice the width it had (Roberto, October 2026), of
pale pebbles outside the desert. **Beds never step**: a trail meeting another takes that one's bed at the joint (`_joined_beds()`,
within `JOIN_REACH`), and wherever two beds lie near each other they are blended by nearness
(`BED_SOFT`, 7 m) rather than cut over at the halfway line — the cut-over raised a sheer wall
across a valley where two beds differed by metres, cutting the path off. The terrain probe walks
every path cell inland of the waters and fails on any steeper than 26°. **Each river's water is worked out from the land**
(`_level_course()`): the course is walked from its mouth, its water set `RIVER_SINK` under the
lowest land near it and never rising on the way down, then smoothed and the valley carved to
hold it (`RIVER_HOLD`), so no river runs on a bank of its own over the land it crosses — the first
try, levelled from its spring, put the forest's water 14 m over ground 3 m high. It prints the
pools it dug and the middle of every basin, for `overworld.tscn` to place the pools and the
golems. **It runs as ten processes**: GDScript threads contend so badly that ten threads ran no
faster than two, so the master hands each copy of itself a band of rows (`BANDS`, parts under
`user://world_parts`) and puts the parts together, then, once the slopes are capped, writes the
whole map back (`whole.bin`) and hands the bands out again to work the rock out from the capped
slopes (`--finish=`), about two minutes on this machine in all.

**The ground map.** Beside the heightmap lies `world/terrain/ground.png` (`Terrain.ground_map`), an
image of the same size saying what covers the ground: **red is rock** whatever the slope, **green
is damp sand**, **blue is how alive the ground is** — in the desert lush soil from 0.75 up, dry
dirt and gravel round 0.3, sand under about 0.1; **outside the desert it is bands**: a path from
**a path at the top of the scale** (from 0.9, `path_from`; the generator lays them at 1.0), a
grass-green floor from 0.5 (`floor_from`) to about 0.88, where the grass field grows, bare earth
round 0.46, and beach sand under 0.1. The path sits above every grass on purpose: grass fading
into a path then passes through nothing but grass. Two earlier bands drew false paths — a path at
0.3 under grass at 0.66 painted a thin path along every verge, and earth between them a pale rim
along every path — and nothing may grow or be strewn above 0.9 (`ScatterKind.life_most`,
`GrassField.grows_most`), so no tree, grass or boulder stands on a path; **alpha is the
region**: 1 the white desert, 0.5 the mountains, 0 the forest (`Terrain.region_at()`), blended
over `REGION_BLEND` (70 m) and warped by noise so no border runs straight. **The desert is still
white sand**: the generator bakes blue only into its river's bed and a couple of metres up its
banks (`SOIL_REACH`), at half life (`SOIL_LIFE`: soil, never grass), and none round the pools. The
mountains are bare earth (`EARTH_LIFE` 0.46, rising only once the mountains dominate, so no earth
or soil reaches into the desert) with a path down every valley (`PATH_LIFE` 1.0, fading out where
the desert takes over), grass on the valley floors and in the basins (`VALLEY_LIFE` 0.66) and
meadows toward the forest (`MEADOW_LIFE`); the forest is lush everywhere (`WOODS_LIFE` 0.78)
but its paths and beaches. Anything more is
painted (below). It fixes
what slope alone could not: a rock formation's crest and foot are gentle enough to read as sand, so
by slope a formation was rock sandwiched between sand. The sand shader reads it (`ground_on`),
breaks the rock's edge up into scree, and darkens damp sand toward wet. The blue turns the sand
to dark, clumpy soil the violet of the rock where it is lush, to dry dirt strewn with gravel
where it is less so (its edge broken up where the sand swallows it), silt on the beds
themselves, and a `GrassField` without a mask of its own would grow grass on it. **Its
mips are a neighbourhood**: read at mip `stone_reach` (4.5, about 11 m) the red says rock is near,
and stones lie strewn round it, thinning with the distance and gathered in patches a few metres
across (`strewn_stones()`, two sizes, one oval dome to a cell; `stone_patch`), with the
`Scatter`'s boulders standing the bigger ones as meshes. The damp could not stand in for the blue: a resize or a mip of it keeps its edge
sharp, so "near the water" reached only a metre or two past the bed. It is imported **lossless, with mipmaps** (`ground.png.import`): a compressed
splat bleeds. **The region changes what the rest means** (`assets/shaders/sand.gdshader`, the
`regions` group): in the desert, as above, and a dry lake's faint green is a crust of salt in
warped plates (`salt_crust()`) rather than damp; **outside it the ground is kept plain**, as
Roberto asked of a placeholder map: flat colours by the life bands above — earth (a light
limestone in the mountains, `earth_tint`, warm in the forest, `woods_earth_tint`), a green floor
(`floor_tint`/`floor_shade`) under the grass, so the grass grows out of ground its own colour and
never shows soil between its blades (the way Breath of the Wild colours its ground under the
grass), packed dirt on the paths (`path_tint`, `path_edge`) — with no clods, gravel or strewn
stones; **the rock outside the desert a white limestone** like a Mediterranean coast's
(`pale_colour()`, for the ground's rock, the rock meshes, the boulders and the golems' guises
alike), the forest's beaches' sand warmer and smoother than the desert's. The regions blend
wide in the shading too (the desert from 0.56 to 0.94 of the alpha, the forest from 0.44 down to
0.06, broken up by two noises), so no border reads as a line. **The CPU reads the map once**: `Terrain.ground_image()` hands every
reader (the grass fields, the vegetation, the scatter) the same RGBA8 image, and `laid_at()`,
`region_at()` and `footing_at()` read its bytes, so four readers no longer decode four copies.

**Painting the ground.** The ground map is painted in the editor with the **ground painter**
(`addons/ground_painter/`, an `EditorPlugin` enabled in `project.godot`), after the painterly
terrain a Godot user shared, whose splat map is painted live and read through noise. With the
Terrain node selected, a bar in the 3D view's toolbar switches painting on and picks the layer
(rock, damp, life, the region), the brush's size, strength and hardness, and erasing. A drag
casts the mouse into the ground (`Terrain.ground_hit()`, marching a metre at a time and narrowing
in on the crossing) and lays `GroundBrush` dabs along its path (`world/terrain/ground_brush.gd`: a
layer raised round a spot, most at its middle, its rim ragged by noise so a painted patch has a
brush stroke's edge). The ground shows the paint at once through `Terrain.preview_ground_map()`,
which hands the drawn ground a map without taking it as the terrain's own (so the scene never
saves a texture inline); when a stroke ends the grass fields lay themselves again over it, and the
stroke becomes one step of undo holding only the pixels it touched. **Save** (or saving the scene,
`_save_external_data()`) writes the map back to `ground.png` and reimports it. Re-running the
placeholder generator writes over whatever was painted. A map read with `get_image()` is copied
before anything changes it: in a headless run the texture hands back its own image, and changing
it changed the map for everyone.

**Why a heightmap and not a mesh.** Every terrain tool exports one, and Blender renders one from
above. It gives height queries that need no physics (props, the stage search, the sightline, the
sea's depth), a `HeightMapShape3D` for collision, slope-based materials for free, and cuts cleanly
into cells when streaming comes (ROADMAP §1). Gaea and its kind export their mountains exactly
this way, and their erosion carries straight over. **What a heightmap cannot do is a sheer face.**
A cliff that rises 10 m across one or two pixels is drawn by a few long, thin triangles, and
where its edge runs diagonally to the grid it comes out as a staircase of teeth; its shading
stretches down the face too. The placeholder's cliffs rise over `CLIFF` 2 m (four pixels) for
that reason, which still reads as a wall at the game's distance, and the rock's shading is laid
on all three planes (§18) so a steep face never smears. What is steeper than that, or hangs
over, arches or hollows — a cliff face proper, a cave, a building — is a mesh stood on the
ground. **Mountains and trees will be Roberto's own meshes**, made in Blender and stood in the
world as the tower is (a `StaticBody3D` on the World layer, which the camera's arm stops at); until they
come, free scans and kit models stand in (`Outcrops` and `Scatter`, below).

**One file, three readers:**

- **The drawn ground is CDLOD** (continuous distance-dependent level of detail, Strugar 2009): one
  `MultiMesh` of 32 × 32-cell patches, chosen from a quadtree whenever the camera moves half a metre
  or turns — 0.5 m cells within about 64 m of the eye, twice as coarse at every doubling of distance,
  out to 256 m past the heightmap's edge, where the sea takes over. Each patch folds its vertices
  onto the next coarser grid before that level takes over (vertex morphing), so there are no cracks
  and no popping. `assets/shaders/sand.gdshader` reads the heights from a mipmapped R32F texture,
  each level from its own mip, and **works out the shading normal per pixel from the heights**, which
  is why a far patch drawn in 4 m cells still shades its dunes and cliffs sharply. Patches out of
  the camera's view (with a 24 m margin for shadows cast into it) are not drawn: about 60 in the
  exploration view, measured.
- **The collision** is one `StaticBody3D` holding **square `HeightMapShape3D` tiles** of
  `COLLISION_TILE` (1024) samples between edges, each sharing its edge samples with the next and
  those past the map's edge standing at its lowest (`_tile_hull()`), in the group `sand` (for
  footfalls) on physics layer **6, Ground**. Jolt builds a square heightfield in a fraction of the
  time it takes over any other shape, which it falls back to building as a mesh: a 6657 × 3713
  map as one shape took 138 s, as 28 tiles under a second (1025² alone: 31 ms; 1025 × 700:
  518 ms). A heightfield's samples are one unit apart, so its heights are divided by the pixel size
  and the shape scaled back up — in one call, `update_map_data_from_image()`.
- **The queries** — `height_at()`, `ground_at()`, `mean_height()`, `unevenness()`, `steepest_under()`,
  `lowest_under()`, `contour()` — read the same heights bilinearly on the CPU.

**Reading the file.** The EXR is imported as a `Texture2D`, **VRAM Uncompressed, no mipmaps**
(`height.exr.import`), and read back with `get_image()`: an exported game carries no EXR decoder,
and a 16-bit PNG would arrive as 8-bit, 256 terraces. The terrain makes its own mipmaps. The whole
build takes about 0.5 s at 4097², measured, and the world about 2.7 s from load to its first frame
(the sea 0.16 s, the grass fields 0.31 s, the vegetation 0.9 s). The ground's lowest and
highest heights are read from every third sample, a margin wider (`_measure_range()`,
`RANGE_STRIDE`): they only bound what is drawn and searched, and reading all sixteen million
samples one at a time cost a third of a second.

**The camera the ground is chosen for is read from `get_camera_transform()`**, the transform it is
drawn from, never its node's. An interpolated camera reaches a new place a frame late, and
`get_frustum()` follows the drawn transform: read from the node, a camera made current outside the
physics step had half the ground culled for good, because its node never moved again to trigger a
new choice. The game's own cameras are not interpolated; the terrain probe checks one that is.

**The waters are open.** Every water is a `WaterBody` (`world/terrain/water_body.gd`): one sheet
drawn by `assets/shaders/water.gdshader`. **The sea** (`sea.tscn`) has no edge and stands at −11 m.
**A pool** (`pool.tscn`) stands at its own level, and its shape is its basin's: the water shows
wherever the ground dips under its level inside an elliptical patch, `size` across, and nowhere
past it. **The river** (`River`, `world/terrain/river.gd`) is a `WaterBody` whose sheet is a ribbon
laid along a `course` (a `Curve3D` whose points sit on the surface of its water, so it runs
downhill to the sea), carrying its current in the ribbon's second UV; it overrides where it covers,
how high its water stands at a spot and its extent, and shares the rest. Where it comes down to
`mouth_level` it gives way to the sea, whose sheet is drawn a hair over its own; and **the sea lies
calm there** (Roberto, October 2026: they should merge, not meet in a line of foam): every river
joins the group `rivers` as it enters the tree, and the sea stamps each one's bed, and a stretch
out past its mouth, into a `river_calm` field on its shore field's grid (`WaterBody.calm_at()`),
where its shader breaks no waves, runs up no swash and foams at no edge. Every sheet stands
a few centimetres over its water, so the ground's triangles never pierce it and the shader's smooth
waterline shows. Every water joins the `waters` group, and `WaterBody.deepest_at()` tells anyone
how deep the water is over a spot.

- **The water is clear.** It reads the image already drawn under it (a screen texture) and the
  depth there: what lies beneath is bent by the waves (`refraction`) and wavers with a slow moving
  wobble (`refraction_wobble`), so a wader's legs read as under water, dimmed by the water the
  moonlight came down through (`light_path` of the depth) and the water the eye looks back up
  through, green first (`murk`, 0.2 / 0.26 / 0.1 a metre), so the bed sinks gradually into a deep
  violet glow of scattered moonlight (`deep_glow`), the night sky's colour, rather than into black
  or blue, and the moon's caustics play faintly over a shallow bed. A walker's legs show through it; the bed shows near the banks
  and fades toward the middle. The terrain's heights still say where the water has depth at all,
  which draws the waterline.
- **It gives back what stands over it.** Each reflected ray is traced through the image already
  drawn (`traced()`, 24 steps growing by 1.22 from 0.25 m, about 130 m in all, and 7 halvings to
  narrow the crossing to about 0.2 m; Roberto, October 2026, after The Witcher's water: 12 steps
  of 1.3 reached only 19 m and found edges to half a metre, soft and smeared), so whoever wades in it, the
  banks and the rocks show in it, wobbling with its waves — **only what stands above the surface**:
  the trace passes by anything the image shows under the water (a wader's legs, the bed, seen
  through it), which it once gave back as a mirrored figure; where the trace finds nothing, the sky
  is given back (`night_sky.gdshaderinc`) with **the twin moons in it**, drawn from their shape
  (`sky_moons()`, toward the `moon_way` global the night sets from its Moon) rather than read off
  the screen, so they stay sharp at any resolution and break on the ripples into a glittering
  path (`moon_mirror`), and its stars are a second pass (`water_stars.gdshader`). The sky's own
  radiance map is drawn at 1024 (`radiance_size`), which costs nothing since the sky never
  changes, for whatever glossy reflects it.
  How much it reflects is the Fresnel term with a floor (`mirror`,
  0.6), held well up even in a gust, which blurs a reflection rather than erasing it; the trace
  follows a facing a third of the way to the rippled one (`mirror_bend` 0.35), so a reflection
  wavers with the water rather than standing as a crisp mirror image. A star sits still:
  it is found from a calm facing and goes out where a gust breaks the surface.
- **The coast is not a fence.** The beach does not stop at the water: the sand runs on under it
  as a shelf, a few steps to 30 m wide round the continent, easing down to 0.9 m deep at its edge
  (`SHELF_DEPTH`, `SHELF_EASE`), wadeable all the way, and the seabed leaves it over a 12 m drop in
  places and a 40 m slope in others (down to 8 m), then falls away over 45 m to the deep floor at
  −30 m. The surf breaks on a reef edge here and spills over a long shallows there, and seagrass
  grows on the shelf.
- **Waves come in from the deep and break** (the shore field). `Terrain.distance_field()` measures
  how far every spot lies from the sea's waterline (4 m cells, two chamfer sweeps, 13 ms at load),
  and the sea hands it to its shader: crests run parallel to the shore, slowing and bunching up as
  the water shallows, growing taller as they slow, until one grows past 0.78 of the depth under it
  and breaks. **A second, weaker train crosses the first** (`CROSS_WAY`, turned 0.45 rad from the
  shore's normal, 1.31 × as often, at half the height): where two crests meet they heap up and
  break first, so a wave breaks in pieces along its length and at odd angles, never as one line.
  The white roller rides only the crest itself, torn ragged by noise, where the bed climbs, and
  fades over flat shallows, leaving a wash of foam that thins behind it. The big waves of a set
  break at the drop-off, the small ones only near the beach, and each reaches the shore exactly as
  its run-up begins (`assets/shaders/swash.gdshaderinc`, shared with the sand).
- **A wave leaves its mark on the sand** (`swash_left()`, which says how long since the water
  drained off a spot and how near the top of that run it lies, the wave before counted too): a
  glistening film for a second and a half, the sand dark and soaked for several seconds more
  (`soak_fade`), and a thin line of foam bubbles left at the top of each run, fading over a few
  seconds (`residue_fade`), so the beach shows where every wave reached.
  **The field is worked out on the CPU**, which grows with the map's area; a continent will want it
  baked with the heightmap or built on the GPU (ROADMAP).
- **Foam is drawn as foam** (`foam_mat()`): one amount, 0 to 1, gathered from every source — the
  roller, the wash a break leaves, the edge of each run-up, the water touching anything standing
  in it (the depth behind the surface much nearer than the bed, surging as a wave arrives), and
  the ripple simulation's own foam — covers the water in **grainy blotches**: four octaves of
  warped value noise, thresholded softly by the amount (and a slow patchiness), so thin foam is
  scattered ragged patches and thick foam closes into a sheet, with a grain and a speckle of
  bubbles over it. Three earlier tries are worth not repeating: a Voronoi net of bubble walls
  reads as cracked ice at any size, noise stretched along the flow reads as streaks, and the
  crests of ridged noise read as white curving lines.
- **Grass is one field laid round the camera** (`GrassField`, `world/terrain/grass_field.gd`,
  `assets/shaders/meadow.gdshader`), the way Breath of the Wild and Ghost of Tsushima lay theirs;
  the look comes from a `Flora` resource. Nothing about a blade is stored. Where it grows is
  either the ground map's life (a green biome, on soil) or **a mask of its own** handed to it with
  `set_mask()` before it lays itself — in the desert, the Tower's blue grass
  (`world/terrain/flora/tower_grass.tres`), and nothing else. At load the field cuts the land into
  2 m tiles and notes each one with any grass in it (from the mask, or from a mip of the ground map
  that averages a tile's pixels, so a thin line is never missed), by 16 m blocks with their lowest
  and highest ground. Whenever the camera moves a metre or turns, it draws the tiles of the blocks
  in view in **three rings**: the close ring, to 20 m from the eye (the camera stands 12.6 m back
  from the leader, so it holds the foreground and a few metres past the party), with the densest
  mesh (the Flora's full density, curved blades of two segments); the near ring, to 42 m, with every
  other one of those same blades (a checkerboard of the close mesh's cells), straight blades of one
  segment twice as wide; and the far ring, from 36 to 100 m, with an eighth of them, three times as
  wide. **The close ring turns into the near one blade by blade** from 16 to 20 m (the shader's
  `handover`): its extra blades (`CUSTOM1.z`) narrow to nothing while the rest widen and straighten,
  so at its edge it draws exactly what the near mesh draws and a tile passing from one to the other
  changes nothing on screen; a tile is in one of the two, never both. The near and far rings hand
  over by dithering on opposite patterns. **What grass costs is its vertices**, drawn or folded
  (measured: twice the blades cost 1.1 ms more at the Tower, blades twice as wide cost nothing), so
  a blade's tip is one vertex rather than two, and density is spent where it is seen: the Tower's
  grass went from 1.4 ms to 1.0 and the forest's stayed at 3.4 ms while the grass round the party
  grew 1.6 times as thick. Every tile of a ring draws the same mesh, blades spread evenly over it;
  each blade works out in the vertex shader, from where it stands, whether it grows (the mask's or
  the ground's life against its own luck, none on rock, on wet ground or under the sea), the
  ground's height under it (the terrain's heights, through `Terrain.share_relief()`), and its
  height, lean and tint from slow noises; one that does not grow folds to a point and draws
  nothing. The tiles are **never physics-interpolated**: they are handed out afresh as the camera
  moves, and an interpolated tile would slide across from the one it was a frame before.
  `richness_at()` reads the ground the way the shader does, for the probes. Where the life lies
  it grows from `grows_from` to full at `grows_full`, and a field set `masked_only` grows nothing
  without its mask. **It runs in the editor too** (a `@tool`, round the editor's camera, its parts
  internal children never saved), so painted grass shows while it is painted: `refresh()` lays
  it again over a map just painted. **A field grows only in the regions it is given** (`regions`,
  a range of the ground map's alpha, eased over 0.12) and under `grows_most`. Two stand in the
  overworld: `GrassField`, the Tower's blue grass (`masked_only`), the only grass the desert has;
  and **`Meadow`**, one green field over the mountains and the forest (`woods_grass.tres`,
  `regions` −1 to 0.8), from 0.6 of the life to full at 0.7, none above 0.88, so it covers every
  valley, basin and forest floor, leaves the mountains' scrub to the maquis, and never a path, and never the desert, painted or not. One
  field rather than a forest's and a mountains' means no seam where the two regions meet. **It is
  blended** (`blend` 0.85), the Breath of the Wild look Roberto asked for: every blade lit as the
  ground under it (its facing turned up toward the sky's), nothing darkening it toward its root,
  its tint drifting broadly and never with its height, and only below its tip, so **every tip,
  short or tall, ends the same light green** over ground painted the colour of its root, and the
  blades melt into one mass that parts only where the wind bows it or something walking through
  lays it over, both of which brighten it (`wind_sheen`). Blades within `EYE_CLEAR` (0.75 m) of the
  eye are dithered away, fading in over `EYE_FADE`, so the camera lowered to the leader's feet
  never looks through a wall of blades. A green
  meadow over the desert river's banks was built and taken off at his word. **On a continent
  the tiles are looked up by block round the eye** (`_select()` walks only the 16 m blocks within
  the far reach, `_select_block()` writes one), where it used to walk every block of the map.
- **A blade** (`assets/shaders/blade.gdshaderinc`, shared by the field and by `grass.gdshader`) is a
  strip bent along a quadratic Bézier from its root, through a middle point, to its tip, rounded
  across near its root and turning to face the sky toward its tip, so a meadow is lit as the
  ground is and its tips catch the light; its root sits in its own shade (ambient occlusion that
  dims the moonlight too, `root_shade`, after hexaquo's Godot grass series), and it lets a little
  light through from behind. The wind pushes the tips downwind in gusts that roll across the
  meadow as waves and **brightens the blades it bows** (`wind_sheen`), so the waves show as a sheen
  running over the grass. Grass casts no shadow: at this distance it costs far more than it shows.
- **Weed and seagrass are scattered once** (`Vegetation`, `world/terrain/vegetation.gd`): each
  kind is a `Flora` (`world/terrain/flora.gd`, `world/terrain/flora/`) saying which ground it
  wants (the `RIVERBED`, the `SEABED` between two depths), how it moves (the river's `CURRENT`,
  the sea's `SWELL`) and how its blades look. It is grown once at load (deferred until every water
  has joined its group) and seeded, in patches of a handful of blades a `MultiMesh` a 32 m chunk,
  near and far, since only the water knows where they may stand. At a continent's size that cost
  4 s at load; it is 0.9 s now, from reading the map's bytes rather than its pixels, skipping
  ground too high for any water from the heights, asking only the sea about seagrass, and working
  a patch's clump out from two noises rather than a Voronoi of 36 hashes. A weed is laid
  downstream and wavers; seagrass sways back and forth with every wave (`tide_clock`). `roots` keeps every
  patch's place a kind on the CPU, since a headless run keeps no MultiMesh data for a probe to
  read.
- **Blue grass spreads out from the Tower over the sand** (`BranchingGrowth`,
  `world/terrain/branching_growth.gd`): the fiction's Good, brought into the land by the Tower,
  the only grass on this island and a blue no other grass shares. At load it grows nine channels
  out from the Tower's foot, 35 to 70 m long, each wandering, forking and forking again as
  lightning does on the sea, and all curling the same way round the Tower as they go (`curl`,
  radians a metre), so the figure half encircles it. It paints them into **a mask of its own**
  over the window they cover, on the ground map's grid, never over rock, and the sand has drifted
  over them: a slow noise breaks the mask into lengths with bare sand between (`DRIFT_COVER`) and
  a finer one thins it, so the grass reads as streaks half buried rather than continuous veins.
  It hands the mask to the `GrassField`, which grows only there, on top of the sand; the ground
  map is never touched, so no soil shows under it. It is seeded. **`BranchPattern`**
  (`world/terrain/branch_pattern.gd`) is the shape itself, a Lichtenberg figure laid out as
  straight pieces (curling by `curl`) and painted into a field of the map as life, full down each
  channel's middle, fading toward its tips, with a thin halo.
- **The grass feels whoever walks through it** (`GrassBend`, `world/terrain/grass_bend.gd`,
  `assets/shaders/grass_bend.glsl`): a `ScrollingField` 32 m across following the leader (or a
  fight's middle), where every body's feet, knees and hips push the grass round them straight
  away and it springs back over about a second (`SPRING`). The grass reads it through the
  `bend_map` and `bend_area` globals and bows over and down as it is pushed.
- **Rock meshes stand on the ground** (`Outcrops`, `world/terrain/outcrops.gd`, laid out by an
  `OutcropLayout`, `world/terrain/outcrops.tres`: a spot, a turn and a kind each, and a radius, a
  height, whether it is pale and how far it sinks). The generator lays about 140 of them: the
  desert's formations, each on a low mound of fallen rock the heightmap keeps (the heightmap's own
  formations are gone), the mountains' crags on their steep faces (every `CRAG_STEP` 18 m where
  the slope passes `CRAG_STEEP`, kept `CRAG_CLEAR` off the trails), limestone faces along the
  rocky sides of the coast (every `SEA_CLIFF_STEP` 16 m, as tall as the drop), and rocks at their
  feet. Each is one of seven CC0 rock scans (`assets/models/nature/scans/`), sized
  to what is asked (stretched at most `STRETCH_MOST`, 2 ×) and sunk to the lowest ground under its
  foot (`FOOT_SAMPLES` round its rim) so no edge floats. It stands as a `StaticBody3D` with a
  collision of the closed convex hull of its mesh on the World layer, in the group `stone` (a
  scan is an open shell, and its own surface as collision let walkers in through the open side;
  the probe checks every rock is solid inside), so walkers go round it, the
  camera's arm comes in front of it rather than look through it, and a fight staged over one hides it like any prop; it is drawn
  however far, so the land's silhouettes read to the horizon, the scan's own LODs (four to eight
  levels each, from the import) thinning it with distance. **It is sealed**: a scan is one face of a rock
  with no back or bottom, which showed as a half-drawn sheet a walker could seem to step into, so
  every hole in it (every loop of edges only one triangle uses) is closed by a cap
  (`PropMesh.caps_of()`, worked out once a mesh, drawn in the kind's stone without the scan's
  normal map): a smooth-shaded dome rising `CAP_DOME` of the hole's breadth away from the mesh's
  middle, in rings that follow the rim smoothed (by length along it) the more the nearer the peak,
  untwisting a rim bent out of its plane and swelling in a few slow lumps that settle toward the
  peak, so a rock's back reads as a weathered hump rather than a sheet, a fan of facets or a
  pinched star. It is drawn from both sides, its back faces lit as fronts. **It wears the project's stone**: `Outcrops.stone_paint()`
  is `assets/shaders/rock.gdshader` over the same `rock.gdshaderinc` the ground's rock uses, laid
  in the world, with every `rock_` value the ground's material carries copied over, so a crag
  matches the cliff round it; the scan brings only its normal map, and a mesh without tangents
  keeps its own normals (a missing tangent turned a boulder black). `pale` lays the Amalfi
  limestone instead of the violet: a photograph (`assets/textures/limestone/`, Poly Haven's
  *Marble Cliff 04*, CC0) laid triplanar, desaturated and tinted a warm grey, streaked grey with
  weathering and greened on its ledges (`rock.gdshaderinc`'s `limestone` group), handed to every
  stone material by `Outcrops.lay_limestone()`, the ground's too. **It merges into the land**: the rock is lifted (`mesh_lift`)
  and lit with a softer wrap than the ground, and toward its foot (within `foot_reach`, 1.4 m, of
  the ground under it) it takes on the ground's own colour — sand, earth or the forest's green by
  the region — while its sky-facing faces carry a little of it as dust (`dust_share`). A mesh
  knows the ground under it from global uniforms the terrain publishes (`land_heights`,
  `land_map`, `land_area`; `dressing.gdshaderinc`'s `land_height()` and `land_laid()`). **A body is placed before it enters the tree**: Jolt keeps one
  moved after entering at the origin until the next physics step, and on the first frame the
  followers mustering on the leader found every rock piled under the tower.
- **Everything else strewn over the land is one system** (`Scatter`, `world/terrain/scatter.gd`),
  after Horizon Zero Dawn's GPU procedural placement (Guerrilla, GDC 2017): the classical
  Mediterranean wood of the Amalfi hills — holm oaks, umbrella-crowned stone pines, cypresses and
  olives over maquis and rosemary, tufts, flowers, mushrooms, roots, fallen wood — and boulders.
  Each
  kind is a `ScatterKind` (`world/terrain/scatter_kind.gd`, one file each in
  `world/terrain/scatter/`, 16 of them; the ferns, the broad-leaved weeds and the dead trees were
  dropped as not Mediterranean): its models, the regions it grows in, the life, rock and
  damp it wants, how steep it tolerates, how far apart (`spacing`), in groves or not, beside
  another kind (roots at a pine's foot, mushrooms under the holm oaks), its size, tint and sway,
  and its `reach` and `cell`. **Placement is a rule, not a list**: the land is cut into square
  cells (64 m for trees, 32 m for the rest), and a cell's instances of a kind are worked out from a
  seed of the cell and the kind, so the same tree always stands in the same place and nothing of it
  is saved. Candidates lie on a grid `spacing` apart, each jittered, kept as often as the ground
  suits the kind (`ScatterPlacer.suits()`), then tilted, sized and sunk. **A cell's instances of
  one model are one `MultiMesh`**, so what lies out of view is culled whole (128 m cells were
  tried and culled worse).
  **It streams like Minecraft's chunks, and nothing is seen appearing.** The rules are a
  `ScatterPlacer`'s (`world/terrain/scatter_placer.gd`), which reads only what it was handed —
  the kinds, the rock round every spot, the groves' noise and a `TerrainSnapshot`
  (`world/terrain/terrain_snapshot.gd`, `Terrain.snapshot()`: the heights, the ground map and the
  terrain's place, replaced and never changed when any of them changes, since a worker thread may
  not read a node's position) — so a cell (`ScatterCell`) is worked out on the `WorkerThreadPool`,
  at most `WORKERS_MOST` (4) at once, once the leader comes within the kind's reach and `LEAD`
  (16 m) more; the main thread only hands finished rows to the MultiMeshes, nearest first within
  `BUDGET_MSEC` (2 ms) a frame. A cell is drawn only once it comes within the kind's reach and a
  planning step (`RESELECT`, 4 m) of the leader (`_update_visibility()`), so the cells laid ahead
  lie hidden and cost nothing to draw, and every kind dithers away over the last fifth of its
  reach round the leader (`FADE_SHARE`; `shown_reach` about the `shown_centre` global,
  dressing.gdshaderinc), so its instances fade in as the party nears them instead of a whole cell
  appearing at once. A cell laid late, running or sliding, fades in over `APPEAR_SECONDS` (0.5 s,
  the per-instance `shown_share`). A cell `LINGER` (32 m) past where it is laid is let go. When
  the world loads, or a probe asks (`follow()`), everything waiting is laid at once, as one group
  task over every thread. Walking the forest at a run costs the same frame time as before (28.5
  ms median at High, 1600 × 900, on the M4, against 28.0 and 29.0).
  **Solids**: a trunk or a boulder stands as a `CylinderShape3D` (a boulder on the World layer, a
  trunk on Barriers, which the camera's arm passes) only within
  `SOLID_REACH` (36 m) of the leader, from a pool of at most `SOLIDS_MOST`, chosen again once the
  leader has walked `SOLID_STEP` (2 m), so walkers bump into trees without a forest of bodies.
  **Shadows**: every caster is drawn again into each of the moon's cascades, and the trees' cut-out
  leaves drawn there cost more than all the rest of the forest (15 ms), so a tree casts with a
  stand-in — a blob of its crown (`CROWN_SHARE`) on a post of its trunk, cut into dapples by a
  noise laid in the world (`assets/shaders/shadow_proxy.gdshader`) — and a lesser kind casts only
  near the leader (`shadow_reach`). Trees draw at `TREE_DETAIL` (0.45) of the usual mesh detail,
  their kit LODs doing the rest. Headless runs keep no MultiMesh data, so every cell keeps its own
  record for the probes (`spots_of()`, `placed()`).
  **Every tree of the map is seen from afar** (`DistantTrees`, `world/terrain/distant_trees.gd`,
  the Scatter's `distant`), the way Elden Ring keeps its far forests: the kinds that are trees
  (`_is_tree()`: crowned and casting with a stand-in — pine, cypress, holm oak, olive, 6,177 trees
  today) are laid over the whole map by the same placer and seeds, so each stands just where its
  near self does, on the worker threads once the Scatter is ready (one group task, never holding
  the frame; `finish()` for a probe), and drawn as a plain stand-in (`_distant_of()`: an
  ellipsoid of `DISTANT_CROWN_SHARE` of its crown's box on a post, 72 triangles, crown and post told
  apart by the vertex colour, `assets/shaders/distant_tree.gdshader`) in one MultiMesh a 256 m
  chunk and a model, about 140 draws for the map. Each dithers in over the band its near self
  dithers out over round the leader, on the other half of the same pattern, and folds to nothing
  inside it; it casts no shadow and stays out of the bounced light.
- **Foliage and dressing shaders.** Everything the Scatter strews that grows is drawn by
  `assets/shaders/foliage.gdshader` — a leaf cut out and tinted with its kind's colour (the kit's
  autumn texture colours are ignored), bark half washed out, petals as they are, the whole plant
  bent by the one wind by how high each vertex stands and its leaves fluttering on top — and every
  rock mesh by `rock.gdshader`. Both include `assets/shaders/dressing.gdshaderinc`, which reads
  global uniforms the world sets every frame (`Overworld._open_sight()`, `_mark_stage()`): **the
  circle round the party** (sight.gdshaderinc), for the trees alone (above); and **the stage**, where whatever stands on a fight's stage folds to its origin
  for as long as the fight lasts, so no tree grows through a lineup and nothing is hidden or freed.
- **No blown sand.** The plumes off the crests, the veils over the flat, the dust devils
  (the sand wind), the streamers and hopping grains the sand shader drew in the gusts, and the dust
  motes round the party were all built and then taken out at Roberto's word ("super weird"); the
  sand shows the wind only in its creeping ripples. **The sand gives way on a slip face**
  (`SandMarks._slide()`): a foot
  coming down on the desert's sand steeper than `SLIDE_FROM` (0.4) leaves a streak running
  downhill from its print and a trickle of grains, after Uncharted 3's sand; `slides` counts them
  for the probes.
- **Waves crash on whoever stands in them** (`Surf`, `world/terrain/surf.gd`). The sea runs its
  own clock (`WaterBody.tide`, handed to every shader as the `tide_clock` global) and the water
  and the sand draw their waves by it, so a script can know exactly when a crest reaches a spot:
  `WaterBody.wave_at()` works out the same wave the shader draws, from the same shore field and
  the same noise (`ShaderNoise`, `world/terrain/shader_noise.gd`, the shaders' sine-free hash
  ported to GDScript). When a crest reaches a body standing 5 cm to 1.6 m deep, spray is thrown
  up round it (`Spray`), a ring and its foam are pushed out, and a splash is heard, as hard as the
  wave has broken there (`crashed` says so, for the probes). **And on rock**: the sea finds every
  spot where the ground rises out of it steeper than 0.6 (`WaterBody.steep_waterline()`, off the
  shore field), and the waves crash there too, higher, within 60 m of the camera: along the
  rocky coast, and at a cliff the terrain probe cuts into a beach to check it. **And along the
  shore**: a spot every `SHORE_STEP` (8 m) of the whole waterline, bucketed by 32 m, and each wave
  is heard where it breaks as it reaches the beach nearest the camera within `SHORE_HEARD` (36 m),
  from three voices of the shore's own playing one of four recordings of a wave breaking — so the
  sea is heard from the breakers the eye sees rather than from rock somewhere off along the coast.
- **The wind** is three global shader uniforms (`wind_heading`, `wind_speed`, `wind_gusts`, in
  `project.godot`'s shader globals, read through `assets/shaders/wind.gdshaderinc`), so the water
  and the sand turn together. It blows in gusts: patches tens of metres long carried downwind at its
  speed, with lulls between them. It shows only in what it moves. On the water, gusts raise a short,
  uneven chop (three sizes of simplex noise stretched across the wind, `wind_slope()` — value noise
  shows its square cells and a few summed sine trains weave into a lattice), and the lulls lie
  like mirrors; the sea adds a long-crested swell. On the sand, the ripples creep slowly downwind.
- **Bodies leave rings and foam** (`WaterRipples`, `world/terrain/water_ripples.gd`): the wave
  equation on a 512² grid covering 32 m round the leader (`assets/shaders/ripples.glsl`), rings
  running at 2 m/s, with a third channel of foam that every press raises, spreads a little and
  bursts away, and that rings raise too where they crowd so steeply they would break, as two meet. **The water answers the model, not the body's middle**: every `Avatar` in the water
  presses it with its limbs (`Avatar.limbs()`: the feet, knees, hips and hands on the humanoid
  skeleton), each as hard as it moves through the water near the surface, a limb coming down into
  it plunging a ring out, and the hips stirring a low wake once the water is up to them. So a
  wader's steps and a swimmer's strokes each leave their own rings; the V a pressed point dragged
  through water leaves is gone. A body with no skeleton (a capsule) presses where its hips would
  be; a limb that jumped a metre in a frame was set down, not moved, and presses nothing.
  Anything else can `press()` it — the deep sea's shape stirs it as it circles, a crashing wave
  pushes a ring out.
- **Scrolling fields.** The rings, the sand's prints and the grass's bend are each a `ScrollingField`
  (`world/terrain/scrolling_field.gd`): a picture on the rendering device that follows a node a
  whole cell at a time, stepped sixty times a second by a compute shader on the render thread from
  the stamps gathered that step, and handed to the materials through a pair of global shader
  uniforms (a `Texture2DRD` and the square's place on the map). A headless run has no rendering
  device, so the fields never change and their area stays empty; the stamps are still gathered,
  which is what the probes check.
- **Nothing is walled; the water is waded and swum** (`Walker.move()`). The deeper the water over
  its feet, the slower a walker wades; past chest deep (`SWIM_FROM`, 1.45 m) it swims, floating
  `FLOAT_DEPTH` under the surface at a swimmer's pace (`Avatar.set_swimming()`: a front crawl
  under way, the body sunk `STROKE_SINK` to lie along the surface, treading water at rest, sunk
  `TREAD_SINK` to the shoulders; a model without the clips is laid along the water and kicks with
  the walk), and stands again where the bottom rises. The river is deepest in its middle, head
  and shoulders deep, and can be waded across anywhere; the oasis's middle is swum. No pack stands
  in water, so the only fight at sea is the deep sea's own.
- **Water leaves its bodies wet** (`Walker._soak()`, `Avatar.set_wet()`). Wading wets a body up
  to `WET_SPLASH` (0.2 m) over the waterline, swimming wets all of it (`WET_WHOLE`), and back on
  land it dries over `DRY_TIME` (45 s). A wet body is darker and glossier below that line: every
  body's own copy of the rim material carries a wet pass (`characters/wet.tres`,
  `assets/shaders/wet.gdshader`) with the line and how wet it still is, drawing nothing when dry.
  (A first try with per-instance uniforms on that second pass drew nothing at all.) **It carries
  the wet onto the sand**: `SandMarks` presses each print as wet as the foot is and drops small wet
  spots round a wet body as it goes (`_drip()`, `DRIPS_A_SECOND` at full wet); the marks field
  holds a second channel for it (R32G32), drying over `DRY_FADE` (25 s) where a dent fills over 12,
  and the sand reads it (`marks_wet()`) as damp, darker and glossier. A fight's units are fresh
  bodies and start dry.
- **What stops a swimmer is shown, not a wall** (`DeepSeaGuard`, `world/deep_sea_guard.gd`, the
  fiction's Leviathan). While the leader swims over sea deeper than 17 m — well out past the
  drop-off, most of the way down the deep slope — a vast shadow circles
  them, nearer and plainer to see, stirring the water; turning back lets it sink away, twice as
  fast as it came. After four seconds out there it strikes: the fight is staged where they are, on
  the water itself, which a floor on the Ground layer holds up for as long as it lasts, against a
  placeholder Nightmare built to be all but unbeatable (`world/library/leviathan.tres`). A loss
  sends the party home as any loss does; winning brings them round in the shallows
  toward the middle of the land, and it comes again whenever they swim back out.
- **What it costs**, measured at 1080p with vsync off: the clear, reflecting water about 1.4 ms a
  frame wherever a large pool fills the view (a fixed cost of the transparent pass and its screen
  read, measured part by part: the reflection trace, the caustics and the blur each cost nothing
  that shows), the sand's prints and ripple creep under a millisecond everywhere. Long frames of
  25–40 ms appear with vsync off, but the previous commit shows the same on this machine: they are
  its frame pacing, not the water.
- **What each region costs**, with the low, turnable camera (a 1600 × 900 window, the 3D at
  1080 lines, vsync off and ambient occlusion off, its new default; measured on a windowed run,
  standing): the desert 12.2–12.7 ms a frame, the mountain trails 13.1, the coast 13.8, a grassy
  basin 15.0, the mountains' meadows toward the forest 18.8, and **the forest 23.7–24.7 ms**, the
  open problem (it was 26–29 before the blown sand, the motes and a second grass field went). The same measure gave the last commit (the high camera, occlusion on) 17.5 ms in the
  desert and 30.6 in the forest. In the forest the grass costs about 6 ms, the holm oaks 3, the
  olives 2, the maquis 1.3 and the roots 1.6; everything else under half a millisecond.
  **Ambient occlusion alone cost about 6 ms everywhere**, which is why it is off by default.
  **The ground's detail is cut where a pixel cannot show it** (`sand.gdshader`): the ripples, the
  grain, the specks, the blown sand, the glints and the rock's triplanar detail are each worked
  out only where the pixel's footprint is fine enough for them (`rock_far_from`), since the low
  camera fills the top of the screen with far ground. The next steps for the forest, in order of
  what they would give: impostors (a tree past 40 m drawn as a card baked from its model), and
  Roberto's own trees, built to a vertex budget (ROADMAP).

**Physics runs on Jolt** (`physics/3d/physics_engine`), switched from Godot's own engine when the
world grew: 40% less physics time a tick, measured, with the heightfield and the shore walls, and
the whole suite passing unchanged.

**The Ground layer.** The terrain is kept off the World layer on purpose: the arena's blocker
query would find the dunes themselves. Walkers mask World, Ground and Barriers; the camera's arm
World and Ground; the stage search World, Barriers and Roamers.

**Props are markers.** The world sets every child of `Actors` — packs (and each of their figures),
relics, the tower,
its gate, the home marker — down on the ground under its authored x and z (`Overworld._stand()`),
and a saved `world_position` comes back on whatever stands there — the Tower's steps, base or
floor, or else the ground (`Overworld._standing_at()`, moved out of the Tower's wall or columns by
`Tower.clear_of_stone()` should an old save lie in them) — so the save format did not change.
Nothing in `overworld.tscn` has to know a height.

**It runs in the editor.** `Terrain` and `WaterBody` are `@tool`s, so the relief and the water show under
the props while they are placed, the patches following the editor's own camera. Their pieces are
internal children, never saved into the scene, and the terrain rebuilds when the heightmap is
reimported.

**Battlefields follow the ground.** Nothing is levelled for a fight, and nothing about the world
changes while one stands. The world stands the stage at the mean height of the ground under its
footprint, where the pack was touched and at a bearing it chose to be dry and gentle (§15), and
then everything on the stage finds the ground under itself through `GroundRay`: a unit walking to
its seat keeps its feet on the ground under its path (`EntityView.stand_at()` steps along it every
frame, so the walk-on crosses a dune rather than cutting through it), its ring tilts to lie on the
slope, and the battle camera never sits less than a metre over the ground or over any water under
it (a shoulder shot on a dune can put its seat inside the rise behind, or out over a pool). The ground means nothing to the rules.

**The ground is never seen through.** A dune or a mesa that would hide the party brings the
camera's arm in front of it (§15); the sand shader cuts nothing round them.

**Flat, for a battle alone.** With no heightmap the terrain is one sheet of the same sand to the
horizon (`FLAT_REACH`, 40 km across, past what the camera draws) over a `WorldBoundaryShape3D`; that is what `battle.tscn` stands on when it runs alone.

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
column, everything drawn hanging under it so a fight staged over it hides the whole building
(`BattleSite.blockers()`). None of it is saved into the scene. Its static numbers are the plan the
rest asks: `floor_height()`, `floor_at()`, `holds()` (inside the walls), `walkable()` (solid floor:
off the shaft, the flights and the holes over them, clear of Floor 1's partitions),
`room_spans()` and `room_of()`.

**The lift** (`TowerLift`, `world/tower/tower_lift.gd`) is an `AnimatableBody3D` riding the shaft,
as Elden Ring's lifts do: a round deck of the building's paving with a ring of light round it,
brightening while it moves, riding at `SPEED` (6 m/s, slow enough to talk on the way) and easing
over its last 3 m; **wide enough for the whole party** (`SHAFT_RADIUS` 5 m, the deck 4.7 m round;
Roberto, October 2026: the party rides with the leader rather than being stood round them after),
the tower grown to keep the floors' room. It stands at a floor (`stop`) until sent (`send()`), eases in and out of every ride, and
says when it has `arrived`. It moves on the physics step (`sync_to_physics`), so whoever stands
on it rides it, and it counts its own height, since such a body reads back its old position until
the step has moved it. **From its deck** interact opens the `LiftPanel`
(`interface/panels/lift.tscn`), one button a floor from the roof down, the one it stands at barred;
on another floor, **the lever beside the shaft's doorway** calls it there (`Tower.send_lift()`).
`TowerShaft` (`world/tower/tower_shaft.gd`, the Tower's `%Shaft`) hangs **a gate** in every
doorway, a bronze slab that slides up into the lintel: every gate shuts as the lift sets off and
the one where it stops opens, so a ride is walled in all the way and the camera's arm, held by the
shaft's wall, keeps still; and it stands the levers (placeholders, as the gates are).
**The party rides with the leader.** A floor picked from the deck holds the leader (`Hold.LIFT`)
while the party boards (`Overworld._on_floor_chosen()`): every follower on foot and every
summoned creature takes a seat on the deck (`TowerLift.seats()`, `SEAT_REACH` 2.6 m out, 2.4 m in
from the wall, spread over all of it but the side its doorway opens on; `FollowerGroup.board()`,
`Follower.take_seat()`) and walks there **in through the doorway**, leg by leg of the way the lift
gives it (`TowerLift.way_aboard()`: round the outside of the shaft in 50° steps, out in front of
the doorway, through it, to the seat; Roberto, October 2026: they walked into the shaft's wall
and were set aboard), and once all stand at their seats, or `BOARD_WAIT` (6 s) has passed and the
rest are set there, the lift sets off and the leader may walk its deck (`_board()`). A seated
follower lingers at its seat facing the middle, riding along; a beast keeps beside its
keeper on the ground under it, so it rides too. Where the lift stops, everyone it carried lets go and follows
again (`FollowerGroup.alight()`), and anyone left on another floor is stood with the leader.
**Elevator talk** (Roberto, October 2026, "just a funny concept"): riding, a member walked up to
offers small talk ("Make small talk with …") rather than a talk, and it opens the next of the
placeholder lift talks (`Overworld.LIFT_TALKS`, `dialogue/library/lift_*.tres`) with the floor
the lift passes and which way it rides shown over it (`Conversation.open()`'s `where`, the
`%Ride` caption), the lift riding on through it.

**Who stands where.** The ground floor holds the three stations (below). **Floor 1 is the
keepers' and nobody else's** (Roberto, October 2026): the arc of it the stairs leave free is
parted into three rooms (`room_spans()`, walls out to the tower's wall and a front with a
doorway), one each for **the Smith**, **the Merchant** and **the Healer** — placeholder `Npc`s
(their sheets in `characters/npcs/`) under `%Keepers`, adopted by the world's `NpcHost` (§15) —
the Healer's with **a mirror** in it, a placeholder for changing how the Dreamer looks: a
`TowerStation` of kind `MIRROR` that only says "Nothing happens." The Healer takes scars away,
the Smith raises a ring's tier, the Merchant sells potions, a grenade and the Tonic of Rebirth. They were to join
through quests (roadmap §2); until quests exist they simply stand there. **Every floor is open in
this phase**: raising the tower (`TowerPanel`) still counts its level and lists the floors it
opens (`TowerFloor`, `world/tower/library/`), but no floor is barred by it yet.

**Residents.** Everyone on the roster who is not marching stands about the tower as a `Resident`
(`settle_folk()`, again whenever the party changes or after a rest), **in circles on different
floors** (Roberto, October 2026, twins together; the twins went with the roster of twenty, and the
circles are placeholders, two of a race together and the rest in small companies). A
circle is a `TowerGathering` (`world/tower/tower_gathering.gd`), a marker under the Tower's
`%Gatherings` naming its members by id; its floor is read off its height, so moving a circle is
dragging its marker in the editor. Each member stands on the free post nearest it — a 2 m grid of
solid floor clear of that floor's stations and keepers (`_posts()`) — turned toward it, seeded
from the roster's size so the tower stands the same way on a reload; anyone in no circle waits on
the ground floor. Today: the Humans (Floor 2), the twins at a window and the other Faeries across
the hall (Floor 3), a council of the first of each race (Floor 4), three circles higher up (Floors
5, 6 and 8), and Lunarica alone on the roof; no circle stands on Floor 1. A seed
decides whether each **stays** or **walks about** near its post (`ROAM_ODDS` 0.4), never off solid
floor of its own storey (the `fits` callable it is handed). Residents are `Avatar`s tinted by the attribute their Identity leads with (`Character.tint()`). Each has a 2 m `Near`
sphere; walking into it offers "Talk to *name*". Interact freezes the PlayerBody, holds the
resident facing them, and opens the `Conversation` with the leader and that Character's `talk()`
(§17a); closing it lets both go.

**Indoors.** The world knows the party is inside while the leader stands within the walls
(`Tower.holds()`), checked every physics step. Crossing the threshold either way
(`Overworld._cross_threshold()`) re-forms the party in place — **nobody riding indoors**, the
mounts left outside, and everything else the party's Traits bring (shapes, beasts, creatures)
with them in and out alike — plays the Tower's music and bed indoors
and the region's outside, names the place "The Tower" in a save (`place()`) and **autosaves**, as
crossing into another area does. The party rides the lift with the leader (above).

**The mounts wait at the door** (`MountStable`, `world/tower/mount_stable.gd`, the Tower's
`%Stable`; Roberto, October 2026). A rider coming up to the Tower **climbs down at the foot of
its stepped base** (within `ALIGHT_REACH`, 30.5 m of its middle, wherever they reach it; at first it
was the doorway, which he found too close), or found riding on it or inside (`Walker.alight()`,
`Avatar.alight()`: over `ALIGHT_TIME`, the body lowered from the saddle as the mount steps out
from under it to its side, the rider held still meanwhile), and the mount walks off to **a
hitching spot** of its own on a ring `HITCH_REACH` (33.5 m) out on the sand, to either side of
the nearest door by turns, 12° off it and 6° apart, so the way in stays clear. A rider who comes
out again, once clear of the base (`CLEAR_OF_BASE`), has **their mount brought**: it trots round the outside of the tower along that
ring (never through the building) and up beside them, and they **climb on** (`Walker.board()`,
`Avatar.board()`: the mount comes in under them as they rise into the saddle). A rider the stable
holds no mount for — the party starting inside, or a journey loaded there — has it come from a
hitching spot by the door they come out of. Only those who left a mount at the Tower or never had
it out are brought one: whoever got down outside by choice walks on. The probe walks it: out, back in
and out of the east door. The `WorldCamera`'s arm stops at the walls like at any other
stone, so it never looks through them; prints and puffs are never left on built floors
(`SandMarks`, which casts for stone under a foot).

**One writer of the prompt.** The Tower says what interact would do where the leader stands
(`cue()`: a station, "Ride the lift", "Call the lift", or a resident's talk) and does it
(`interact()`), asking the world through signals for whatever needs a panel or a talk
(`station_used`, `lift_wanted`, `talk_asked`, `lift_arrived`). The world shows the one prompt
(`Overworld._show_prompt()`), in the order its interact does things: a relic, the Tower, an NPC
(`NpcHost.cue()`), a companion's banter — so nothing that offers one clears another's.

| Station | Opens | Does |
| --- | --- | --- |
| **Muster** | `PartyPanel` panel | Choose who marches: leader + 3, the leader locked in |
| **Forge** | `TowerPanel` panel | Spend Sora to raise the tower; lists the floors it has opened |
| **Berth** | `RestPanel` panel | Rest and mend — everyone's pools refilled and wounds mended (`GameState.rest()`), and the run saved by itself (there is no Save button here; saving lives on the System page) |
| **Mirror** (Floor 1) | — | Says "Nothing happens.": a placeholder for changing how the Dreamer looks |

**There are no days and no omens** (taken out October 2026): resting only mends
(`SaveData.rest_everyone()`), and a companion joins from the world, after their quest.

---

## 17. Interface — `interface/`

| Piece | Where | Shows |
| --- | --- | --- |
| `BattleHud` | Battle (`interface/battle/hud.gd`) | The turn order and the round across the top (`TurnStrip`), the battle menu on the command screen beside the acting character — its row of pages standing on a hairline whose star rides to the open one (`%TabRule`, laid over the gap that was there so the screen keeps its size and the camera its shot), four cards, the keyword boxes of the card looked at, Empower and Defend — the keys for the aim along the foot while an action is held, the log at the top right, the party's cards along the bottom right. **It takes the menu's keys itself** (`_unhandled_input()`: the four slots, the pages, looking up and down, Empower, Defend) and names each beside what it does in the words of the device last touched (`Settings.prompt_for()`, repainted on `Settings.device_changed`). Nothing it shows while the player chooses covers an enemy or its plate: it tells the camera how much of the screen is in use (`board_used()`, `BattleCamera.make_room()`) and the room shot keeps that clear (the menus probe checks it as the camera really sees it); while an action the player gave plays out, the menu steps aside and comes back on the page it was on (`committed`) |
| `CommandScreen` | Battle (`interface/battle/command_screen.gd`, `%Screen` over the `%Board` SubViewport) | The menu and the keyword boxes are laid out on `Board`, a SubViewport 896 × 820 drawn off screen (rendered at the window's own sharpness through `size_2d_override`), and `Screen` draws it as **a flat panel standing in the scene** where the camera's room shot puts it (`BattleCamera.board_frame()`), turned so its far side runs away (`board_turn` 16°): each frame it is seen through the camera as an 8 × 8 grid of cells (`canvas_item_add_triangle_array`), eased after where it should stand rather than riding the lens, so it holds its place in the world while the camera moves, shakes or pushes in. It is drawn in the interface rather than the 3D pass so its text keeps the full resolution (the 3D is drawn at 0.6 of it on Low) and no fog, tone mapping or bloom touches it; `Blend_premultiplied` draws the transparent board's colours right. **Input**: only the pointer is carried onto the board, through the panel's plane (`to_board()`, `push_input`), and not under the pause menu; keys and buttons never are, since nothing on the board takes the keyboard focus. `to_screen()` says where a board point is seen |
| Turn order | Battle (`TurnStrip`, `interface/battle/turn_strip.gd`) | One framed portrait per unit in turn order with its Life bar under it (no mark for its side: Roberto found the stripes odd, October 2026) and below it, **on two lines no wider than the portrait** (`MarkLine`), a small badge for every element stack (grouped, in the order they burst) and under them one for every Condition (`Badge`); **the acting one first, larger, on the sand and standing between the twin moons** (`TwinMoons`, as a figure stands between the two of the night's chart); **at its head the round, the fight's one large figure under a small word** (`%Number` in `WorldNumeral`, "Round" in `WorldKicker`; it stood under the turn order until October 2026, where two lines of marks pushed it down onto the enemies' intents) |
| The menu | Battle (`BattleHud`, `MenuEntry`) | **Pages of four: Actions, More Actions once a Character has more than four, and Items** (`pages_shown()`, `Entity.GROUPS`), named along the head with the keys that turn them on their pills at either end, the open one underlined; under them **four wide cards**, one an entry (`ActionCard`, `interface/battle/action_card.gd`), the way Expedition 33 lays out its skills and the class cards lay out an ability — down its left a **ledger** on the sky, with the key of its slot on a pill and its price under it (a disc for every Power, a star for every Essence, `Pips`), and beside it its name, whom it is aimed at (`Action.aim_text()`) and **what it does in plain words** read off its data (`Action.summary()`: whole sentences, or the action's own `rules`, which the kits probe checks), every keyword bold behind a dot of its colour; a slot the page does not fill is a quiet empty plate, so the four keys always stand where they do. The Items page lists the bag one article an entry (`MenuEntry.of_item()`) and scrolls past four (`_first`), saying how; it has no Empower. A barred card is dimmed with the reason across its foot ("Not enough Power — 1 of 2"). **The card looked at turns over onto the sand and is explained** in plates beside the page, level with it (`Glossary`, `interface/battle/glossary.gd`): its flavour first (under its name alone), then its **empowered form** and its Essence, then every element and Condition it names, by its own resource's name and blurb, and the fundamentals, attributes and rules (the burst, poise) it leans on — as many as the page's height (or `GLOSSARY_LEAST`) holds, the last (the pools) dropped first, since that room is what the camera keeps clear. Along the foot, **Empower** (`toggle_empower()`), which rewrites every card into its empowered form — its own, or the default one (half again as strong and a stack of an affinity) — "…, empowered", what it does, its Essence in stars — turns over onto the sand while it is on, and takes the action up empowered; and **Defend** (`take_defend()`); both name their key on a pill (`PromptButton`). Between an Action and the follow-up it earned the page comes back with "Follow-Up" across the screen. Nothing on the board takes the keyboard focus (`ActionCard` is `FOCUS_NONE`); the mouse can click a card or either button |
| Plates | Battle (`characters/entity.tscn`) | Over every enemy: its name on a square night plate as wide as its Life bar and flush on it (Roberto, October 2026: square, as the bar is), its red Life bar reading "n / m" and under it **a line of one badge for every element stack**, never grouped (GAME.md), in the order they burst (a disc in the element's colour with its initial until `Element.icon` is drawn, `EntityView.stack_icon()`), **and under that a line of a chip for every Condition** with its level (a dot of its colour and its name); the two lines keep to `EntityView.PLATE_ROOM` about the plate's middle, and the name and the Life bar keep their own width whatever stands under them (`Head`); its intent above, on square plates of its own, a line an action of its next turn ("Bleeding Crunch > Hero  ×2"), red when it means harm. The name's plate is edged in the aim's gold while it can be aimed at and turns over onto the sand under the aim, and a **target mark** (`TargetMark`, `interface/battle/target_mark.gd`) breathes on the chest of whoever the action would land on — red when hostile, blue on a friend, on every unit an action on a whole side reaches. A plate is how the mouse aims at an enemy: hovering aims, clicking commits. The party's plates stay off, and are not even painted (`EntityView.dress()`) |
| `PartyCards` | Battle (`interface/battle/party_cards.gd`) | One portrait card per marcher along the bottom right: **its portrait rising out of the card's top edge on a hard slab of its own** (`Bust`, the drawn layer's figure breaking its plate), its name, and then **its four pools a line each, from the top** (Roberto, October 2026; `PoolLine`): Life as a bar, Guard in shields, Power in discs and Essence in stars (the spent ones hollow; darker on the white card of the ally whose turn it is, `Pips` darkening a tint on a light ground; those the card looked at, or the one held, would spend flashing quickly (`FLASH_PERIOD` 0.75 s) toward a dark red on that white card, toward moonlight on a dark one, `PartyCards.preview_cost()`, `Pips.show_spending()`), **each with what is left of its whole as a figure at its right**. **What the ally carries stands over the card, not in it** (`_shelf()`): a line of its element stacks on the card's top edge beside the portrait and a line of its Conditions over that. **A card never changes size**: what it holds stands in a frame that asks the card for nothing (`Hold`), every line keeps to `LINES_ROOM` and is as high as a shape whatever it holds (below). The watched ally's card leads at the right edge at full size, on the sand; the rest sit smaller and dimmed to its left and slide round when the watch moves (`follow()`). **Beside the name, in the red of an enemy's intent, stand the names of every foe whose declared intent falls on that ally** (`Threat`; "Targeted by Husk, Wraith" is its tooltip), giving way before the name does; the tab that stood on the card's top edge went when the marks took that place. A card is how the mouse aims at an ally: banded faintly in the aim's gold when it can be aimed at, fully under the pointer |
| The aim | Battle (`BattleHud._on_picked`) | Once an action is taken up the command screen steps aside whole: only the aim is left — the lit targets, the mark on the chest of whoever it lands on, and along the foot its keys, each on its pill before what it does (choose the target, confirms, goes back), straight on the world over a hairline as the world's own prompt is (`_name_aim_keys()`; they stood on a slanted dark band until the audit of October 2026). Nothing previews what the action will do. Down brings the page back, as it was |
| Battle log | Battle (`BattleHud.tell`) | The recent things that happened, top right, one row each against the screen's edge, scrollable back through the last sixty with no bar; **standing on the world with no box**, its lines outlined (`WorldNote`) as the world's own words are. The banner keeps the turn and the moments that want to be transient ("Elinor's Turn", "Aeron defies!"): a `Headline`, outlined words over a hairline as wide as they are, standing just under the turn order and clear of the enemies' plates (it stood lower, on a slanted dark band, and covered their intents while it showed) |
| `WorldHud` | World, Tower | **Nothing of it stands in a box** (Roberto, October 2026: the boxes looked out of place beside the drawn pages): its words are outlined (`WorldLine`, `WorldKicker`) and **its lines are white over the dark and black over the light, never grey and with no shadow** (`Hairline.over_world`: the line drawn through `interface/widgets/world_ink.gdshader`, which reads the screen behind it a little blurred and picks the theme's `Hairline.on_dark` or `on_light` there, so a line that crosses from sand to a dark figure turns as it crosses; Roberto, October 2026: first a dark edge round the hairline read as a border, then the grey line on its soft shadow was not wanted either), so both read on the white sand and on the night. It carries only what cannot wait for the pause overlay (the Sora shows there alone; Roberto, October 2026): the prompt (`prompt()`: **the interact key on its pill** beside what it does, the words for the device in hand, over a hairline as wide as they are that draws itself whenever the offer changes, `%CueRule`; the world is its one writer, §16), a news line ("Gwendolyn joins you", a `Headline`: the words over a hairline exactly as wide as they are, which draws itself for every line), and **the notices of what was just taken** at the bottom left (`notice_item()`: the article's picture, or its stand-in, `Widgets.item_picture()`, then its name with how many right after it; one under the other under the small word **Taken** and a rule of its own, `%TakenHead`, the column as wide as its widest notice so the rule runs exactly that far; each fading after `NOTICE_HOLD` 3 s, the word with the last). **No day and no count of what is carried** (Roberto, October 2026). While the pause menu is open the prompt and the news step aside and the notices are put away, what was taken being in the bag the menu opens on (`_on_pause_shown()`) |
| `ResultScreen` | Battle (`interface/screens/result.gd`) | Laid over the closing shot: the verdict (Victory, Defeat or Game Over) large across the top in the `Signature` face, the screen's one large word, written out letter by letter over a hairline as wide as it is (`%Under`, a star at its middle), the rounds, foes down and fallen under that in small capitals; at the foot a `Pane` board **set as figures under small words, as a Character's facts are**: the party's level, its experience between it and the experience the fight added **drawn as a line** (`ProgressLine`, `interface/widgets/progress_line.gd`: a hairline's track with a tick where it ends, the part reached drawn heavier and a four-pointed star where it has got to; the old filled bar looked out of place), drawing itself from what the party held to what the win gave and rolling over every level reached, which it announces, and the Sora; then, under a rule that draws itself, the spoils by name and every scar, loss and what became of the Dreamer — and the key that moves on in a row of its own beneath it all, so nothing can run under it. A press while the bar fills finishes it; the next moves on |
| `PageFrame` | Tower (`interface/panels/page_frame.gd/.tscn`) | **The frame every panel of the Tower stands in, which is a page's** (Roberto, October 2026: whatever was not yet on the interface's page was to be brought onto it; the panels stood as dark boxes in the middle of the screen, each with a bar that said Close): the world dimmed under a `Veil`, the panel's name in `Display` at the top left over a `Hairline` run across the page, what it holds in a column down the middle (`body`), its facts as figures under small words (`set_facts()`, `Widgets.figure_column()`) and its lists under `SectionHead`s, and along the foot the key that leaves it on a `PromptButton` that can be pressed as well. **Back and the pause key both leave it** (`closed`), which nothing but the Close bar did before. It comes in as a page does (`arrive()`). A panel is a scene that inherits `page_frame.tscn`, filling `Body`, and a script that extends `PageFrame` |
| `PartyPanel` / `TowerPanel` / `RestPanel` | Tower | Who marches (how many march and stand on the roster as figures, a row to each with a switch); the Tower's own page (its level, the Sora held and what the next floor costs as figures, its floors, the button that raises it); a night's rest (what there is to mend as figures, the button that sleeps, what came of it). Pages all (`PageFrame`) |
| `LiftPanel` | Tower (`interface/panels/lift.gd`) | The floors the lift can be sent to, from the roof down, the one it stands at barred and named over them (§16). A page (`PageFrame`) |
| `ServicePanel` | World, Tower (`interface/panels/service.gd`) | What an NPC does after the talk: the Healer lists the scarred and heals them, the Smith lists every ring with what raising it costs, the Merchant lists its stock with prices. A page (`PageFrame`) named after the keeper and their trade, the party's Sora as a figure over the rows, each row a name over what is said of it and one button, barred when it cannot be afforded |
| `NewGamePanel` | Title | **A whole page, a few questions on the left and the Dreamer they make on the right** (Roberto, October 2026: the wall of 24 archetypes threatened someone who had just opened the game, and the model was to stand as on the Party page). Left, under small words: a **name** (the authored Dreamer's, "Hero", is suggested and chosen whole, so typing replaces it and the journey could begin at once), a **body** (two portraits; the place a customisation of the Dreamer's look will take, which does not exist yet), **the spread of the Dreamer's attributes** (SOURCE.md, Identity: each at 1, and eight points to put where the player likes; a row each, whose left and right, or the minus and plus beside it, take a point out or put one in while any are left: `raise()`, `spread_left()`) and a **difficulty** of three with what it costs written under it. **A body or a difficulty is chosen only by pressing it** (the accept key, a click; Roberto: hovering changed his choices): the keys and the pointer walk the options freely (`HoverFocus` gives a hovered button the focus), the focus only having the pane describe what it rests on, and **what is chosen is underlined** (`Picked`, `PortraitPicked`: the plate's foot in the ground's ink, kept under the focus plate, as an open tab is underlined), so the chosen and the focused never read as one. **Up and down walk the questions** onto whatever is chosen in the next row (`_wire()`). Right: a `CharacterProfile` (no level, no traits or scars) of the Dreamer the answers make (`made()`), their model in the body chosen, their name as it is typed, set smaller when it is long, their tags, every attribute over its pool as the spread makes them, and **the Dreamer's constellation**, the one sign whatever the name; under the figures the pane writes out what **the row in focus** is about, as a card would (`RulesText`: the Dreamer's Identity — affinities, Passive and four Actions — for the name or a body, what an attribute raises for its row), **with the key that chooses it beside its name while it is not the one chosen** (`told_hint`), at the largest size that ends before the name (`_fit_told()`, `CharacterProfile.aside_room()`). Enter in the name goes to the button that begins, Back (`cancel`) to the title |
| `Conversation` | World, Tower | The Hades-style dialogue (§17a) |
| `WorldMap` | World HUD, Map page (`interface/world/map.gd`) | The aerial sheet with marks and pins |
| `PauseMenu` | Everywhere | The overlay over the running world; three pages docked on its left, two whole pages |
| `SettingsWindow` | Title only | The same settings pages for a game that has not begun, **as a whole page laid out the way System is** (Roberto, October 2026): its name at the top left, its tab row centred between its keys, the pages in the settings' shared column, the focus on the tab as it opens, and Back along the foot on a button the pointer can press (back closes it) |
| `TabStrip` | System, Inventory, the settings window (`interface/pause/tab_strip.gd`) | The strip of pocket buttons over a stack of pages: `gather()` reads the `MenuTab` children of its `pages` node, `turn_to()` / `cycle()` shows one and emits `turned` |

### The interface's look — `interface/skin_maker.gd`, `interface/palette.gd`, `interface/widgets/`

**Sky and sand** (Roberto, October 2026, after his brief on Deadlock's visual authorship and the
class cards in `documents/references/`): every surface is the sky or the sand, as the game's name
draws its own title — a black band over a white one, split at a straight horizon, with the twin
moons in the sky. Containers are the sky (`Palette.SKY`, `NIGHT` for a plate resting on it); **the one thing
in focus turns over onto the sand** (`SAND`, in ink); text is moonlight on the sky and ink on the
sand; and **the frame carries no colour of its own**, so the colours the data authors (the
attributes, the elements, the Conditions, the classes) are the only colour a player reads, shown
as a dot or a badge beside a word rather than in its ink, so they read on either ground. **The
four pools wear the colours of the attributes that feed them** (Roberto, October 2026): Life red
(`LIFE`, every bar in the game, a Nightmare's on a night band), Power blue (`POWER`, its discs),
Essence yellow (`ESSENCE`, its stars) and Guard green (`GUARD`, its shields), in the cards, the
sheet and the glossary alike. **No colour
marks a side.** Red is also harm and danger (`NIGHTMARE`: an intent that
hurts, a reason a card is barred, the names beside a targeted ally's, the aim mark on a foe), gold for the Sora and the aim (`SORA`), and the
Tower's blue (`TOWER`) for the Tower alone. **Surfaces are flat colours** (Roberto, October 2026:
gradients are uglier, and cut corners were weird): **anything holding text or a picture is a
square plate** (cards, the battle's options, plates, rows, portraits, every window and whole
page), since a slant clips it, and **so is every button that does something** (Roberto, October
2026); **what chooses a page is slanted forward** (`SLANT`, `_slanted()`) — the tabs along a page's
head and the choice in focus on the pause overlay — and so are single lines of words: the tags
under a name and the bands words stand on over the world. Pills stay round for keys and prices, discs for counts and the cursor.
Type is three voices (§4, Fonts) on five sizes: 48 for a screen's one word, 32 and 24 for names
and numbers, 20 to read, 16 to label; and a Character's name on their profile in a face of its
own (`Signature`, Uncial Antiqua, a placeholder for Roberto's lettering).

**Every look is made in one place.** `SkinMaker` builds two themes from `Palette` and the fonts:
`skin.tres`, the sky, which is the project's theme (`gui/theme/custom`) and dresses every control,
and `sand.tres`, the same controls on sand. A part of the interface goes over onto the sand by
wearing that theme on its own node (`Widgets.set_sand()`), and everything inside it follows: an
action card looked at, the turn order's actor, the party's lead card, Empower while it is on, a
flip card's back, the roster portrait whose sheet is shown. A screen picks a look by its **type
variation** — `Display`, `Heading`, `Name`, `Strong`, `Numeral`, `Count`, `Figure`, `Tally`,
`Caption`, `Kicker`, `Flavour`, `Detail`, `Note`, `KeyCap`, `TabOn`/`TabOff`, `Threat`, the words over the world, outlined
and with no band (`Banner`, `WorldLine`, `WorldNote`, `WorldNumeral`, `WorldKicker`, `PlateName…`, `Intent…`,
`FloatingText`), the plates (`Plate`, `Frame`, `Bust`, `Ledger`, `Chip`, `PlateAimable`, `PlateAimed`, and none
for `Clear` and `Log`), the buttons (`Card`, `Command`, `Choice`, `ChoiceCentred`,
`PocketOn`/`PocketOff`, `Cell`, `SlotEmpty`/`SlotWorn`, `Warned`, `Listening`, `Bare`) and
`GaugeFoe` — and **never overrides a colour, a font, a size or a style box**; what a script may
still set is what is data (an element's colour on a badge, an attribute's dot on a button) and the
title lettering, which is sized to the window. The maker is run by hand
(`Godot --headless --path . --script res://interface/skin_maker.gd`) after a change to it or to
`Palette`; the coloured pictures it needs (the slider's grabber, the toggles) it writes as SVG
under `interface/marks/` beside the white shapes (the disc, the chevron, the map's marker ring),
and when it draws one anew it saves nothing and asks for an import first (a headless run cannot
save a texture it made itself, and an embedded one errors on load).

**The drawn layer** (the `[Visual]` pass, October 2026: Roberto found sky and sand clean but
"too simple", a design system rather than an authored game, and asked for Deadlock's graphic
confidence, Elden Ring's mythic weight and Clair Obscur's artistry without copying any of them
or covering the interface in ornament). Sky and sand stay underneath, unchanged; over them the
interface now draws, in line and flat tone only, **with the things the world already has: the
twin crescent moons, the horizon, the Tower's axis, the four-pointed star**. Six parts, all
reusable, none of them a picture anyone painted:

- **The night's chart** (`SkyChart`, `interface/widgets/sky_chart.gd`) is what the black is
  drawn on, so a large dark surface is never empty: the twin moons as the sky shows them (the
  same two crescents, lit limbs facing, as `night_sky.gdshader` draws), large enough for a figure
  to stand between; **one plain circle round them**, through all four of their tips, broken at
  its top and at its foot with a small ring standing in each break, where the meridian crosses
  (`BREAK`, `RING_ROUND`; its scale of ticks and its turning went in October 2026, reading as a
  compass's, and the breaks went with them until Roberto asked for those back; a chart
  a page's corner crops, the System page's, draws the circle whole, `breaks` off, since its one
  ring in sight would stand alone at the page's edge); the
  meridian through its middle; and **one constellation, which belongs to whoever the chart is
  shown for** (`show_sign()`): five to eight stars cast from a key (`Character.sign_key()`:
  their `id`, the Dreamer's too whatever the player names them, so **the Dreamer has one
  constellation** and the title, the new-game page and the Party page all show it; Roberto,
  October 2026, after signs cast from the name read as one another flipped),
  the same every time and the same shape on every chart of one size and field, joined star to star by lines that draw themselves in half a second whenever the
  sign changes. **The first star is its bearer's own, in their colour** (`Character.star_tint()`:
  their race's, `Race.tint`, with a quarter of the tint of the attribute their Identity leads
  with, which no rebirth changes; the Dreamer's is white and `shines`, drawn with two hairline rays that open
  out of it as the sign begins to draw). **The Dreamer's sign leads from the left**
  (`Character.sign_leads_left()`, `show_sign()`'s `lead_left`; Roberto, October 2026: on the
  title the right is the moons' side and busy enough, and the Party page shows the same sign): a
  sign asked for so whose first star would stand right of the chart's middle is cast again in
  the mirror of the field and of what covers it and turned back (`_cast()`, `_strung()`), so
  that it is its own mirror image and still no star of it lands behind the figure. **Every
  star stands where it is seen**: inside the circle and clear of its line (`STAR_CLEAR`), apart
  from the others (`STAR_APART`), within the sky the page leaves open (`sign_field`) and out
  from behind what stands in front of the chart (`sign_cover`). On the Party page that is the sky
  over the figure's shoulders, either side of its head, so the sign crowns whoever is shown,
  its one line passing behind the head — the only sky every lingering pose leaves open (a strip
  beside the figure does not hold: the poses reach from 60 to 304 px left of the chart's middle;
  `tests/look.sh menus` with `SHOT_LIST=stars` prints the map of it and counts any star a model
  hides, and both are to be set again from it when the models or their poses change). **A sign
  stands evenly about whoever it crowns**: once cast it is widened (`_balance()`), the stars on
  its short side moving out together until it reaches as far to that side of the chart's middle
  as to the other, or as far as the circle and the field let them; its bearer's star, always at
  one end, stays where it fell unless its own side is the short one. `sign_extent()` is the
  room a sign takes as drawn (its stars at their sizes, the rays of one that shines), for a
  page that sets one by eye. **The constellations are placeholders** (a hash decides them) for
  Roberto to draw. It is one drawing
  for the whole game; a page gives it only where its middle stands and how far its circle runs
  (`orbit_round`; the moons take their size from the circle, `moon_round()`, so the
  constellations, cast in the circle's measure, keep their shapes when the moons' proportions
  change), and where words stand in its middle (the pause overlay's list) shows the circle alone. Its inks
  are the theme's (`SkyChart.line`, `faint`, `star`: moonlight at 16, 6 and 50 per cent), which
  keeps it under what is read.
- **The hairline** (`Hairline`, `interface/widgets/hairline.gd`) is the open frame: a rule with
  marked ends that stands where a box would (a four-pointed star where it sets out, a tick where
  it stops, a ring where something joins it, nothing where it runs off an edge). It draws itself
  from its start (`draw_in()`), and can carry a larger star that rides to wherever the focus is
  (`ride_to()`), which is how a list's cursor travels instead of jumping: the spine beside the
  pause overlay's list and beside the Party roster. **Over the world itself** (`over_world`: the world
  prompt's line, the notices' rule, the news and the fight's banner, the aim's keys, the lift's
  caption) it is white where what lies behind it is dark and black where it is light, never grey
  and with no shadow (`world_ink.gdshader`, the theme's `Hairline.on_dark` and `on_light`). A progress drawn the same way is a `ProgressLine` (its track, the part reached heavier,
  a star where it has got to): the party's experience on a fight's result. **A section's heading is a `SectionHead`**
  (`interface/widgets/section_head.gd`): its name with a hairline running on from it, and room
  of its own round it that the theme sets once for every page (`SectionHead`: 8 px under its
  name and 24 over it, so a section reads as begun and not as one more line of the one before;
  one that opens its column, `SectionHeadFirst`, takes none over it). A scene places one and
  names it (`title`); a page that builds its own asks for `SectionHead.of()`. **A page stands
  on one**: the Party profile's horizon, which the
  Character's name and cognomen rest on, the model stands across and the tags sit under, as the
  title's lettering is split at its set's horizon. **A rule is exactly as wide as what
  stands under it** (Roberto, October 2026): a docked page says how wide its column is
  (`MenuTab.column_wide()`), a whole page's rule runs from margin to margin with the page, and
  the rule over the overlay's party list spans a marcher's block.
- **The slab** (`SkinMaker._slab()`): whatever is turned over as the one thing in focus stands a
  little off its ground on a hard copy of itself, 6 px down and to the right in one flat colour
  (`StyleBoxFlat`'s shadow at size 1, which follows a slant) — every focus plate, the pause
  overlay's choice, and a portrait cell or a list row once it is on the sand. Depth with no
  gradient and no glow. **The model has one too**: a flat copy of its own shape behind it
  (`interface/silhouette.gdshader` over the bust's own picture, `DialogueBust.picture()`).
- **The twin moons as the mark of the one thing chosen** (`interface/marks/moons.svg`, drawn by
  the maker from the sky's own proportions): the cursor inside the pause overlay's choice, where
  a plain disc stood when the sky had one moon; and **either side of whoever acts** at the head
  of a fight's turn order (`TwinMoons`, `interface/widgets/twin_moons.gd`, its ink the theme's
  `TwinMoons.fill`). Every crescent the interface draws is one routine
  (`Widgets.crescent_points()`), the sky shader's: a disc less a smaller one
  (`Widgets.MOON_HOLLOW` of its radius) set `Widgets.MOON_BITE` of a radius away from its twin,
  so the horns reach further round than half the disc, as a C's do (`Widgets.crescent_tip()`
  says where they end, and every measure of a crescent comes from it: the chart's circle, the
  room `TwinMoons` leaves, the cursor's mark). **A moon is its crescent and nothing else**
  (Roberto, October 2026: no dark part of a disc behind it, and thinner than the first ones;
  the moons are the story's Gods, and a crescent with stars between its horns is not a thing
  this world's sky could hold).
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
  Character's level), `Count` (figures at 32) and `Kicker` (the slab in capitals, letterspaced 3,
  in the second ink: the small word that names what stands beside or under it). A Character's
  facts are set as figures rather than a paragraph: **every attribute stands over the pool it
  feeds, the two joined by a stroke of the colour they share**, so the page shows the rule
  (Strength over Life, Dexterity over Guard, Intellect over Power, Psyche over Essence) instead
  of stating it. `SideLabel` (`interface/widgets/side_label.gd`) turns a word on its side for a
  margin: each race's name beside its row of the roster. `FitLine`
  (`interface/widgets/fit_line.gd`) sets a line of words to a width, at whatever size between its
  two makes it so wide: a Character's cognomen right under their name and as wide as it, so the
  two read as one block however many words the cognomen runs to; given the most room instead, as
  large as fits (an item's name on the Inventory's horizon, a journey's Dreamer in the save
  browser), standing on its foot where a line runs under it. **A fact is a figure under a small
  word** (`Widgets.figure_column()`, with a stroke of a colour that means something under the
  figure): the Inventory's tier, count and worth, the Journal's standing, the result screen's
  level, experience and Sora.
- **Motion that draws** (`Widgets.arrive()`, `Hairline.draw_in()`, `SkyChart.show_sign()`): a
  page comes in in the order it is read, its rows fading in 30 ms apart, its lines drawing
  themselves, the horizon last, and **each star of a constellation turning in as its line
  reaches it** (it grows out of its place while it spins down to how it stands, `SPIN` over
  `SPIN_TIME`, fast at first; Roberto, October 2026: a little rotating animation on each star
  before it takes its regular orientation; a first star that came by itself, the title's, is
  not turned in, and `settled()` says when all stand); nothing waits on it (every part takes the keys from the first
  frame) and nothing loops. **Reduce motion**, on the Accessibility page
  (`Settings.reduce_motion`, which sets `Widgets.still`), brings everything in at once; the menus
  probe checks it.

What this pass deliberately left out, each for a stated reason: gradient-filled surfaces and cut
corners (Roberto refused both in-engine on 2 October); corner brackets, tick rulers round
everything and rotated squares (the stock shapes of science-fiction and fantasy interfaces);
gold; glows (Roberto has since asked for two, and those stand: the moons' while the game loads
and the light behind the title's choices); texture laid over surfaces; an invented script (it
would decide something about the world, which is his). The colour rule is unchanged: the frame carries none, and the only colour
this layer adds is a Character's own on the first star of their constellation.

**The shared parts** (`interface/widgets/`): `Pips` counts in shapes, filled and hollow, in the ink
of its ground (Power in discs, Essence in stars, Guard in shields); `PoolLine` is one pool on a
line of its own, a bar or its shapes with what is left of the whole as a figure at its right, as
high as a shape whatever the figure's face asks for; `MarkLine` is one line of what a unit carries; `Badge` is a disc in a colour with a letter, or the thing's own
picture once `Element.icon` or `Condition.icon` is drawn; `PromptButton` draws its key on a pill
before its words. **Every key names itself** (October 2026): a `KeyCap` (`interface/widgets/
key_cap.gd`) is a pill that names what presses an action on the device in hand — one action on a
keyboard, another on a controller, or words for what is no action (the scroll wheel) — and names
it again by itself the moment the other device is picked up, hiding when it has nothing to name;
a `PromptButton` given its action (`name_key()`) does the same. No screen wires itself to
`Settings.device_changed` to rename its keys any more (nine did, and two that did not — the pause
overlay's foot and the Party sheet's hint — kept the old device's keys); only words that change
with the device (the System page's tab hint) and the battle menu, which rebuilds its page, still
listen. The menus probe walks the whole tree after a device change for any key left stale.
`Widgets` holds the helpers every screen uses: `text_in()`, `action_cap()` (a KeyCap),
`key_cap()` (a pill with words a screen sets itself: a battle card's slot), `prompt_row()` (keys
by action and what they do, the pause menu's hints), `keyword_code()` (a keyword as
BBCode: bold behind a dot, used by `Glossary.marked()` and the sheet), `dot_icon()` and
`set_sand()`, `sand_on_focus()` (a button whose words are its children turns over with its
focus). A Button sizes itself by its own text and never asks a script, so `PromptButton` sets its
own `custom_minimum_size` from what it holds.

**What shows a unit keeps its size whatever the unit carries** (Roberto, October 2026: a card,
a plate or a step of the turn order grew with its marks and its pools, and was deformed by them).
Element stacks and Conditions stand on **two lines of their own**, each a `MarkLine`
(`interface/widgets/mark_line.gd`) — under an enemy's Life bar, the stacks first; over an ally's
card, the stacks on its top edge and the Conditions over them, in the room the row keeps over
itself, which ends under the line the command screen keeps to (`RoomShot.FLOOR`; a probe pins
it): a row that never asks for
more width than its `room`, and hides what still does not fit behind a "+N" whose hover lists
it. Whoever fills a line fits its marks to that room first (`EntityView`): **a stack is always
an icon of its own, never grouped** (GAME.md), so a long row of them is drawn smaller
(`STACK_SIDES`, 16 px down to 6, dropping the initial under 12) before any is hidden, which
takes more than twenty-six on one enemy; **Conditions are chips by name while they fit, and
otherwise each in little** (`token()`: a badge of its colour with its initial and its level
beside it). A pool keeps to its room the same way (`Pips.fit_wide`): its shapes are drawn at 12,
then 10, then 8 px, and a pool too long for that becomes one shape and a figure, "9 / 12", with
what the card looked at would spend after it. **On a pool's own line** (`PoolLine`, a party
card's four and a marcher's on the overlay) the figure always stands at the right, so a pool too
long at any size is left to it alone, and the line is 16 px high whatever it holds: the figure
is drawn, not a label, since a label is never lower than its face's line. The menus probe loads
a card, a plate and the turn order with every element at its cap, six Conditions and pools of
twenty and twelve, and checks that none of them changed size.

**The command board keeps one size and fits the room the camera has.** Every action card is the
same size (`ActionCard.HIGH`), plain or empowered, on any page, and sets what it does at the
largest size that fits it (`TEXT_SIZES`, 18 points down), so the menu never grows or shrinks
under the player (Roberto: "the menus should have fixed sizes"), and the camera's shot never
jumps with it. The room shot (§11) keeps the board, the actor and every enemy's plate and intent
apart; past about 600 board pixels no shot fits, which is what sets the card's height and the
enemies' 16-point plates; the menus probe checks the framing.

**The pause menu is Elden Ring's** (Roberto, September 2026; docked pages October 2026). Escape
(Start) opens an **overlay** over the world, **whose air goes on moving** beneath it — the sky,
the water, the wind, everyone's idling — while the party is held still (`PlayerBody.Hold.MENU`,
which also keeps any pack from starting a fight; walking under it was tried and taken out,
October 2026, so W A S D work the menu as everywhere), **every pack and the sea's guard hold
where they stand** (`EnemyGroup.hold()`, `DeepSeaGuard.hold()`, which the overworld calls on
`PauseMenu.shown`; Roberto, October 2026: opening it should feel a pause) and a battle ignores
its keys (`PlayerController.minded()`, the HUD). Both
sides darken in a soft vignette: down the left, the
pages as one large choice each (Party, Inventory, Journal, Map, System, `%Choices`), then **Quit to
Title** and **Quit to Desktop**, each asking first (`ConfirmBox`, `interface/widgets/confirm_box.gd`:
**no box**, the question large in a page's heading face over a hairline as wide as it with a
star at its middle, a line on what it costs, and the yes and the no as this list's choices,
all straight on a veil; the focus on staying, back answering no) and saying how long ago the
journey was last saved; in the middle of the right, under "Party" where a hairline sets out and
the party's level where it ends, every marcher as their card reads in a fight, their name and
their four pools a line each with what is left of the whole (`%Summary`, `PoolLine`: Guard and
Power whole, as every fight finds them), and at its foot the Sora the party carries, **the one
place it is shown outside a shop** (Roberto, October 2026: not over the world any more). **Over the list the journey is named** (`%Journey`,
`_name_journey()`): where the party stands, the Dreamer's name in the face a Character's name
takes (the overlay's one large word), and its level, difficulty and time played; **behind the
list stands the chart's circle** (`%Chart`), and **a star rides the spine beside it to the choice
in focus** (`%Spine`, `_ride_spine()`); the choice itself carries the twin moons. The overlay
arrives choice by choice (`_arrive()`), and a page's name stands on a hairline that draws itself
(`%DockRule`, `%PageRule`), as wide as what stands under it. It moves through layers (`Layer`): the overlay; **a docked
page** — Party, Inventory, Journal (`MenuTab.docked`) — which takes the overlay's left side in
place of the list, under its name (`%DockHeading`), **the world still running**; Party and
Inventory **keep their right panel up all the while** (`MenuTab.keeps_panel`, Roberto, October
2026), showing whatever the left side has in focus, on a pane the world shows through a little
(the `Pane` variation, `PANE_ALPHA` 0.82), so they cover the right side from the start,
the party list stepping aside; **stepping into that panel** (pressing on the
left, or the focus landing in it; `MenuTab.panel_wanted`, through `open_panel()` /
`close_panel()`) alone pauses the game and muffles the music; and **a whole page** — Map, System —
over a shade, paused. Back (`cancel`) steps out one layer at a time (`back()`), Escape closes it all from
anywhere; **the map key** (`map`: M, Share or the touchpad) opens the Map from anywhere and closes
it again; `paging()` says the game is paused under a page or a panel, `docking()` that a docked
page is up. A controller coming loose opens the System page, paused. It refuses to open on the
title or mid-fade. It takes a picture of the world as it opens (`snapshot`, before the menu is
drawn), which a save made from the System page is listed with. **The overlay is the one place pages
are chosen**: a page carries only its name, with no row of pages to turn, so it keeps every key for
itself. **A row of tabs inside a page is a row like any other** (`TabStrip`, the System page and the
settings window), centred on its page between the keys that turn it on their pills (A and D on a
keyboard, L1 and R1 on a controller), as the Inventory's pockets stand between theirs: up from
wherever a page has nothing above inside it (the top of a list, a list
that stops at its first row; `Control.find_valid_focus_neighbor()`) lands on the open tab, left
and right along the row turn the pages as they go, and down goes back into the page
(`TabStrip.steer()`, which the page calls from `_input` before the focus moves); the
shoulder buttons (`focus_left` / `focus_right`, L1 R1) turn it from anywhere, and the page says
which way works on the device in hand (`SystemTab.tab_hint()`). **On a controller the
right stick is a mouse** whenever the pointer is shown (`PadPointer`, under the pause menu): it
moves the pointer, faster the further it is pushed, and pressing it in clicks, marked as an
emulated click so the prompts stay the controller's. **One selection at a time, everywhere**
(`HoverFocus`, `interface/hover_focus.gd`, beside the pointer under the pause menu; Roberto,
October 2026): the pointer coming over a button that takes the focus gives it the focus, and
the focus moving off a button the pointer rests on (by a key or a stick) drops that button's
pointed-at look (`NOTIFICATION_MOUSE_EXIT` sent to it) until the pointer moves again, so the
pointer's highlight and the keys' focus are never on two things; a tab is left to its press.
The System page always opens on its Saves pocket, the focus on the Saves tab itself; down goes
into the list.

| Page | Shows |
| --- | --- |
| **Party** (docked) | **The keys walk the portraits on the left**, the world running on, and the right panel shows all the while the **profile** of whoever's portrait holds the focus, the way Deadlock shows a hero (Roberto's reference, October 2026). **The profile is a widget of its own** (`CharacterProfile`, `interface/widgets/character_profile.gd/.tscn`: `show_character()`), which the new-game page stands its Dreamer in too; a page takes what it needs of it (`standing` for the level, `history` for traits and scars, `aside` and `foot` for lines of its own, `sign_delay` to hold the sky while a name is typed). In it: their own model, large and close, **standing out of the pane's frame** in their lingering pose (`Figure`, a `DialogueBust` that is the profile's own child, not the pane's, anchored to the screen's right side, `distance` 2.7; `Character.linger()`), in front of a flat copy of its own shape (`Silhouette`) and of **the night's chart, between the twin moons, crowned by a constellation of their own** (`%Chart`, `SkyChart.show_sign()` with their `id` and their star's colour; the drawn layer, above); their name in its own face (`Signature`, **every name one size**, 64 points, the longest on the roster, Pandemonica, at two thirds of its room, and smaller only when a typed name will not fit) with **their cognomen right under it, smaller and one size for every cognomen**, at its own width (`%Epithet`, the theme's `Cognomen`, 28 points; Roberto, October 2026: the names were too large, and a cognomen set as wide as its name came out a different size with every name; the line keeps its height for those who have none, so the name never moves), the two **standing on the page's horizon** (`%Horizon`), their race and principium as slanted tags under it, and **the key that opens their deck named at the foot of the panel** (the profile's `foot`, which the page fills); and their base facts as figures (`_write_facts()`): **the level as the page's one large numeral** with a tag for levels waiting to be taken, **each attribute over the pool it feeds, the pool at its whole** (`%Scores`, `_score_column()`; what is left of a pool is the overlay's and the battle's to say), then traits and scars — what they can do is in the deck. **In the margin beside the roster each race's name stands turned beside its row** (`SideLabel`), along a spine whose star rides to the row of whoever is shown (`_lay_margin()`, `_ride_spine()`). **Pressing a portrait, or the card key** (`feature`: F, Square), steps into the panel, pausing the game, the profile and its model stepping away for the page's own pane (`%Panel`, the same pane in the same place): it turns to their **deck** — **every Passive, Action and Trait written out** under its heading (`_build_abilities()`, as a card writes it), then the cards, then their story, outfit and rings, and level-up — which then takes the keys (`open_panel()` → `look_into_sheet()`, `FOCUS_NONE` otherwise, `_reach_sheet()`); back, or the card key again, steps out to the profile and the portraits (`close_panel()` → `leave_sheet()`). A flip card turns only while it can take the focus, and a turn cut short always finishes; its back is set at the largest size that fits (`_fit_words()`). **The sheet opens on the Character's cards**, after the old class cards: a race card and an Identity card (`FlipCard`, `interface/pause/tabs/flip_card.gd`), each showing its front — the thing's own picture (`card_art` on `Race`; a placeholder in its colour, marked as one, until there is art) under its name — and turning over, while the focus or the pointer is on it, to its back: where the race starts on the web and what that gives, or the Identity's affinities, Passive and four Actions with their Power. The roster as portraits — the Dreamer above, then **the races two to a row**, each race named over its two, in SOURCE.md's order (`GameState.RACES`), **whether they march or not**; the marchers in colour and those left at the tower in greys (`assets/shaders/grayscale.gdshader`, lifted toward a mid grey so a dark face never sinks to black) — with the party's level beneath it. Beside it, the chosen Character: portrait, name, cognomen, calling, level, colour-coded attributes, fundamentals (Life, Guard, Power, Essence), passives, Actions with their costs, Traits, scars, their outfit and rings, and **their levels**: a level the party has reached is taken here (Take Level, two Trait points with it), and **the Web of Principia** button opens the web page on them (`page_wanted`, which the pause menu answers by opening that page and coming back to the dock after it) |
| **Principia** (`web`, whole) | **The web of principia, where Trait points are spent** (`WebTab`, `interface/pause/tabs/web.gd`; SOURCE.md, The web of principia), a whole page that pauses the game. On the left whose web it is — their name with the keys that turn to the next Character on the roster, their race and where they start, their level — the points left to spend as the page's one large figure, and the node in focus written out as a card would (`RulesText`): its kind and whose wedge, its name, what it gives, and whether it can be taken now and why not. On the right the web itself (`WebChart`, `interface/widgets/web_chart.gd`), drawn in the drawn layer's line and flat tone with the theme's inks (`WebChart/faint`, `line`, `open`, `held`, declared in `SkinMaker._drawings()`): in the night chart's hand: every link a hairline, every minor a dot, a notable a four-pointed star, a gift a larger one, a keystone and a bridge a star in a small ring, an entry a ring, the Dream as the twin moons' crescents; what is held in the full ink, what may be taken next in the open ink, the rest faint; the principia's names and their Olrún round the rim. The chart takes the keys: the arrows walk along a link that way, or to the nearest node when none goes there (`node_toward()`), and accept (or a click) asks to take the node in focus. It opens from the overlay's list on the Dreamer, or from the Party page on whoever it shows (`show_member()`) |
| **Inventory** (`stores`, docked) | GAME.md's pockets across the top of the left side — All, Rings, Consumables, General, Mystic, Key — centred between the keys that turn them on their pills, turned, while the keys are on the rows or nothing holds the focus (an empty pocket, which says so), with left and right (A D, the D-pad, the stick; taken in `_input` before the focus could slide across into the panel), or `tab_left` / `tab_right` (L2, R2) at any time, or clicked, the world running on. Each row is a button: the item, its category, who wears it, and what it does under that, the rows chained up and down, the list following the focus; the bag's count stands under it as a small word. **The right panel shows all the while the item whose row holds the focus** (`preview()`), **the way the Party page shows a Character** (the drawn layer, October 2026): at its head a stage (`%Stage`) where **its name is the panel's one large word**, in the name's own face, set as large as the room beside its picture allows (`%Called`, a `FitLine` standing on its foot) and resting on a horizon that runs off the panel's edge (`%Horizon`), **its kind, whether it serves in a fight and who wears it as tags under the line** (`%Tags`), **its picture resting on the line on a slab of its own** (`%Picture`, `Bust`; `Article.picture`, until it has one a labelled stand-in with its initial), and over it all **its facts as figures under small words** (`%Facts`: a ring's tier, how many are held, what one is worth over a stroke of the Sora's gold; `Widgets.figure_column()`); then, in a space that scrolls when they run past it (`About`), what it does (its `blurb`) and **its lore** (`Article.lore`, a longer piece of its story the list leaves out; placeholder text today); and along the foot, under a hairline, fixed, what can be done with it beside the reel of whoever it is for (`Deeds`); **pressing a row steps into the panel on it** (`choose()`), pausing the game. No model stands there (Roberto, October 2026: the space went to the item). **Over a ring's button stand the five ring slots of whoever is shown**, each ring as its picture, to look at only; **Put on turns them into the choice** (`_set_placing()`): they alone take the keys and the pointer, with the button, now Cancel, the rows, pockets and reel let be, and the slot chosen takes the ring — into the next free slot when it is empty, or in the place of the ring worn there, which goes back to the bag (`SaveData.wear_ring_at()`, `Character.swap_ring()`); back gives the choosing up — a ring **Put on** them or **Taken off**, a potion **Use**d on them, the Tonic of Rebirth **Drunk**, which opens the respec in the panel: pick a class, then one of its archetypes, and the Character is reborn at level one, the panel closing as the tonic is spent. A ring is put on into the next of five free slots, refused when all five are taken. **Who is shown is picked on a reel**, the way Breath of the Wild turns its tabs (`Who`/`Reel`, `turn_bearer()`): them large in the middle with their name, the one either side smaller beside the key that brings them in (`focus_left` / `focus_right`, Z and C, their bound labels) and pressed to bring them in, sliding along as it turns; it runs through the party as it marches and then everyone at the tower by race (`bearers()`, `GameState.by_race()`), the Dreamer first, those at the tower in greys as on the Party page (`Widgets.greyscale()`) |
| **Journal** (docked) | The quest log on the left — empty until quests exist (GAME.md's NPCs hand them out; roadmap §2): it says so in a line (`Name`) and a quieter one under it (`Flavour`), and at its foot sets **the journey's standing as figures under small words** (`%Standing`: its difficulty, the packs beaten, the relics found) |
| **Map** (`atlas`, whole) | **The sheet fills the screen**, the Tower and the party marked on it **by shape alone, with no names** (`MapMark.Mark`; Roberto, October 2026): the Tower a four-pointed star in its blue, the party an arrow pointing the way the leader faces, turned as the sheet is (`WorldMap.mark_outline()`; the facing is kept beside the position as `SaveData.world_heading`, saved, and the leader faces it again when a save is loaded), and the player's own **pins**, kept on the run and saved. Its keys are named along the foot, never buttons (Roberto, October 2026, after Elden Ring): the wheel, or the page keys (`tab_left` / `tab_right`: Page Up and Page Down, L2 and R2) zoom, the foot naming the Scroll Wheel on a keyboard and mouse and L2 R2 on a controller; a drag moves the sheet; `map_whole` (R, Triangle) shows it all again; `map_clear` (X, L3) lifts every pin; the map key
closes it. **Pins are set in marker mode** (`feature`: F, Square; `MapTab.set_marking()`): the pointer becomes a ring (`interface/marks/ring.svg`), the right stick moves it on a controller, and Confirm (E, Cross) or a click that does not drag sets a pin where it stands or lifts the one under it (`WorldMap.mark_at()`); back leaves marker mode before it leaves the page |
| **System** | **The night's chart stands cropped into the page's lower right corner** (`%PageChart` on the pause menu's page layer, one moon and the circle's arc, below and right of everything any pocket shows; the Map has none). **Five pockets of its own** along a tab row (`TabStrip`): **Saves** — the save browser (`SaveBrowser`, below), a **New Save** heading the live journey's list (refused while a battle is underway, as loading is); **Sound** — the three bus volumes; **Graphics** — fullscreen, window size, the quality (Low, Medium, High, Ultra), the antialiasing and the look options, the head of the page chained by hand (`_chain_head()`) so right walks along its first row and reaches Quality only after the last, and down goes to Quality; **Controls** — the camera's sensitivity and the key mapping, every bindable action, and a restore; **a key two actions share is yellow when they are used in different places** (Space jumps in the world and ends a turn in a fight, and the two never meet) **and red when they are used in the same place**, where one press would do both, with a note saying which there are (`Settings.overlap_of()` against `USED_IN`, which names the world, the menus or a fight for every action), the list chained from the slider through every row to the restore button so stepping down walks it all, its scroll following; **Accessibility** (`AccessPage`) — two sections, each under a heading that runs on into a hairline ("Seeing", "Motion and control"): the language; **colour vision** (Typical, protanopia, deuteranopia, tritanopia; `Settings.Vision`), which lays a daltonising correction over the whole screen at a strength (`interface/colour_vision.gdshader`, on a canvas layer of its own above every menu, held by Settings); screen shake; hit stop; reduced motion (`%Calm`); keeping up a run after a dash without holding the button (`keep_running`); and the camera turned or tilted the other way (`invert_turn`, `invert_tilt`), each with a line on what it does. The Sound, Graphics, Controls and Accessibility pages are the shared `SettingsPage` scenes under `interface/settings/`, the same four the title's `SettingsWindow` panel holds, **every one standing in the same centred column** (`SettingsPage.CONTENT_WIDE` 904 px, as wide as the Graphics page's grid), so turning from one to the next the page keeps its place. **A switch that is on keeps its resting plate**, so while it holds the focus it wears `SwitchLit` (`Widgets.light_switch()`, every page's switches lit as it is first shown), its words inked for the sand Godot lays over it, which never gives a pressed button the focus colour |

**The save browser** (`interface/saves/save_browser.tscn`, after Baldur's Gate 3's load screen)
lists the journeys down the left under a heading that runs on into a hairline, one row each — who
leads, their level, the difficulty, how many saves, when it was last played or that it is over —
the one played last first; and down the right **the journey in focus named the way the pause
overlay names the one in play** (`%Masthead`: where its newest save was made, its Dreamer in the
name's own face as large as the column allows, its level, difficulty and time played; the live
run's own before its first save), then its saves (focusing a journey opens them), newest first, each with
its picture, how it was made and where, the level and the time played, and when (in the
player's own time). Pressing a save loads it, asking first over a run in play (`ConfirmBox`); the
delete key (`feature`: F, Square), or its clickable key along the foot, deletes the save or the
whole journey in focus, asking first. Both lists are chained up and down and lead left and right
to each other; the pointer coming over a row takes the focus, so the keys along the foot act on
what it is on. The title shows it for Load Game, with a Back; the System page's Saves pocket
(`SavesPage`) shows it with `saving` on.

**The title stands before a set of its own** (`interface/screens/title.tscn` over
`title_stage.tscn`, after Deadlock's main menu, which shows its title before a backdrop built for
it and never walked; Roberto, October 2026: the world itself showed the title badly, its horizon
broken, its sky not black and its sand not white). `TitleStage` holds the night's sky shader (black
with a breath of purple, the twin moons glowing moderately, their light kept to the sky), a key
light low behind the eye that lights the sand alone and casts no shadow, one fan of ground spaced
evenly in the angle it is seen at and flat out to `FAR_REACH`, so its horizon is the true one, and
placeholder dunes after a gypsum field (crests that wander, dunes a little taller or lower than
their neighbours, a sharp brink between a lit slip face and a shaded back) sinking into the flat
long before the horizon. **The dunes do not stop where the ground goes flat** (Roberto, October
2026: they vanished at the title's words, and were to fade instead): from `DUNES_WIDEN` on they
are counted further and further apart (`_dunes_to()`, `_wave()`), so that each is still seen
over several rows of the screen however far it lies, unevenly so as not to read as ruled, and
where they are too far to raise they are **painted into the sand**
(`interface/screens/title_sand.gdshader`): a soft fold of shade behind each brink, one behind
the other and fainter up to the horizon, where the sand is left plain for the sky to meet. The
ground hands the shader every point's place among the dunes and how much of a painted one
shows there (the mesh's `UV`, from `_wave()` and `_painted()`), so the painted brinks carry on
from the raised ones. A fold takes the key light away in the shader's own `light()`, which
works the engine's diffuse out term for term (Burley's; the near dunes come out within 1 of
255 of the engine's own) and goes from what shows as white toward a back's shade: the far sand
stands well over white under that light, and by more to one side of the view than the other,
so a fold made by leaning the ground's normal showed as nothing and then as a hard dark line
(a shader that names no diffuse model is given Lambert's, whatever the manual says, which
greyed the whole sand until `diffuse_burley` was named). **The dunes' shade is kept light**
(the set's ambient light at 0.75: Roberto, October 2026, had the dunes "a little more faded
out, even at close distance"; it lifts every back alike, the lit sand being white already, and
the painted folds go `depth` 0.4 of the way to that lighter shade). **It is never quite still, and never busy** (Roberto, October 2026: subtle, slow, continuous
motion that reinforces the atmosphere): its stars turn slowly about a pole off to the upper left
(the sky's `spin_rate`, 0.0012 a second, about a pixel and a half a second at the window's
size), wheeling past the Dreamer's constellation, which stands still with the stars the sky holds
under it and the moons; its washes drift where they lie; and **wind blows spindrift across the
near dunes** (`title_sand.gdshader`: faint wisps streaming downwind on the sky's clock, thickest
just past each brink and in passing gusts, fading with distance, paler over a shaded back and a
breath darker over a lit face, a few levels on the screen). **The sky's colour keeps to the
left** (Roberto, October 2026: the centre and right hold the constellation, the title and the
moons): the washes gather round a direction through the view's upper left (`nebula_at`, handed
to the sky as `wash_focus` by `frame()`) and lie thin elsewhere, over a quieter night. **Nothing
stands in it**: no Character, no Tower. It is framed by where
things fall on the screen (`frame()`: the horizon at `horizon_share` 0.42 of the height, the moons
at `moon_at`), and the title lays everything over it against what it reports (`horizon_y()`,
`moons_middle()`). **The night's chart stands in the set itself, round the moons** (`%Orbit`, a
plate with `interface/screens/title_chart.gdshader` on it, facing the eye from `ORBIT_FAR` off
the way the moons lie; Roberto, October 2026: a circle laid over the picture did not really
encompass the moons, which stand in perspective away from the middle of the view, and it was
to be in the game as the fight's menu is, with more of it in the sky): the chart's circle
through the four tips of the two (`tips_reach()`, the moons' own measure in the sky), broken at
its top and foot with a small ring in each break, and **a second circle of another design round
both** (`ORBIT_OUTER` as wide, broken at either side with a four-pointed star in each break:
the first marks the upright, the second the level). Seen through the eye's own lens it lies on
the moons exactly, 0.004 of a moon off at worst. Its lines are as thick on the screen as the
interface draws its own however the plate is turned (a distance counted in pixels across the
line, by how fast it changes from one pixel to the next), and its inks are the theme's, handed
over by the title (`ink_orbit()`) and **weakened for a picture mixed in linear light**
(`TitleStage.linear_share()`: the interface mixes in the screen's own, where 0.16 of a pale ink
on the dark sky shows as 0.033 of it does in the scene; a dark ink on white would need 0.315).
**Nothing is drawn on the sand**: a circle laid round the menu there in the same hand, which
he had asked for as "some lines on the sand", he had taken away on seeing it. **The title
always draws at full quality** whatever the
player chose (`Settings.hold_full_quality()`: the screen's own lines, the finest smoothing and
filtering), the set costing little.

"BLACK SKIES" sits in white on the sky and "WHITE SANDS" in black on the sand, **all in
capitals** so every letter is one height (Roberto, October 2026), Cinzel Black at `0.105` of
screen height, **placed by its ink, not its label box** (`_glyph_height()` reads a capital's
height off the `TextServer`): the upper word stands on a baseline `GAP_RATIO` over the horizon and
the lower hangs its capitals the same way under it, and **the narrower of the two is set a little
wider apart so both run one width** (`_ink()`, a `FontVariation`'s `spacing_glyph`). **At either end the
horizon melds** (`%Flair`, `interface/screens/horizon_flair.gdshader`, after the painted smoke of
Pyre's title card and League of Legends' interface; Roberto refused a smear of the screen, which
read as low resolution, and then ribbons with a traced edge, which read as strange lines):
toward the sides the sand lifts into the sky as mist and the sky sinks into the sand as shade,
one field of smoke (noise warped twice through itself, carried outward) deciding how much of each
point is sand, soft where it passes from one to the other and full of fine grain, with no line
and no edge anywhere in it, and kept loose (wound tighter through itself it drew rings as agate
has and left dark blots in the sand, calmer under the horizon than over it, since a dark curl
on white weighs more than a white one on the dark); the middle is left exactly as the set draws
it. It runs on **the
title's own clock** (`_flair_clock`, handed to the shader as `phase` every frame), which stands
still while the interface does, the smoke holding as it is; and it is given **the very row the
sand is drawn up to** (`TitleStage.horizon_y()`, the ground's far edge, made one level line
across the view), since a horizon given a pixel off shows through the meld as a hairline. For
the same reason **the eye is tilted so that edge falls exactly between two rows of the window's
pixels** (`frame()`, the row nearest `horizon_share`, worked out again whenever the window
changes size): an edge inside a row leaves that row half sand and half sky, a tone of its own
that shows as a line wherever the meld has made both sides of it alike (Roberto saw it white at
2550 by 1438, where it fell 0.73 of the way down a row; at 1920 by 1080 it fell 0.18 down one
and never showed). The
drawn layer over the set is sparing: the chart's circles round the moons, which stand in the
set (above), and the one star that falls (below). The menu runs **one choice under the other** down the
middle of the sand, Elden Ring's way, each a `ChoiceCentred` (the overlay's choice in the sand's
inks: words alone, the one in focus on a slanted plate of the sky with the twin moons at its head,
its words in the very middle): Continue (the newest save of any journey), New Game, Load Game (the
save browser on a page of its own as the new-game page is, named over a rule that draws itself,
where it stood in a dark box over the view), Settings, Exit, the first in focus; the menu
is built anew each time it is shown, **every resting choice with a soft light behind its
words** (`WordGlow`, the drawn layer above), and **keeps the keeper of its focus through that**
(`_wipe()` frees its buttons alone, `_choices()` are those buttons: the keeper stands among the
menu's children, and a plain clearing freed it with them). **One
star falls on the title, once, and becomes the Dreamer's** (Roberto, October 2026: one falling
star, not many now and then, and it turns into the shining one): nothing is drawn in the sky
over the words until a button is pressed; the press that opens the menu sends a star down
across the sky from the moons' side (`%Falling`, a `FallingStar`,
`interface/widgets/falling_star.gd`: `fall_to()` a point in a colour, `landed` when it is
there; a streak that slows as it comes, its tail as long as it is fast, its head turning ever
more slowly and the size of a constellation's first star as it lands its own way up), to where
the Dreamer's own star stands, and **from there the Dreamer's constellation unravels over
"BLACK SKIES"** (`%Sign`, a `SkyChart` with the Party page's size and field and no circle,
moons or meridian, cast as the title opens, held back with `withhold()` and let out with
`unravel()` over `UNRAVEL_TIME`). **The stars it joins are the sky's own** (Roberto, October
2026: the constellation was to line up with star dots of the sky): the sky holds a star where
each of the sign's but the first will stand, there from the start, lit and glowing as every
other of its field (`_light_sign()` → `TitleStage.light_stars()`, which turns each place on the
screen into a direction for the sky's shader, `named_stars`), so the lines run from dot to dot
and each mark turns in over a star that was already there. The sign's shape is not moved to
the field's stars, which would give the title another sign than the Party page's. It is the one
sign the Dreamer has, **turned so
their own star leads from the left**, away from the moons (below), that star **coloured from
the Dreamer the newest save holds just as their Party page does it**, or from the authored
Dreamer when no save reads (`_cast_sign()`), and **set by eye rather than by its chart**
(`_seat_sign()`): what is drawn of it centred across the screen whichever way its stars fell,
its lowest point `SIGN_CLEAR` over the capitals of the upper word. It steps aside with the
lettering; the menu opened again shows it whole with nothing falling, and so does a title
opened while the interface is held still (`Widgets.still`).
Starting fades the screen to black and into the world once it has loaded (`SceneManager.go_to()`
over the title's `FADE_TIME`), the moons glowing meanwhile; nothing of the title moves (Roberto,
October 2026: no zoom into the desert).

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
  none. A talk is opened by a tower `Resident` or by an `Npc` through `NpcHost` (§15).

**The staging is Hades', the hand the interface's own.** `Conversation` (a `CanvasLayer`) stands
two **`DialogueBust`s** either side of the screen, framed close from the waist up (`distance`,
`height`): `SubViewport`s with their own 3D world, a camera, a light and an `Avatar`, the Dreamer
on the left turned toward the guest on the right. The one speaking is lit, the other dimmed, and
each line makes the speaker's figure react to its mood (`Avatar.react()`: a hop, a shudder or a
nod — placeholders for the models' reaction animations). Between them, in the middle of the foot
of the screen and narrower than it, what is said is **set as a Character's profile is**
(`CharacterProfile`, §17; Roberto, October 2026: the dialogue had seen none of the interface's
new look): the speaker's name in its own face (`Signature`, a `FitLine`, every name one size as
on the profile) with their cognomen under it at the size every cognomen takes (`Cognomen`), the two standing on a
**horizon** (`Hairline`) that sets out, with its star, from the speaker's side (`backwards` for
the guest, on the right) and draws itself whenever the speaker changes (`_turn_to()`); under
it the words (`Speech`). All of it stands on the pane a page's panel is, so nothing read stands
on the world; there is no plate and no portrait, the figures standing beside it. Where a talk
happens while something goes on (the lift riding through it), a small word over a rule of its
own width says what, straight on the world (`%Ride`: a `WorldKicker` over a shadowed
`Hairline`), as the world's own notices are headed. Interact, the left mouse button or Enter
advance; `cancel` leaves; the last line closes it, and the keys for both are named under the
pane as the device in hand calls them (`_name_keys()`). `tests/look.sh menus` shoots it (`talk`,
`reply`, `ride`).

---

## 17b. Text and translation — `locale/`, `tests/strings.py`

**Every piece of text a player reads can be translated**, by Godot's gettext flow; the English in
the code and the data is the source language, and no translation ships yet. The rules:

- **Text written in a script goes through `tr()`**, or `TranslationServer.translate()` in a
  static function, **before it is filled in**: `tr("%s joins you") % one.display_name`, never
  `tr("%s joins you" % name)`, so the template is one entry for the translator. A count takes
  `tr_n()` (the map's pins). A sentence split over lines for width is joined inside the call.
- **Data text** (names, blurbs, dialogue lines) is translated where it is read out:
  `Entity.title()`, `Item.title()`, `Character.calling()` and `Dialogue.spoken()` translate what they
  return, and a name or blurb set straight on a control is translated by the control itself
  (Godot's auto-translation). A control is never found by its text, since its text is the source
  string (the new-game panel lights its pickers that way, which works only because it compares
  the source strings).
- **A control whose text is built from translated parts turns its own translation off**
  (`auto_translate_mode` Disabled): the sheet's rich text and an action card's, whose markup would
  otherwise be read as words, and the game's name on the title, which is a name.
- **What names something is in title case; what says something is a sentence** (Roberto,
  October 2026: "Motion and Control", as a commit's title reads). A heading, a setting, a button,
  an action in the Controls list, a prompt's command ("Ride the Lift") and the name of a thing
  capitalise every word but the connectors (articles, conjunctions, prepositions); a particle
  that belongs to its verb is no connector ("Put On", "Take Off", "Walk Up"). A note, a status,
  a line of the log and a description stay sentences, and so do the few words that say whom an
  Action is aimed at ("One enemy"). `tests/strings.py` prints every short line that looks like
  a name and is not in title case; one that is a sentence after all is listed in its
  `STATEMENTS`.
- **The string table** is `locale/messages.pot`, written by `python3 tests/strings.py` from the
  `tr()` calls, the constants of display text it lists (`DISPLAY_CONSTANTS`: the difficulties,
  the settings' names, the attributes, the glossary, and a constant that is one string, read whole
  however it is split over lines), the scenes' text properties and the data's text fields
  (`DATA_FIELDS`). Godot's own generator reads neither constants nor custom resources, which is
  why it exists. A language is the template copied to `pt_BR.po` (Poedit) and
  added under Project Settings > Localization > Translations, after which the Language setting
  lists it. **Checked with pseudolocalization**
  (`internationalization/pseudolocalization/use_pseudolocalization`): every translated string
  shows accented and bracketed, so a plain one on a screenshot is one that bypasses the table. The
  sheet probe lays in a two-line Portuguese translation and reads a journey's line on the save list
  in it.
- **The language** is a setting (`Settings.language`, on the Accessibility page of the settings
  and the pause menu's System page): English, the default whatever the machine's own, and every language
  a translation has been added for (`TranslationServer.get_loaded_locales()`), each listed by its
  own name; none is added yet.
- **Left as it is, on purpose**: the glossary finds its keywords by their English names (the code
  is written in English), and a scar's name is written into the save in the language it was taken
  in.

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
  that uses it, shared by the world and a battle run alone; neither fog touches the sky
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
  **the sky's washes** (`night_sky.gdshaderinc`, the same recipe in three dimensions), and
  **the smoke that rises off every Nightmare** (`nightmare_smoke.gdshader` on
  `characters/nightmare_smoke.tres`, stood by `Avatar.dress_nightmare()` as the body's `smoke`:
  a plane from the feet up past the head that turns about the upright to face the eye, dark
  night violet curling up off the body and thinning out below the plates over it, on the sky's
  clock, each its own way, fading with the body; in the world and in a fight alike, so the black
  figures read as made of the night they come out of). Weighed and left out: the screen's fades
  (he asked for a plain fade to black), surfaces of the interface (soft gradients over surfaces
  were refused), and the spells' placeholders (their looks are his to draw; the include is
  there when he wants smoke in them).
- **`assets/shaders/sand.gdshader`** is every ground in the game (§15a), with its look authored in
  `world/terrain/sand.tres`, every value a placeholder: a near-white tone swinging slightly over
  40 m; **wind ripples** (0.36 m, skewed like real ones, their heading wandering, gathered in patches
  and calmed on steep faces and wet sand) over a broad 2.8 m swell, all as normal detail; a
  **grain** in three sizes, from a pixel's worth up to a hand's breadth, in both the facing and the
  tone, so the sand reads granular rather than combed; **rock** wherever the slope passes about 48°
  or the ground map says so, with a crisp, broken edge where it gives way to sand; **soil** as
  the ground map's life says: dark, violet, clumpy earth where it is lush, dry violet-grey dirt
  strewn with gravel where it is less so, the dirt's edge ragged where the sand swallows it; a
  few **glinting grains** that catch the moon up close; ripples that creep downwind (§15a);
  **salt** on the dry lakes, white plates split by darker ridges (`salt_crust()`, warped cells,
  patchy); outside the desert plain earth, a green floor and paths (the `regions` group); and
  **prints**. Every
  detail fades by the size of a pixel, so none of it shimmers at the Hades distance. The slow fields
  (tone, patches, the wind's wander) are worked out once a vertex on the terrain, which is what
  keeps the sand at about 1.5 ms over a plain material at 1080p (measured). It writes its own
  `light()` — soft wrapped diffuse and a faint sheen — because only `light()` knows whether a spot
  is in shadow, and glints must not shine there. Its vertices carry the ground's true facing,
  though the shading never uses it: the shadows' bias pushes along it, and with every vertex
  facing up a cliff shadowed itself in dark blotches.
- **The rock** is one stone wherever it shows — the ground's rock, the rock meshes and the
  boulders — from `assets/shaders/rock.gdshaderinc`: dark, violet-grey stone in patches of a
  redder and a paler one (and in the forest a pale limestone, `pale_colour()`, the `rock_pale_`
  values; the ground's rock turns pale with the region, a mesh by its `pale` uniform), laid on all three planes blended by the facing (triplanar), so a cliff never streaks.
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
  scrub-covered limestone: maquis ground and bushes, stone pines and cypresses over grey,
  weathered rock showing through; the coast stands on the same rock. The forest is a classical
  Mediterranean wood from Quaternius's Stylized Nature MegaKit tinted by kind — holm oaks, stone
  pines with umbrella crowns, tall dark cypresses, twisted olives, maquis and grey rosemary — over
  the blended grass, clover, small flowers, mushrooms under the oaks, roots at every pine and oak,
  fallen wood and pale stones; the kit's ferns and broad-leaved plants were dropped as tropical.
  Leaves are tinted by kind, whatever the kit's textures say; bark is washed half grey, so no
  trunk reads red under the moon. **The leaf and flower sheets keep their coverage at a
  distance** (Godot 4.8's `mipmaps/preserve_alpha_test_coverage` on their imports, at the 0.5
  `cut` the foliage shader uses): a box-filtered mip averages a leaf's edge into half-clear
  texels that the cut then drops, so the common tree's crown passed 23% of its texels whole and
  6% at its seventh mip, thinning to sticks as it drew away; it now keeps about a quarter at
  every mip. Beaches outside the desert are pale pebbles, small and close.
- **Prints in the sand** (`SandMarks`, `world/terrain/sand_marks.gd`, after Journey's detail map).
  A `ScrollingField` 48 m across in 1024² cells follows the leader, or a fight's middle while one
  is staged, and every foot on it presses it — a person's, and a mount's, a companion's or a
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
  dark stamp. **The sand caves**: the sand's shader
  reads the prints (`assets/shaders/sand_marks.glsl`, `marks_at()`), tilts its facing by their
  slope, shades the hollow and lightens the rim, churns the grain inside, and moves the ripples and
  the grain it draws into each print — sunk along the view by the print's depth (`mark_sink`) and
  slid down its slope (`mark_slide`) — so the sand's own texture flows into the dent rather than
  a dark shape being laid over it. **A step kicks up a little sand from the ground itself**
  (`_kick()`), **in the ground's own colour**: `Terrain.dust_at()` reads the ground map coarsely
  the way the sand's shader does (region, the life's bands, rock and damp, no noise) in the
  colours that shader is authored with (read from its code, since the headless renderer the
  probes run on cannot be asked for a uniform's default), as a share of the white sand's, and the
  particles keep the colour they are emitted with (`particle_flag_preserve_color`, Godot 4.8), so
  the sands still kick up white while a forest floor kicks up its green and soil its dark: a few
  grains skidding low the way the foot pointed, and a soft, faint puff that hangs low and fades; the first cut flung it from the heel's height up to 1.6 m/s, which Roberto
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
  for the Gaea map, softened over `PENUMBRA` (1.5 m), into
  `world/terrain/gaea/baked/moon_shade.png` (2305 × 5121). What
  stands on the ground is the terrain itself, every rock formation of the Outcrops' layout (a
  cylinder of most of its radius up to its top) and the Tower (its wall up to its parapet);
  `world/terrain/bake_moon_shade.tscn` runs it, a scene rather than a bare script so the world's
  own scripts compile against the game's autoloads. Run it after the Gaea bake. The Terrain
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
  lies 200 m across the desert and every formation's falls far off; at High on the M4 the frame
  time measured the same either way (about 26 ms), since the shadow maps reach only 60 m. Plants
  keep their engine lighting and so take no baked shade: a tree in a far valley's shadow stays
  moonlit.
- **The brushwork** (`assets/shaders/paint.gdshaderinc`) — **shelved, off by default**: Roberto
  found the plain, grainy sand looked better, and the painterly sand is to be come back to later.
  It is switched by the `brushwork` shader global (0 in `project.godot`), which the Brushwork look
  toggle sets (off unless chosen); at 0 every surface is exactly as it was before it. What stands
  is the last of several tries: the dunes keep their own shape, and their sand carries a brush's
  bristle marks, as if the god of the land had swept them into shape (`brush_marks()`): sweeps
  `brush_sweep` metres long and wide laid along each dune's contours (the wind's ripples on the
  flat), one to a cell of a grid, overlapping and softly taking over from one another; in each,
  fine grooves `brush_spacing` apart gathered in bundles, wandering, fading toward its ends and
  breaking up where the brush ran dry (`bristle_groove()`), drawn only by the light
  (`brush_depth`, `brush_shade`) and read through the footprints, so feet press into them. With
  it the light falls in soft painted values (`brush_light()`), shadow edges go ragged
  (`brush_shadow()`), the ground map is read through a warp (`brush_warp()`), and the ripples step
  back (`brush_ripples`); it costs about 2.4 ms a frame. **Tried and dropped**, worth not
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
- **What a frame costs.** At the default window on a Retina Mac (2560 × 1440, the 3D drawn at
  1920 × 1080 and upscaled), medians with every look on, the party on mannequins and vsync off:
  about 9.9 ms a frame on open dunes, 10.4 on the riverbank and at a formation, 10.9 by the
  oasis, 11.0 at home among the Tower's grass (0.7 ms of it the grass), 14.1 on the coast with
  the surf and the seagrass. A full meadow cost 1.1–2.3 ms where it filled the view, once the
  clump noise was two noises rather than a Voronoi of nine cells a vertex. With vsync on a 60 Hz
  screen that is a steady 16.7 ms; a 120 Hz screen allows 8.3 ms, which the game does not yet make. SSR and SSIL are off: at this
  angle, on matte sand, they cost more than they showed (they are the Ultra tier's now, opt-in: §3, Settings). Those numbers were taken with the old
  high camera; the continent's regions under the low one are measured in §15a.
- **Atmosphere.** The vignette is the environment's (§4); the dust motes that drifted round the
  leader were taken out with the blown sand. Glow is now crossed on purpose by relics (emission 2.5), every body's hit
  flash (`Avatar.flash()` lights the emission too) and the tower's plinths (0.4).
- **Palette.** The interface's own colours are `Palette` (§17); the world's are these. Deep sky `(0.02, 0.01, 0.04)`, near-white sand `(0.92, 0.91, 0.92)` shading to
  `(0.84, 0.83, 0.85)`, a cool moon `(0.94, 0.95, 1.0)` and a violet fill `(0.62, 0.56, 0.86)` over a
  pale violet ambient `(0.72, 0.72, 0.86)`, a light violet-grey rock `(0.64, 0.60, 0.68)`, purple
  water, target glow `(1.0, 0.84, 0.40)`. The mountains' earth is a light grey
  (`earth_tint`), the forest's leaves and floor bright greens, its rock and cliffs a pale, faintly
  warm limestone; the white desert stays the whitest thing on the map.
- **Models.** Every body — battle units, the PlayerBody, followers, a pack's figures, residents, the
  dialogue sitters — is an `Avatar` (`characters/avatar.tscn`), **the one seam Roberto's rigged
  models plug into**. `dress(character)` wears the Character's own `model` once they have one,
  otherwise a Mixamo mannequin by `gender`: **X Bot** for women, **Y Bot** for men, X Bot standing in
  until `ybot.fbx` is downloaded (`assets/models/mixamo/SOURCE.md`). **Nightmares wear the
  mannequin too, in black** (`dress_nightmare()`, `shadowed`, `SHADOW` with `SHADOW_HUE` of their
  own colour so they stay told apart), sized by their stature and playing the same clips, until
  they have models of their own (`Nightmare.model`). **A mannequin is dressed as a knight of the old
  Arthurian films**: its plates polished steel washed with its Character's colour (`Character.tint()`)
  (`STEEL`, `STEEL_TINT`, metallic 0.85 at roughness 0.28), catching the moon and blooming, its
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
  the nearest thing of interest within 10 m (`Avatar.INTERESTS`: the figures of a pack, relics, NPCs,
  each with its `gaze_point()`), and in a fight each body looks at whoever is acting, while it acts
  at whomever it aims at, otherwise at the nearest enemy (`EntityView._gaze_target()`); standing
  still it may **rest** in a looping pose for a lingering party or a fighter readying an action
  (`rest()`, `RESTING`: `wait` with the arms folded, `squat`, `guard`, `shield`, `poise` (a crouch,
  the library's sword block; its mid-air ninja idle floated the body), `channel`, `lantern`,
  `torch`, `kneel` or `aim`, a hand held out).
  Conversations use `agree` and `headShake`; a fight plays `strike` (a sword attack), `cast` (a
  spell) and `fall` (a death) from the library, and `victory`, the pose a won fight ends on, the
  library's dance as a placeholder. `set_tint()`, `set_alpha()`,
  `flash()` and `topple()` carry onto the model.
- **Battle units** stand in their lines on the sand. Over every enemy a 2D plate projected from its
  3D position carries its name, its chips and its Life bar, and its intent above that; the party's numbers live on their cards, with an alert over the card of whoever a
  foe means to strike next. A ring on the sand marks the acting unit (white) and targets (gold),
  and a mark on the chest whoever the aim lands on. A felled Nightmare fades; an Unconscious ally
  lies down, dimmed.
- **Feel.** `BattleCamera.jolt()` shakes gently (respecting the setting), `BattleCamera.punch()` leans the camera
  into a body that just went down, a hit-stop all but stops time on every blow, longer on crits and deaths, and
  `EntityView.flash/show_popup/sink/collapse/cheer` handle hits, numbers, deaths and the victory pose through the
  unit's `Avatar`.
- **Staging.** A fight opens on a walk-on (`Formation.march_in()`) under a wide shot and closes on a
  held beat (`Battle.hail()`) before the debrief — both timed by exported beats on `TurnCycle`, both
  skipped wholesale by `TurnCycle.rush()`.
- **Sound.** Music and ambience crossfade rather than cut, a bed runs under each place, and every
  walker lays down footfalls matched to the ground it rays under itself. **The forest's bed** is a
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
| `move_up/down/left/right` | W A S D, arrows | Left stick, D-pad | Walking; in battle, left and right turn the menu's page and up and down look along it; once an action is held, left and right walk the aim and down lets it go |
| `interact` | E | Y (Triangle) | Doors, stations, residents, NPCs, lingering companions, dialogue — moved to Triangle for the jump, as Elden Ring has it |
| `feature` | F | X (Square) | What the leader's Traits give them in the world: a rider gets down from their mount or back up, one with a shape changes into it or back (`PlayerBody.change_way()`); nothing for anyone else |
| `jump` | Space | A (Cross) | Jump; the party jumps a beat after |
| `dash` | Shift | B (Circle) | A tap dashes (in mid-air too; down a slope, but not down stairs, it drops into a slide); held, it runs half again as fast, and keeps a slide going — or, with Accessibility's `keep_running`, runs on from a dash until the leader stops walking. The party follows. Bindings saved as `slide` are read as `dash` |
| `select` | Left mouse, E | A (Cross) | Taking a menu entry or a button outside a fight |
| `cancel` | Right mouse, Backspace, Q | B (Circle) | Back out of a list or a panel outside a fight |
| `slot_1` … `slot_4` | 1 2 3 4 | X Y B A (Square, Triangle, Circle, Cross) | Battle: take up the entry in that slot of the open page; the held action's own slot again commits it |
| `battle_cancel` / `battle_confirm` | Q / E | Circle / Cross | Battle: Cancel lets a held action go; Confirm takes up the card looked at, or commits the held one. While an action is held they answer before the slot keys, so on a controller an action taken up with Circle is confirmed with Cross and let go with Circle |
| `feature` | F | Square | The Party panel's cards and story; the Map's marker mode |
| `map_whole` / `map_clear` | R / X | Triangle / L3 | The Map: the whole sheet again; every pin lifted |
| `map` | M | Share, touchpad | Opens the Map from anywhere, and closes it |
| `quick_save` / `quick_load` | F5 / F9 | — | A quick save of the journey, or loading its newest; a controller saves on the Saves page instead |
| `empower` | Shift | L2 | Battle: Empower on or off, on the pages of Actions |
| `defend` | Space, Enter, KP Enter | R2 | Battle: take up Defend, and commit it with the same key (it was `end_turn` until the one-Action turn) |
| `pause` | Escape | Start | The pause menu: the overlay, and closing it all from a page |
| `tab_left` / `tab_right` | Page Up / Page Down | L2 / R2 | Turn the Inventory's pockets (left and right do too, while no item is picked); zoom the Map. The pause pages no longer turn: they are chosen on the overlay |
| `focus_left` / `focus_right` | Z / C | L1 / R1 | Turn the Inventory's reel of Characters, and the tabs of the System page and the settings panel from anywhere on them; on a keyboard the hints name the tab row instead, reached by stepping up |
| `turn_left` / `turn_right`, `tilt_up` / `tilt_down` | — (the mouse turns and tilts the camera) | Right stick | Turn and tilt the exploration camera, both scaled by `Settings.camera_sensitivity` (the Controls page's slider) and flipped by Accessibility's `invert_turn` / `invert_tilt` (`Settings.look_sign()`) |
| `ui_accept` / `ui_cancel` | **E** and Enter / Space · **Q** and Escape | A / B | Godot's own focus actions, extended so E takes and Q backs out in every menu; the battle menu holds no focus, so they do nothing in a fight |
| `ui_left` / `ui_right` / `ui_up` / `ui_down` | **A D W S** and the arrows | Left stick, D-pad | Godot's own focus actions, extended with WASD so every menu walks on them (Roberto, September 2026) |

The built-in `ui_*` actions keep Godot's own defaults (the D-pad and the left stick move focus, A
accepts, B cancels), so **every menu is walkable with a controller**: buttons take focus
(`focus_mode`), each list grabs focus when it opens — the commands on a turn, a command's list when
it opens, a pause page when it is shown, a panel when it opens. **The battle is the one place that
works otherwise**: its menu holds no focus and has keys of its own, and **a keyboard and a
controller can do exactly the same things in it** (Roberto, October 2026; the menus probe fails on
any battle action bound on one and not the other). Rebinding a key never touches what an action
answers to on a controller (`Settings._bind()`). **Every battle key is read once a press**
(`Settings.fresh_press()`): a key or a button going down, or a stick or a trigger pushed past half
way after it was let go — a trigger or a stick reports a run of values as it moves, each of them
"pressed" past the dead zone, and read raw one pull of R2 would end two turns. **No menu loses the focus to its own rebuilding**
(`interface/focus_keeper.gd`, watching the pause menu, the settings window, every panel, the title's
menus, the dialogue and the result screen): pressing a button that rebuilds its list frees the
button in focus, and the keeper hands the focus to whatever now stands where it was, by the path
of child indices it noted, or to the nearest focusable control above it.

Every one of them is rebindable in Settings; nothing reads a keycode directly. In battle the
command screen is offered every key, button and action first (`CommandScreen._input()`), since
its buttons live in a SubViewport the main viewport's focus never reaches. The exploration
camera takes the mouse (captured, its pointer hidden, while the party walks) and the right stick.
**There is no pause button**: the pause action (Escape, Start) opens the menu's overlay, which
shows the pointer again; the game pauses only once a page is open (§17).

**A controller coming loose pauses the game** (`Input.joy_connection_changed`, heard by the pause
menu), as a console requires, so a flat battery never leaves the party walking into a pack alone;
plugging it back in leaves the menu for the player to close. **A controller never drives the game
while its window is out of focus** (`input_devices/joypads/ignore_joypad_on_unfocused_application`):
without it, a pad reaches every window on the system, the editor included.

---

## 20. Placeholder tuning

Every number here exists to be overwritten.

| Value | Placeholder |
| --- | --- |
| Bodies | Mounted: the mount half the rider's Life, the charge half again and a point of poise; in the world a quarter faster and a quarter higher, coming round at 2 rad/s, gathering pace at 12 m/s² and giving it up at 16 (a follower's mount 2.5 times as readily). Beast: the bite 2 + a quarter of Dexterity, the prey a quarter less to anyone else; it stands 0.75 m behind and 1.25 m aside in a fight, pounces in 0.3 s each way, and keeps 1.25 m aside and 0.5 m behind in the world. Summon: half its owner's Life and attributes, their dependable Action; a brood three at a third each; a titan double. Shift: Guard half again, Strength driving Strikes, a quarter faster in the world; Second Skin a fifth of Life. Image: two decoys at most, a burst of 2 stacks. The horse 2.8 m long, the lion 1.8, the stag 2.25 tall |
| Costs | SOURCE.md's where an Identity's Action gives one: every Identity one Action at 0 Power and the rest at 1 to 3; an item and Defend free; an empowered form as much Essence as the Action's Power, 1 at least |
| Damage | Identity Actions mostly 3 to 6 + the driving attribute × 1 (`harm`, `might`), the AoE ones lower; the default empowered form × 1.5 and a stack of an affinity; every number mine where SOURCE.md gives none, in the Identity files (`actions/library/characters/`) |
| Criticals | `5%` unless an action says more, `× 1.5`; Precision +10%; Backstab certain on a target not looking |
| The web | 2 Trait points a level, levels 0 to 20; a minor +1 to an attribute or a small share; an entry +1 to each of its principium's two; notables, gifts and keystones as SOURCE.md writes them, their numbers mine where it gives none; a Dream minor +1 to its attribute |
| Elements | At most 3 stacks; a burst deals the triangular number of its stacks times half the burster's attribute (at least 1), each chained burst half again; burst Conditions 5% a level (Blaze 2% of Life, Fracture and Confluence a Power, Spark 1 Life, Night 1 Essence, Ether and Entanglement a barrier of Guard) |
| Guard | `1 + Dexterity` barriers; a barrier takes 75% off one blow and is spent by it; spent across fights; a barrier spent is worth 2 to a planner |
| The pools | All four spent across fights; after one, half of what each lost back, rounded up; Defend a barrier and a Power (Still Water an Essence too); rest all |
| Nightmares | Wisp 32 Life, Wraith 48, Husk 64, Golem 96, Behemoth 200, Leviathan 480; poise 1, 3, 3, 4, 6, 8; the Behemoth and the Leviathan act twice a turn; a heavy blow a quarter of Life |
| Rings | Might +1 damage a blow a tier, Vigor +8 Life a tier, Hourglass +1 Power kept a tier; the Eagle Talisman, Beloved Nightsbane and Elk Signet wear Precision, Might and Vigor as placeholders; 24 Sora; a tier costs value × tier to raise, up to 5 |
| Values | Potions 16 Sora; elixir 32; tonic 64; grenade 16; the Moon Shard 48 |
| The starting run | The Dreamer, every companion on the roster (Aeron, Gwendolyn and Sharona marching) and 2 Life Potions |
| Encounters | Lone Wisp 20 xp, 4 Sora; Husk Pack and Wraith Coven 40, 8; Warband 80, 16; Golem Ambush 70, 14; the Deep 200, 32 |
| AI weights | kill 24, Power 0.25, Essence 2 a point, stir edge 4 |
| Intents | A whole turn declared: one Action, a boss's two, each worth over 0, within the Power the foe has left |
| Break | Poise worn 1 by each stack of a weakness laid, a point a stack when it bursts, 1 by a critical, 1 by a blow of a quarter of Life; Broken for 1 turn at × 1.5 damage taken |
| The command screen | A board of 896 × 820 px: the commands 260 × 54 px each, 8 px apart; a page's cards 528 px wide, three in view; the keyword boxes 300 px wide from 576 px across, in at least 360 px of room; eased after its place at 6 a second, seen through an 8 × 8 grid |
| Battle timings | Blow 0.25 s, mourn 0.5 s, shift 0.25 s; hit-stop at 0.05 speed for 0.06 s on a blow, 0.12 on a critical, 0.16 on a fall; the jolt 0.02, 0.05 and 0.08 |
| Staging an action | Melee: a sprint at 24 m/s taking 0.3 to 0.6 s (longer when that would pass 30 m/s), stopping 1.5 m short (times the target's stature), a run of under 1 m not taken; the blow half-way through the swing; the jump back 0.5 s after it lands, at 28 m/s taking 0.3 to 0.45 s, its arc 15% of the way high (0.5 to 1.5 m). Ranged: loosed half-way through the cast, flying at 24 m/s for 0.25 to 0.75 s, 0.25 s to settle. The bolt a 0.16 m sphere twice as bright as its colour, on an arc 8% of its flight high, a streak 0.12 m wide tapering off over 0.125 s of its flight (3 m at 24 m/s), and 20 sparks bursting |
| Action animations | Lunge 0.75 s, cast 1.0 s, other actions 0.5 s, a step 0.25 s — the placeholder `Avatar.play_mood()` clips |
| Turn pacing | An enemy thinks 0.75 s, 0.75 s between two actions in a turn, 2.0 s after the last one before the turn passes |
| PlayerBody speed / sight | 6 m/s / 24 m, relics fading over 8 m past it |
| Jumping, dashing and sliding | Jumps at 8 m/s (about 1.3 m), steering 0.35 in the air, the others 0.12 s a place behind; dashes at 16 m/s for 0.25 s (about 4 m), once more in the air, no oftener than every 0.5 s, sliding instead on ground falling away steeper than 0.15; runs at 1.5 times the pace (9 m/s); a landing heard from 3 m/s; a slide hisses from −18 dB up to full at 16 m/s and lasts at least 0.5 s once a dash starts it; slides from 1.5 m/s at 1.25 times the pace, turning 1.5 a second, pulled 30 m/s² a unit of grade and slowed 2.5 m/s², up to 16 m/s; climbs past a grade of 0.2 slowing to 0.6, descents to 0.8 |
| Lingering | After the leader has stood 5 s; until they are 9 m off; talked to within 2.5 m; a new pose every 9–18 s, looking up to 1.2 rad either side |
| Wildlife | Kept round the leader every 0.5 s: two flocks 25–50 m off wheeling 6–14 m round 9 m up (bats in the green, gulls over the sands, 1.4 times higher), let go past 120 m; three schools of 4–8 fish 0.4 m long, 8–40 m off where the water is 0.9 m deep, 0.25 m under, scattering within 3.5 m; five frogs 0.22 m long on banks 8–32 m off, croaking every 3–11 s and hopping in within 3.5 m; 160 fireflies in a 52 × 5 × 52 m field over the green |
| Night calls | Every 6–20 s, 16–44 m off and 6 m up: scops owls and tawny owls in the forest, scops owls in the mountains |
| Follower spacing / catch-up | 2 m each / 1.25 × leader speed, a dozen headings weighed, caught up at its slot past 28 m |
| Wading and swimming | Slower the deeper, to 0.55 × at chest deep; swims past 1.45 m (stands again under 1.3 m) at 0.55 × pace, 0.4 m under the surface; the shoulders at least 0.16 m over it |
| The deep sea's guard | Hunts over sea deeper than 17 m; strikes after 4 s; circles from 10 m in to 5 m; sinks away twice as fast |
| A pack | Sees 12 m in a 120° cone; stops 0.75 s on noticing, then runs at 5.5 m/s (the party walks 6); gives up after 3 s unseen or 32 m from home; wanders 8 m round home at 1.5 m/s, resting 1.5–4 s; touches at 1.6 m; figures in a wedge 2 m apart |
| Lying in wait | Boulders 1.4 m across (times stature), sunk a quarter, breathing 2.5% at 1.3 rad/s; rouses within 7 m, shaking 12 cm and rising 0.7 m over 1.25 s |
| The continent / the Tower | Gaea canvas 4608 × 10240 m at 2 m spacing, desert centred on world origin / round, its wall 22 m out, a ground floor of 16 m on a 1.2 m base and ten storeys of 12 m over it (137 m to the roof), 24 columns 2 m thick 25 m out, four doorways 4.8 m wide and 7 m high, stairs 4 m wide at 34° a landing of 15° apart, Floor 1's rooms from 9 m out, the lift's shaft 5 m round and the lift at 6 m/s easing over its last 3 m, its riders round its deck over all but the 60° either side of its doorway 2.6 m out, boarding in through the doorway for at most 6 s |
| Exploration camera | 14° over the horizon, 45° around to start, 10 m back (4 m at the lowest tilt, a quarter longer looking down, a fifth longer mounted), FOV 55°, looking 2.2 m over the leader's feet; turned at 120°/s and tilted at 45°/s on the stick, 0.15° and 0.1° a pixel on the mouse (all times the camera sensitivity, a quarter to double), tilt −25° to 60°; its arm a 0.2 m ball swept from the leader's head (1.6 m over their feet), drawn in against anything solid at once and let out at 2 a second, looking 2.2 m over their feet at full reach and at their head as it comes in, the leader faded only under 0.2 m, never under water by 0.25 m; the trees' circle cut round the leader 4 m wide at their middle (1 m over their feet), clear in its inner half, sparing the last 0.5 m in front of them and anything under 0.25 m over their feet, and every leaf within 2 m of the lens (gone by 4 m), dissolving in clumps three to the metre |
| The night | Sand 0.92 shading to 0.84, ambient (0.6, 0.67, 0.9) at 0.9, exposure 0.4, contrast 1.0, saturation 1.15; the moon (0.82, 0.88, 1.0) at 1.4 and the fill (0.5, 0.52, 0.86) at 0.4; bloom from 0.8 at 0.9 intensity, screen blend over levels 2–6; depth fog from 60 m to 4 km, 0.6 at most, the cameras drawing 16 km and the sea 20 km out; volumetric fog 0.006, forward-scattering 0.4, over 48 m, the moon lighting it at 1.5; twin crescent moons 0.03 rad round, 0.085 rad apart, each less a disc 0.9 of its size shifted 0.3 of it, lit at 6 with nothing behind them, a 0.11 rad halo at 0.1; the night deep (0.075, 0.035, 0.115) to a rim of (0.12, 0.06, 0.17) under a first wash at 0.2, watercolour washes of deep blue, violet and rose with pale blooms over it (the band 0.4 wide at 0.5, a warm core); SMAA, nothing that works over time; a star never narrower than 0.8 of a drawn pixel |
| Wet | Up to 0.2 m over the waterline wading, 2.4 m swimming; dry in 45 s; 42% darker, roughness 0.22 below the line; prints as wet as the foot, drying over 25 s; up to 6 drips a second, 3–7 cm, within 0.35 m |
| The pause muffle | A low-pass to 520 Hz, −5 dB and a 16% echo on the music and the ambience, eased over 0.35 s |
| The placeholder continent | 6657 × 4289 samples at 0.5 m, down to −30 m, north up; every slope on land at most 0.8 (39°), the land beside a trail's bed raised to it first and the water settled after. **Coast**: one smooth union (140 m) of three regions, wandering ±22 m with ±12 m bays and 34 m coves, the sea at −11 m; outside the desert a rocky side save in the coves (where the cove noise is under about −0.2) and within 60–130 m of a river's mouth, capped to the slope, limestone faces every 28 m along it where it falls steeper than 0.55; a beach of a 14 m low beach rising 0.6 m and a high beach no steeper than 0.1, at most 240 m inland; a shelf 3 to 38 m wide easing down to 0.9 m deep, a 12 to 40 m drop-off to 8 m, the seabed 19 m under the sea 45 m further. **Desert**: an ellipse 780 × 640 m round (120, 0); a flat plaza 40 m round the tower easing into the dunes over 60 m; sharp-crested dunes 80 m apart (a 48 m cross-set at 0.35), ±1 m near the tower rising to ±4 m, half again toward the east; five fields of big dunes to 32 m, 200 m apart, and three flats of crescent dunes to 9 m, every dune easing out between 80 and 280 m from the shore; four dry lakes at −0.5 m crusted with salt; seven pools; a river 12 m wide from a spring to the south coast; six clusters of rock meshes, mains 18–33 m in radius and 15–27 m tall, each on a mound of fallen rock. **Mountains**: an ellipse 380 × 330 m round (−950, 0); foothills 24 m rising to massifs of up to 200 m held to about 75; valleys along three trails and their connectors, floors 22 m wide graded at most 0.08 and never above the land, a 3.6 m path down the middle and grass on the floor (life 0.66, earth 0.46, path 0.3), opening into seven basins 60–68 m across (two holding tarns); the walls ramping over 26 m to at most 7 m above the floor, then no steeper than 0.55; crags every 40 m on faces steeper than 0.6, kept 36 m off the paths. **Forest**: an ellipse 430 × 560 m round (−1420, 0); hills to 16 m on a 10 m base, life 0.78; two rivers 10–12 m wide. **Volcano**: an ellipse 360 × 300 m round (−880, 620) blended over 80 m, a cone to 170 m (shape 1.3, held to about 115), gullies ±4.5 m, a crater 70 m round and 28 m deep; lakes 48 m round in the crater and 26 and 22 m on benches at its foot, 1 m under their rims; three flows 8 m wide (3 m at a vent, over 20 m), 1.5 m under the land, eased over 6 steps, levees 1.5 m over 2 m falling back over 3 m; a rocky coast all round; the lava map 1024 m square at 1 m, glow over 30 m, a light every 24 m. **Rivers**: water 1.2 m under the lowest land near the course (0.5 m in the desert), never rising downstream, smoothed 8 times, then settled under every bank within 11.5 m; 1.25 m deep, 0.5 m at the mouth, banks 0.45 m over the water; an outfall easing over 60 m into the sea; a course point every step where the water falls 0.25 m, each at the lowest water up to the next. **Regions** warped 80 m, blended over 35 m |
| The sea | Level −11 m; waves 0.4 m tall offshore every 7 s, breaking past 0.78 of the depth, their timing wandering along the shore over about 50 m; run-up 0.12 m |
| The water's look | Clear, dimming 0.3 / 0.14 / 0.09 a metre (red, green, blue) along the moonlight's path down (0.6 of the depth) and the eye's back up; reflects at least 60% of what the trace finds; the sky at 0.6, its stars at 1.2 out to 90 m and fading by 320 m; caustics at 0.12 down to 1.5 m; foam blotches from 30 cm across down to a few centimetres, bubbles 12 cm; foam dragged 1.6 m up and back; a cross-train of waves at 0.45 rad, 1.31 × as often and half as high; the sand glistens for 1.5 s after a wave drains, stays soaked over about 9 s and keeps a line of foam over about 3.5 s |
| The surf | A crash on anyone 5 cm to 1.6 m deep as a crest arrives: up to 64 drops at up to 3.2 m/s, a 0.7 m ring; heard from a quarter force; on rock rising steeper than 0.6, 1.4 times higher; along the shore a spot every 8 m within 36 m of the camera, three voices, at 0.7 of the force |
| The water's rings | Limbs press at 0.0006 per m/s within 0.3 m of the surface, a plunge at 0.003 per m/s, the hips' wake 0.0002; foam raised 2.5 a press, keeping 0.99 a step |
| The sand's prints | 0.38 × 0.2 m, 5 cm deep with a narrow rim to 1.5 times out, filling in over 12 s, in a 48 m square of 4.7 cm cells; from the ground, 1 to 2 soft puffs (0.34 m, 24% opaque, 1.6 s) at up to 0.35 m/s forward and 0.12 m/s up, and 2 to 5 grains skidding at up to 0.6 m/s |
| The ground's kinds | In the desert: soil in the river's bed and 2.5 m up its banks, give or take 1 m; none by the pools; stones within about 11 m of rock (its mip 4.5), 14 cm and 45 cm cells, at most 30% of cells holding one, gathered in patches about 4 m across; gravel on any dirt, at most 15%. Elsewhere: a path at life 0.18–0.41, earth round 0.46, a green floor from 0.52, beach sand under 0.1, nothing strewn |
| The Tower's grass | Blue, from (0.03, 0.07, 0.2) at the root to (0.32, 0.62, 1.0) at the tip; 160 blades a square metre where the mask is full, 0.38 m tall (±45% by drift) and 4.5 cm wide, growing from 0.12 of the mask to all of it at 0.75; 2 m tiles, 2 segments to 20 m (handing over from 16), half as many of 1 segment and 2 × wider to 42 m, an eighth as many, 3 × wider, from 36 to 100 m; roots in 40% of the light |
| Plants | River weed 0.7 patches a square metre, 8 blades; seagrass 1.1 patches, 10 blades, from 0.45 to 4 m deep; blades of 3 segments to 42 m and of 1 from 36 to 110 m, in 32 m chunks |
| The Tower's growth | 9 channels 35–70 m long, 1.7 m wide at the root, full at the root and half at the tip, forking one step in five up to 4 deep, curling 0.028 rad a metre; sand drifted over about 40% of it in 7 m patches, the rest thinned to 55–100% in 1.6 m ones |
| The grass's bend | A 32 m square of 12.5 cm cells round the leader; feet and knees push within 0.45 m, hips within 0.6 m; springing back over 0.8 s |
| The rock | Blocks 1.1 m (2.5 × taller than wide on the sheer faces), one joint in eight open; grit 4 and 12 cm; rock meshes drawn to 220 m plus their radius, stretched at most 2 ×, sunk to the lowest of 8 points round their foot |
| The scatter | 16 kinds; trees in 64 m cells drawn to 90–110 m at 0.45 of their mesh detail, the rest in 32 m cells to 26–60 m; rosemary 2.6 m apart at 0.22–0.4 of its size to 28 m and tufts 2.4 m apart to 26 m; flowers 0.18–0.32 and maquis 0.55–0.95 of their size; cypresses 0.5–0.68 wide and 2–2.5 times taller, stone pines 0.8–1.05; laid 16 m past their reach on 4 worker threads at once, 2 ms a frame of showing, dithered away over the last fifth of their reach, a late cell fading in over 0.5 s; trunks and boulders solid within 36 m, at most 320; tree shadows from crown blobs (0.36 of the height) with 53% gaps about 1.1 m across; the near cut thinning crowns 2.2 m above the party to a fifth, 5 m nearer the eye than them, only while the view is clouded |
| The land's grass | One field over the mountains and the forest: 128 blades a square metre at 0.5 m (±50%) and 6 cm wide, from life 0.5 to full at 0.64, none above 0.88; blended 0.85; near tiles to 34 m, far to 80 m |
| The regions' sounds | The bed changes past 0.8 (sands), between 0.3 and 0.7 (mountains) and under 0.2 (forest), checked every 0.5 s; footfalls on grass from life 0.55 |
| The ground's detail | Patches of 32 × 32 cells; 0.5 m cells within about 64 m of the eye, doubling with every doubling of distance over 7 levels; the last 30% of each level's reach folding into the next; chosen again every 0.5 m of travel; drawn out to 256 m past the heightmap, with a 24 m margin outside the view |
| The sand's look | Ripples 0.36 m at 0.055 slope, swell 2.8 m at 0.06, grain 5 cm at 0.24 slope, specks 2.5 cm in three sizes swinging the tone 16%, rock from 48° of slope, 12% of 5 cm grains able to glint |
| The brushwork (off) | Sweeps 9 × 2.6 m, bristles 5–11 cm apart, grooves 3.5 mm deep swinging the tone 8%; ripples at 35% under it; light in three values at 0, 0.42 and 1, mixed 20% over the smooth light; the ground map warped 0.9 m |
| A stage on the dunes | Gentle is the footprint within 1.5 m of its mean level and nothing steeper than 35° under it, all of it 0.3 m above the water; the camera at least 1 m up |
| The silhouette cut | Everything inside the pyramid from the camera to the leader: 0.9 m each side, from 0.5 m (the knees) to 2 m over their feet, more than 0.6 m nearer the camera than they are; always on while they walk |
| The ground's hole | Besides the cut: 3.5 m around the line from the eye to the leader's chest (1.2 m up), from 0.5 m above their feet, once the ground hides both chest and head; opens and shuts at 4 a second |
| Vignette | 0.3 toward the corners, from 55% of the way out |
| Battle camera | Wide shot 17 m back (the run-in), FOV 55°; the closing shot 4 to 14 m in front of the winners gathered 2.25 m apart, 1.5 m up, looking 1 m over their feet, 0.3 aside, drifting 0.25 rad over about 4 s; shoulder shot as an action plays 6.5 m back, 2.25 m up, 2.75 m to the right, looking 10 m ahead along the line to the enemies at 1.5 m up; the room shot (`RoomShot`) from 4 m back out to 26 m, 1.75 m to the right and 1.9 m up growing by 0.15 and 0.25 a metre back, looking down 8° to 20° in steps of 2°, turned up to 30° right or 12° left, the command screen's corner 0.45 m right of the ally, 0.6 m ahead and 1.55 m up (or 0.25 m higher), turned 16°, at 1, 0.9 or 0.8 of the screen's pixels, kept under 0.17 of the height (the enemies' plates under 0.15), over 0.86 (the party's cards), 12 px from any enemy, and with no other ally in the shot out to 8 m back; an enemy seen from 12 m beyond the party (16 m least) and 7 m up, aimed 30% back toward them; easing 5 per second; the chase 5 m behind a running ally, 1 m to their right and 2 m up, or 2.5 m behind a bolt and 0.5 m over it, easing 10 per second |
| Battlefield | Two lines 12 m apart, 4 m between neighbouring enemies and 6 m between allies (more for a bigger body); the footprint 20 × 24 m |
| Party spacing | Yield inside 1.6 m, stepping aside at 0.75 × the leader's speed |
| Tower stair | Emerges at z 6, climbs 8 m over 16 (26.6°), the deck 28 × 20 m, the bar lifts at tower level 2 |
| The map sheet | 2048² pixels over a 2200 m square round (−428, 392), turned 45° to the camera; the pause map zooming 1.25× a wheel step up to 12×, a drag starting past 4 px; marks 4–6 px, pins grabbed within 14 px |
| The rim | A band 0.18 of the way in from the silhouette, 0.02 soft, 1.4 times the key light's colour, near-white, from a 0.3 facing toward it; only from directional lights over 2.5 |
| Mannequins | Walk from 0.3 m/s, run from 3.2, the walk carrying 1.4 m/s and the run 4.2 at normal speed, clips blended over 0.2 s; plates steel (0.8, 0.82, 0.86) 45% toward the Character's colour, metallic 0.85, roughness 0.28; joints the colour at 0.3, roughness 0.75; a landing and a jump's take-off at 1.8 times; leaning 0.35 rad into a climb and 0.2 back against a descent from a grade of 0.15 to 0.5; swimming sunk 0.7 m under way, 1.2 treading water, never past the shoulders; the sprint carrying 5.25 m/s (so a run at 9 m/s steps quicker than a walk at 6, which plays the run clip) at normal speed, the dash played at 1.5 times |
| Render scale | The 3D at 1080 lines at High (0.8 of them at Medium, 0.6 at Low), never under 0.3 of the window, FSR 1 below 0.95 |
| After a fight | 2 s respite; a wet spot searched in 4 m steps out to 48 m; a battlefield turned up to 45° off the approach in 11.25° steps |
| Tower raise cost | `level × 32` Sora |
| Experience per level | `100 × (level + 1)` for the next, from level 0, capped at level 20 |
| Gear value | 24 each |
| Party / save slots / ring tiers | 4 / 3 / 5 |
| Title set | The eye 30 m up, the horizon at 0.42 of the screen, the moons at (0.76, 0.17); dunes 3 m high and 26 m apart, crests wandering 9 m over 70 m, sinking into the flat from 200 m to 440 m (further out their crests fall closer than a few pixels and read as stripes) |
| Title lettering | Cinzel Black capitals at 0.105 of screen height, 0.014 of it either side of the horizon, the narrower word spaced out to the width of the wider |
| Title flair | Toward the outer 0.4 of the width; the meld 0.15 of the height deep at the very edge, growing from nothing; the smoke carried outward about 25 px a second at 1080 lines; a meld under 5 px deep left out |

---

## 21. How to add things

**An Action.** A `.tres` on `Ability` (`actions/types/ability.gd`) in `actions/library/` — pick
its `target`, `form`, `cost` (Power), `attribute`, `pose` and `delivery`, then what it does from
the verbs of its header (`harm`, `mend`, `doses`, `grants`, `strikes`, `splash` …); and, when it
has one, its `empowered` form, an `Ability` sub-resource of its own (without one it empowers the
default way). Hang it on a Character's `identity_actions` (four, one of them at 0 Power) or
`gained_actions`, a `WebTrait.grants`, a Nightmare's `actions`, or an article's `effect`.
Targeting, the planner, the menu and its rules text all follow from the data. A genuinely new
kind of action means a new `Action` subclass overriding `targets()` and `resolve()`.

**A Passive.** A `.tres` on `Passive` in `characters/passives/`, its numbers from the class's
groups (§8); hang it on a Character's `identity_passive`, a `WebTrait.passive` or a ring. A Passive
that acts at a moment of the fight overrides a `Rule` hook in a script of its own in
`characters/passives/kinds/`; a new moment needs a hook on `Rule` and a caller in the runner or
the turn cycle. One that keeps a state of its own needs the state on `Entity` **and in
`EntityState`**, as the bodies have (§13).

**A Trait.** A `WebTrait` `.tres` in `characters/web/traits/<principium>/` (or `characters/web/traits/bridges/`), with
its `passive`, the Action it `grants`, the feature it `brings` or `needs`, and its `form_of`; then
its place in its principium's `notables`, `keystones` or `gift` (or `web.tres`'s `bridges`). The
web lays it out; its node key is its slot's, so a save keeps it.

**A Character's own beast, creature or shape.** A `Beast` in `characters/beasts/` (the model, its
`length`, its clips' names in `clips`, the paces its walk and run carry, the bone that carries the
saddle), or a `Shape` or a `Summon`, then that Character's `mount`, `companion`, `shape` or
`summon`. It replaces the gift's placeholder for them alone, and only while a Trait of theirs
brings one. A new placeholder for everyone goes on the gift's Passive instead.

**A Condition.** Only an Identity may bring a new one (§7); its name goes in the rules probe's
`ALLOWED`. A `.tres` in `characters/conditions/`, hung on the action that lays it: its `wear`, and
for one worn at a level its numbers a level. Ageing, display and the planner's valuation are
automatic.

**A companion.** A `.tres` in `characters/roster/` whose `id` matches the file name, with race,
affinities, `base`, Identity Passive and four Actions, its key in `core/library/start.tres` for
the developmental roster, and an `Npc` with it as `record` and the RECRUIT role wherever it should
be met. Saves relink it by `id`.

**The kits from SOURCE.md.** The Identities, their Conditions and Passives, the principia and the
Traits were written by two generators kept outside the project (`kits_gen.py`, then
`traits_gen.py`), which read nothing of the game and write `.tres` files; they are a one-off, and
a change to SOURCE.md is made in the files themselves from now on.

**An NPC.** Its sheet in `characters/npcs/`, then an `Npc` (`world/npc.tscn`) with it as `record`
and a role — a merchant with its `stock` — in the world's `Actors` or the Tower's `Keepers`. The
world hosts whatever `Npc` stands in either.

**A foe.** A `Nightmare` in `characters/nightmares/` with a `Tactics` brain, an `Encounter` in
`world/library/` listing it, then an `EnemyGroup` (`world/enemy_group.tscn`) in `overworld.tscn` with
a unique `key` and that encounter, at a home where a battlefield fits from every side (the terrain
probe checks), with `Marker3D` children named `Waypoint1…` for a patrol.

**A relic.** An article `.tres` in `items/library/`, then a `Pickup` node in `overworld.tscn` with a
unique `key` pointing at it.

**A floor.** A `.tres` in `world/tower/library/`, then its key in `GameState.ROOMS`.

**A tower station.** An instance of `world/tower/tower_station.tscn` under the Tower's `Stations`,
a new `TowerStation.Kind`, and a branch in `Overworld._on_station()` that opens its panel, a
`PanelContainer` scene under the world's `Overlay` with `open(save_data)` and a `closed` signal
(wired to `_shut()` in `Overworld._wire_tower()`).

**A pause page.** A scene whose root extends `MenuTab` with a `key`, a `title` and a
`refresh(save_data)` override, instanced under `Root/Frame/Pages` in `pause.tscn`. The strip and cycling
pick it up.

---

## 22. Verification

```bash
GODOT="/Users/grupotaak/Downloads/Jogos/Godot.app/Contents/MacOS/Godot"
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --fixed-fps 60 --quit-after 600
bash .claude/skills/godot-developer/scripts/audit.sh
python3 .claude/skills/godot-developer/scripts/lint.py --godot "$GODOT"
```

**The game graphs itself in the debugger.** Run from the editor, Debugger > Monitors shows a
Game category beside the engine's (`DevMonitors`, `core/dev_monitors.gd`, debug builds only): the
world's walkers, the grass tiles drawn in all rings, the scattered instances laid, the scatter's
cells still waiting or being worked out, and how long the last battle-site search took
(`game/walkers`, `grass_tiles`, `scatter_instances`, `scatter_waiting`, `site_search_ms`), and in a fight how long the last foe took to plan (`game/plan_ms`,
`Tactics.last_plan_ms`). Each system registers its own in `_ready()` and takes them back in
`_exit_tree()`, so none outlives what it reads.

**GDScript warnings are kept at zero.** `lint.py` starts a headless editor on a scratch copy of the
project, opens every script through the editor's language server and prints what the editor would
show in yellow or red — the project's own warning settings apply, which include
`untyped_declaration` and `inferred_declaration`, so the engine itself flags a declaration without
an explicit type as it is typed. Shadowing a member or a built-in (`ease`, `basis`, `owner`,
`size`) takes another name; an integer division meant to drop the remainder says so with
`@warning_ignore("integer_division")` on its statement, or halves with `floori(x * 0.5)`. A warning
left standing hides the next one, which is why the count is zero rather than low. It takes about 45 s,
most of it the editor starting.

**The audit runs six checks**, all of them mechanical: no inferred assignment (`:=`), no line past
column 99, banners exactly 99 characters, every `-> void` ending on `pass` with no name over five
underscore-separated words, **a brief comment line directly above every `func`**, and **every
`parent="…"` in a `.tscn` naming a node that scene declares**. The last two were added in the
renaming pass: the comment check once every function had one, and the parent check after a rename
left three state nodes under a parent that no longer existed — Godot rebuilt the missing branch in
silence, and only a probe caught it.

**The suite is committed**: eleven probes in `tests/probes/`, run with `tests/run.sh` (all of
them, or the ones named). The runner runs each probe headless with `--fixed-fps 60` under a
watchdog that stops one still running after `PROBE_SECONDS` (300) of wall time — never a frame
count, since headless frames spin at about 5 µs each while a scene loads on its thread, and a
probe waiting on a scene change waits on `SceneManager.busy()` with a wall-time cap for the same
reason — and reports each probe's checks and any script errors. It passes 1,136 checks today.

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
as large as it can. The rework replaced the battle's probes (core,
field, checks, classes, gear, kits, combat, items, levels, sheet, menus) with the ones below.

- **rules** — SOURCE.md's rules through the real pipeline: a burst of each element doing what
  its Condition says, on the burster for a boon and the target for a harm, a Fire burst leaving
  Blaze 4; a burst a reaction sets off earning nothing; Defend restoring a barrier and a Power; an
  item free; Power never refilling on its own, and Fracture taking it; a Nightmare declaring one
  Action and a boss two; and **every Identity's kit doing what it says**, an Action or a Passive
  each at least, from Gloam's Night to Berlewyg against an intent naming Aeron, Drych's mirror,
  Hymn's double mend, Dance, Hold the Line's answer, Toll, the parry and its riposte, the Crow,
  Coiled, Still Water, Unbroken Oath, the Bond and Doom, Long Echo, Harpooned and Breaker, High
  Tide, Glamour and Misdirect; no Condition on disk but the ten, Broken and the Identities' own;
  every outcome of every action of every unit, plain and empowered, asked for without changing
  anything.
- **combat** — every foe declaring, the words over it and its name beside the name on the card of
  its mark, holding to it, and the numbers shown only with Foresight; planning inside a frame;
  **an action acted out as it is delivered** (a melee one running Aeron up to the Husk with the
  camera right behind, a ranged one loosing a bolt the camera follows); Break worn by a weakness
  laid, a burst of it and a heavy blow, the lost turn and half again, the poise back and the first
  place next round; a fall leaving the scar rolled for it, a fourth costing a companion, the
  Dreamer's fourth sending them home; and an autoplayed fight reaching a result, **no turn taking
  more than its Action and a follow-up**, the foes mostly doing what they said.
- **kits** — every Character a template with an Identity: two affinities, starting attributes
  totalling twelve, a Passive and four Actions, exactly one of them free; every Action with rules
  text in whole sentences, its empowered form's too; every Action of every Identity, plain and
  empowered, doing something through the real pipeline; the races and their principia; the
  Dreamer's.
- **items** — only what does something in a fight offered, foes never in the bag; a potion given
  to any of the party for nothing and spent, an elixir, a grenade on every enemy with Fire; a ring
  worn and multiplied by its tier, five at most and a sixth refused.
- **levels** — a journey at level 0, experience buying party levels owed by everyone at once,
  marching or not, and never past 20, two Trait points a level and forty by it; **the web**: its
  node count, every node reachable from the Dream, Creation at the top and every principium across
  from its duality, the template's distances (first notable, gift, keystone), a Leshy starting at
  Creation's entry with its two attributes free, a node out of reach refused, two nodes for a
  level's two points and none for a third, the Dreamer starting at the Dream, Summon bringing its
  Action and the creature while Brood and Titan exclude each other, a creature's Trait working only
  with the gift, the Tonic of Rebirth giving every point back; the fundamentals of a levelled sheet,
  half of what a fight cost coming back, a Rest making all four pools whole; and a save keeping the
  level, the nodes and the pools, the Dreamer's spread and Identity, and a version-11 Character
  carried forward.
- **sheet** — every resource and scene loading; every attribute on the roster at least 1, one
  sheet derived by hand, Life growing by Strength a level, the template untouched; a Dreamer from
  the new-game page and a ring's vigour; a journey round-tripping (level, the pools lost, the nodes
  taken, a ring's tier); a save of the game's own version readable, one from before carried up
  (10 to 11 to 12), one from after refused and listed as unreadable; a save keeping its backup and
  leaving no temporary file, a torn slot read from that backup by the loader and the slot list
  alike, and a delete taking both; the stored enums keeping their numbers; a new journey starting
  with all twenty and the Dreamer; a journey's line in the player's language.
- **menus** — pause opening the overlay, the pages listed down the left with Party in focus, the
  party in the middle of the right under its name and level with its Sora at its foot, the
  world's air moving on beneath it (the tide moving)
  with the party held and out of any pack's reach; a page opening whole and only then pausing,
  back returning to the overlay on its page and unpausing, and closing letting the party walk
  again; the music playing on behind a page muffled and clearing when it closes; a button
  anywhere sounding when pressed, one that names its own sound playing that, and what a press did
  sounding in place of the common press; the Map's pins set, kept, saved and lifted, the wheel zooming round the pointer,
  a drag sliding the map without setting a pin while a click still sets one, and the whole map
  back at one button; the
  Party page's rows, two races to a row, the marchers in colour and the rest in greys,
  its sheet opening on its race and Identity cards face up with the keys left on the
  portraits, a move to another portrait showing their sheet, a press crossing into it on its first
  card, which turns over to where the race starts on the web, Q back to the portraits with the page
  still open, the sheet listing Passives, Actions and Traits, the cognomen right under the name and
  as wide, the deck's key at the foot of the panel, every one of the 21 constellations standing where
  it is seen in its bearer's colour, and every rule as wide as what stands under it;
  an open page carrying its name and no row of pages; the Inventory's six pockets, the item shown
  on its horizon clear of its picture with its tags under it and its tier and worth as figures, its reel
  starting on the Dreamer with the party first, the one either side beside its key, Z and C
  turning it and Page Down the pockets, a ring put on beside the one worn and listed as worn, five
  ring slots under the model, a worn one's slot taking it off, E on a button whose row is rebuilt
  keeping the focus in the page, a potion outside battle, and a Tonic of Rebirth drunk through its
  respec; the Journal's line and its standing as figures; the System pockets and the settings
  panel, the save browser naming the journey as the overlay does with the chart in the page's
  corner (none over the Map), the Accessibility page's two sections on hairlines and no two of its
  parts sharing a name; then
  the battle HUD — the menu up on an ally's turn on its first page of three, **every battle action
  bound on a keyboard and a controller both**, four entries one under another each with its key,
  on a screen standing just right of them, framed clear of every enemy's body, plate and intent as
  the camera really sees it, close over their shoulder with no other ally in the shot, a click
  carried through the screen's plane taking a card up while nothing holds the keyboard focus and
  down letting it go, the turn order led by the actor's portrait larger and on the sand, the round,
  four portrait cards with the acting ally's leading at the right edge on the sand and their four
  pools a line each with what is left of the whole, the marks over the cards and under where the
  command screen may reach, the target keys
  watching another ally and back, every enemy's plate and intent, right turning to the Items (no
  Empower) with the page still clear of the enemies, round to the Actions and back, the cards' costs and words, the keywords of the card looked at explained as far as
  their room holds and down looking at the next, Empower turning the cards into their empowered
  forms priced in Essence and back, a slot's key taking its card up aimed at an enemy while the
  whole menu steps aside leaving only the aim and its keys, the actor readying it in its pose, the
  camera drawn in behind the shoulder with the aim in the middle, the target keys walking it to
  the next, marked on the chest and faced, the camera swinging with it, down letting it go back on
  its page, a card taken with Empower on aimed empowered, another slot's key taking that one up
  instead and the same key again committing it with the turn going on, a plate clicked committing
  an action held, every key renamed for the device last touched (Square on a controller, 1 on the
  keyboard), a pull of L2 turning Empower on once and a push of the stick turning the page once
  however many values they report, a turn with nothing left to spend waiting with its cards
  barred, the Items page listing the bag four at a time and scrolling to the rest, and a pull of R2
  ending the turn once.
- **folk** — the title before a set of its own with nothing standing in it, dunes near the eye
  and the sand flat from their end to a horizon at its share of the screen, the moons' light kept
  to the sky and the key light to the scene with no shadow cast, drawn at the screen's own lines
  and the finest smoothing while the player's own options stay as they chose; "BLACK SKIES" and
  "WHITE SANDS" in capitals, as far from the horizon as each other and one width, the moons in
  the upper right, the menu one centred choice under the other, the flair given the very row the sand is
  drawn to, its smoke flowing on the title's own clock and holding while the interface is held
  still; the dunes counted evenly near the eye and wider and wider beyond, never folding back,
  each still seen over its share of the eye's height, painted only where the raised have sunk
  and not at the horizon, the ground handing the sand's shader what it needs; the horizon
  falling between two rows of pixels at four window sizes and the flair given that very row;
  the chart's circles standing in the set round the moons and facing the eye, the first
  through the four tips as the sky draws them and the second whole on the screen, in the sky's
  ink weakened for linear light, with nothing drawn on the sand; the menu built anew keeping the keeper of its focus, which gives a lost focus back, and every
  choice at rest with a glow behind its words in the sand's own light, the one in focus without;
  the constellation cast and held back until a button is pressed, the sky itself holding a
  star where each of its stars but the first will stand, then one star falling to
  where the Dreamer's own star stands (the authored Dreamer's with no save), the constellation
  held back until it lands and unravelling from it, its stars turning in as the line reaches
  them and all standing still in the end (on a page too, and at once while the interface is
  held still), whole and with nothing falling when the menu
  is opened again or the interface is held still; that constellation clear of the words and of
  the moons, cast and coloured as the Party page shows it for the Dreamer Continue would bring
  back, centred across the screen, and turned so their own star is the one furthest left; its
  new game opening on the name Hero, every point spread and ready to begin, asking two bodies,
  the four attributes with the eight points to spread and three difficulties, the Dreamer they
  make shown beside them with the Dreamer's constellation, the one sign whatever they are named;
  only a press choosing a body or a difficulty, the keys walking and describing without changing
  anything (real key presses: the turning key a letter in the name field), a point taken out
  leaving it unready until it is put back, left and right spreading them, a long name and a long
  account keeping to their room, the spread sticking,
  the Dreamer starting with every companion on the roster and Aeron, Gwendolyn and Sharona marching,
  two potions, the roster, the party, name and portrait round-tripping, and every sound key
  loaded and crossfading.
- **terrain** — the heightmap reading 4097 samples a side half a metre apart, a seabed well under
  the sea and rock well above the tower's floor, built in a blink; the regions (the tower in the
  white desert, a basin in the mountains, a spot in the forest); every path inland of the waters
  walkable, none of its cells steeper than 26°, so no wall or step cuts one off; the heights the game reads
  matching the ground walkers stand on, a flat plaza, and a rim deep under the sea; the knee-deep
  line ringing the continent in every direction, well away from the tower, with no wall on it; the
  tower on dry land and the open sea deep; the shore field measuring from the waterline and handed
  to the sea; nine pools, none round, every pool's water closing inside its edge and none beyond it,
  the oasis waded into and swum across; every river running downhill inside its banks, wadeable
  everywhere and head and shoulders deep in its middle, and no fight staged across it; walkers
  pressing the water with their limbs, far more walking than standing, and nothing on land; wading
  sounding like water, the waves running through their cycle, and a wave crashing on the leader in
  the surf about once a wave but never on dry sand; no rock found on a beach, rock found along the
  rocky coast and at a cliff cut into the heights at the waterline, and the waves crashing
  on it; weed on the river's bed
  under its water and seagrass on the shelf between its depths, thousands of each, every patch
  standing on the ground; the Tower's grass the only grass in the desert, on bare sand and never on
  rock or in the water, drawn round the camera; the grass along the Tower's channels, half buried
  by sand; soil only in the river's bed and on its banks; a painted dab raising its layer round
  its spot and nowhere else and erasing lowering it, a ray from the eye meeting the ground where
  it should, and the land's green grass never growing in the desert, painted or not, while it
  covers the mountains' valleys; the
  grass's bend stamped by the leader's
  limbs; the rock meshes standing where the layout says, solid and sunk with no edge floating,
  every one solid inside so nobody walks into one, and wearing the rock the ground's material was
  tuned to; the scatter round the forest — pines, holm
  oaks, olives, rosemary, maquis and roots — laid at once in under a second, a cell laid on a
  worker thread standing exactly as one laid on the main thread, the cells ahead streaming in as the
  leader walks on (the same ones laying at once would lay), each fading in and only those within
  reach drawn, the trunks round the leader
  solid, nothing but boulders strewn over the white desert, and white boulders round the
  mountains' rock and the desert's violet ones only in the desert; the ground map reaching the
  sand's shader; a foot on a slip face setting the sand sliding while one on the flat does not; the sands sounding like sand, the mountains' trails like stone and the
  forest like grass, each region with its own ambience; the ground drawn in a few dozen
  patches of shrinking detail; a physics-interpolated camera set high over the continent the moment
  it takes over finding all four quarters of it drawn; every prop, pack and marker standing on the
  sand, and every foe of every pack; the leader crossing the hilliest stretch of dunes
  on their feet and hearing sand, a rock mesh refusing them at its foot, the followers on the
  dunes too; every pack's home taking a dry, gentle battlefield from each of eight directions within
  an eighth of a turn of the approach; the search finding gentler ground near rough ground, and dry
  sand near the water's edge (timed); the ground never seen through; the flat sand
  a battle stands on alone.
- **world** — the Eye following at its bearing and keeping the leader centred, movement along the
  screen's right and up with the body turning to face it, the party of four mustering on the ground
  behind the leader in a diamond and staying there, never inside itself, a marcher stepping out of
  the leader's way, everyone facing the way they walk, the shared framing, the mannequins walking
  and idling while the Nightmares wear the same mannequin drawn in black, a pack that has noticed
  the party running at them on its legs rather than gliding in the pose it noticed them with,
  everyone in a fight facing their enemies from the moment it starts, the
  camera turning on the right stick with walking turning with it, and tilting
  within its limits, the camera sensitivity doubling the turn at 2 and held to its most, the
  trees' circle fed this frame's camera on every frame of a turn and 4 m round, the camera
  coming in on its arm in front of the tower that would hide the leader (never fading it) and
  letting the arm out slowly once clear, the arm passing the trees, wading and swimming, a swimmer treading water with the
  shoulders over the surface and a companion swimming never lingering, relics gathered once; no NPC standing in
  the sands, and a recruit set down there joining through a talk and not placed again; a pack
  wandering round its home, blind behind it, noticing the party in front, stopping and running at
  them, and touching them to start the fight in place with the pack's ambush — hosted, its camera
  pushed in from the Eye, the walkers and the pack hidden and the sands still, turned to the way the
  party came, nothing solid on the battlefield, the ground left as it is, everyone walking on from
  where they stood to stand in their seats on the ground, the party a line across the field on
  the screen's left, a sunk camera lifted clear — won and walked away from (the pack gone, the
  leader where he fought, on sand, the parade re-formed, experience gained); a second pack walked up
  on from behind and ambushed by the party, lost, the party home and scarred, the pack still there;
  the party jumping about 1.3 m and the landing heard, a dash on the ground and one in mid-air,
  running half again as fast with the dash held, sprinting, and a dash down a slope sliding faster
  than walking, hissing and laying no footfalls; prints in the sand and none in water; wading soaking the body past the waterline, wet prints and
  drips carried onto the sand, and the body drying; the followers round a rock formation; golems lying in wait
  in the mountains' basins as rocks, their bodies hidden and nowhere on the map, breathing, rising
  as the party comes near, standing and running them down, and lying down again once sent home;
  the bodies in the world — a Mounted rider in the party riding and nobody else, a beast with the
  party and nobody in the trail, keeping beside its owner on the ground, a rider who leads riding
  a quarter faster, coming round like a horse and not on the spot, never dashing,
  jumping higher, down and up at the feature key and staying down when the trail forms again,
  swimming at a swimmer's pace, a creature following behind the people in its own colour, one
  with a shape taking it at the feature key and outrunning their own pace, and none of it without
  the Trait;
  and the deep sea's guard striking a swimmer and the party coming round in the shallows.
- **tower** — the Tower standing in the world with no scene ever changing: a new run starting
  inside it by its door on its stone floor, nobody riding but the Hunter's animal with them, every other
  companion standing about it on solid floor, in circles on seven floors, each on its own
  circle's floor and nobody on another's post, the twins side by side; the muster station's prompt and the whole roster in
  the PartyPanel, the party cap and the locked leader, a stood-down marcher waiting in the tower in
  their colours; a talk with the Dreamer on the left and the guest on the right; the Healer on
  Floor 1 offering her talk, then her service, taking a scar; raising the tower for Sora;
  resting healing and offering no save of its own; the lift ridden from its deck to the floor picked
  on its panel, every gate shutting and the one there opening, the camera's arm steady through
  the ride, the party (the Hunter's animal too) stood round the leader up there, and called by the
  lever beside the shaft's doorway; Floor 1 the
  keepers' alone, the Smith, the Merchant and the Healer each in a room of their own, the
  mirror in the Healer's,
  saying nothing happens, the Merchant's shop and the Smith's raise; the ground floor's flight
  walked up round the wall to Floor 1, the camera never leaving the walls; and out through the
  south doorway, the party as it is outside and the journey saved on its own.

Traps this project has already hit are listed in the `godot-developer` skill's
`.claude/skills/godot-developer/references/godot-traps.md`; the ones that bit here were nested enums shadowed by global classes
(an old `Beat` enum on the job, and a `Team` enum on the old battle areas), `%Name` without `unique_name_in_owner`, a node painted in `_ready()` before
it had its data, and the headless display server refusing physical keycode lookups.

---

## 23. Where things live

The tree is grouped **by layer**, and a folder's general script sits at its root
(`characters/entity.gd`, `items/article.gd`) with subfolders holding families of peers.

```
core/        game_state.gd  save_manager.gd  save_data.gd  scene_manager.gd/.tscn
             settings.gd  graphics.gd  audio_manager.gd  state.gd  state_machine.gd
             physics_layers.gd  ground_ray.gd  space_query.gd  atomic_file.gd  user_data.gd
             dev_monitors.gd
             library/     start.tres (the starting run: the Dreamer and all twenty, the four
                          who march first)
actions/     action.gd  order.gd  outcome.gd
             records/     hit  pool_change  element_change  condition_change  reward
                          state_change (.gd)
             types/       ability.gd (every authored action)  echo.gd (one that repeats another)
                          use.gd (the Item)  defend.gd (Defend)
             library/     use.tres  defend.tres
                          characters/  <id>_<action>.tres, four an Identity (the Dreamer's and
                                       the twenty's), and the web gifts' Actions
                          nightmares/  <nightmare>_<action>.tres
                          items/       grenade_blast  moon_glow (.tres, what items do)
                          companions/  bite.tres (what a beast bites with)
                          summons/     brood_bite.tres (a brood's light hit)
battle/      battle.gd/.tscn  formation.gd  turn_cycle.gd  action_runner.gd  action_job.gd
             battle_camera.gd  room_shot.gd  projectile.gd  intent.gd  encounter.gd
             battle_request.gd  battle_result.gd
             controller/  player_controller.gd + states/ idle  chosen  aiming  busy
             phases/      opening  round  turn  player  enemy  close  finish
             objectives/  objective.gd  eliminate.gd  wipe.gd
             elements/    element.gd  element_dose.gd  element_brew.gd  element_burst.gd
                          earth water fire air bolt poison bramble blood dark light (.tres)
             tactics/     tactics.gd  brute  stalker  caster  warden  skirmisher  mender (.tres)
characters/  entity.gd/.tscn  entity_state.gd  entity_view.gd  avatar.gd/.tscn  lean_modifier.gd
             gaze_modifier.gd  ride_modifier.gd  rim.tres  wet.tres  character.gd  nightmare.gd
             creature.gd (the body of a Beast)  summon.gd (a creature or a decoy)
             character_progress.gd (what a save keeps of a Character)
             attributes.gd  stats.gd  vitals.gd  scar.gd
             rules/       rule.gd (the shared passive interface)
             beasts/      beast.gd  shape.gd  horse  lion  stag  stag_shape (.tres, the
                          placeholder mount, companion and shape)
             summons/     familiar.tres  decoy.tres (the placeholder creature and decoy)
             races/       race.gd  dreamer  human  faerie  daemon  leshy  dragon  colossus
                          revenant  wyrm  triton  celestial (.tres)
             web/         trait_web.gd  principium.gd  web_node.gd  web_trait.gd  web.tres
                          principia/  <the ten>.tres
                          traits/     <principium>/<trait>.tres, bridges/<trait>.tres
             roster/      dreamer  <the twenty> (.tres)
             npcs/        healer  smith  merchant (.tres)
             nightmares/  wisp  husk  wraith  behemoth  leviathan  golem (.tres)
             conditions/  condition.gd  condition_dose.gd + the bursts' fracture  confluence
                          blaze  ether  spark  miasma  entanglement  vampirism  night  dawn,
                          broken, and the Identities' own (§7) (.tres), and nothing else
             passives/    passive.gd  precision might_ring vigor_ring hourglass_ring (the
                          rings') (.tres)
                          identity/  <id>.tres (every Identity Passive)
                          kinds/     <kind>_passive.gd (Passives with a rule of their own)
items/       article.gd  consumable.gd  general.gd  mystic.gd  key_item.gd  ring.gd  item.gd
             inventory.gd
             library/     life/power/essence _potion, strength_elixir, rebirth_tonic, grenade,
                          moon_shard, sealed_letter, ring_of_might, ring_of_vigor,
                          hourglass_ring (.tres)
world/       exploration_area.gd  overworld.gd/.tscn  battle_site.gd  night.tscn  game_environment.gd
             camera_framing.gd  framing.tres (every exploration camera's framing)
             world_camera.gd  walker.gd
             player_body.gd/.tscn  follower.gd/.tscn  follower_group.gd
             companion.gd (a Hunter's animal, beside its keeper)
             enemy_group.gd/.tscn  npc.gd/.tscn  npc_host.gd  pickup.gd/.tscn
             deep_sea_guard.gd/.tscn (the Leviathan's lurking shape and strike)
             night_calls.gd (the owls round the party)
             wildlife/    wildlife.gd  critter.gd  flock.gd  school.gd  frog.gd
             terrain/     terrain.gd/.tscn  sand.tres  water_body.gd  sea.tscn  pool.tscn
                          river.gd/.tscn  river.tres  river_north.tres  river_west.tres
                          (the courses)  water.tres
                          scrolling_field.gd  water_ripples.gd  sand_marks.gd/.tscn
                          surf.gd/.tscn  shader_noise.gd  vegetation.gd  grass_bend.gd
                          flora.gd  flora/ (grass, woods_grass, tower_grass, river_weed,
                          seagrass .tres)
                          ground_brush.gd (the painter's brush)
                          grass_field.gd  branch_pattern.gd  branching_growth.gd
                          outcrops.gd  outcrop_layout.gd  outcrops.tres (the rock meshes)
                          scatter.gd  scatter_kind.gd  scatter_placer.gd  scatter_cell.gd
                          terrain_snapshot.gd  prop_mesh.gd
                          scatter/ (the 16 kinds strewn over the land, .tres)
                          ground.png (the ground map)
                          height.exr (the placeholder continent)
                          placeholder_world.gd (the script that writes it)
             library/     wisps  husks  wraiths  warband  golems  leviathan (.tres, the
                          encounters)
             tower/       tower.gd/.tscn  tower_building.gd  tower_lift.gd
                          tower_station.gd/.tscn  tower_gathering.gd  resident.gd/.tscn
                          tower_floor.gd
                          library/  second.tres  third.tres  fourth.tres
interface/   skin_maker.gd  skin.tres  sand.tres  palette.gd  widgets.gd  focus_keeper.gd
             silhouette.gdshader
             widgets/ (Pips, PoolLine, Badge, MarkLine, PromptButton, KeyCap, Hairline,
                      ProgressLine, SkyChart, SideLabel, FitLine, TwinMoons, SectionHead,
                      FallingStar, WordGlow, Headline, CharacterProfile, RulesText)  marks/ (the theme's SVG
                      shapes)
             battle/      hud.gd/.tscn  turn_strip.gd  command_screen.gd  menu_entry.gd
                          action_card.gd  party_cards.gd  glossary.gd  target_mark.gd
             world/       hud.gd/.tscn  map.gd  map_mark.gd
             screens/     title.gd/.tscn  title_stage.gd/.tscn (the set the title stands
                          before)  title_sand.gdshader  title_chart.gdshader
                          horizon_flair.gdshader  result.gd/.tscn
             panels/      page_frame (the page every panel of the Tower stands in)  party
                          tower  rest  lift  service  new_game (the new-game page)
                          (.gd/.tscn)
             pause/       pause.gd/.tscn  menu_tab.gd  tab_strip.gd  settings_window.gd/.tscn
                          tabs/  sheet (the Party page)  inventory  journal  map  system (.gd/.tscn)
                                 flip_card.gd (the Party page's cards)
             settings/    page.gd  sound  looks  keys  language (.gd/.tscn) — shared by System
                          and the title's settings window
             dialogue/    conversation.gd/.tscn  bust.gd/.tscn
dialogue/    line.gd  dialogue.gd
             library/     greeting.tres  banter_road.tres  banter_rest.tres (placeholders)
addons/      ground_painter/  plugin.cfg  ground_painter.gd (the editor's ground painter)
assets/      fonts/       Spectral (Regular, SemiBold, Italic)  Zilla Slab (Bold, Medium)
                          Cinzel (variable)  Cinzel-Black.otf
             audio/       the CC0 placeholder stings, tracks and beds, and the moves'
                          sounds made here + SOURCE.md
             shaders/     spark  lurking_shadow  night  night_sky  sand  water  water_stars
                          rim  wet  vignette  grass  meadow  rock  foliage  shadow_proxy  flap
                          grayscale (.gdshader)
                          noise  wind  swash  water  night_sky  rock  blade  paint  dressing  sight
                          (.gdshaderinc, shared)
                          ripples  sand_marks  grass_bend (.glsl, the scrolling fields)
             models/      mixamo/  xbot.glb  mixamo_bones.tres  SOURCE.md  moves/ (shared clips)
                          moves/  universal_animation_library(_2).glb  rigify_bones.tres
                                  unreal_bones.tres  SOURCE.md (Quaternius's clips)
                          wildlife/  fish_a/b/c.glb  frog.glb  SOURCE.md
                          beasts/  horse.glb  wolf.glb  stag.glb  SOURCE.md (Quaternius's
                          animals: the placeholder mount, companion and shape)
                          nature/  kit/ (Quaternius trees and plants)  scans/ (Poly Haven rock
                          and wood scans)  SOURCE.md (every file's origin and licence)
             textures/    limestone/    marble_cliff_04 (_diff, _nor_gl .jpg)  SOURCE.md
                          portraits/    the companions who have art, player_male
                                        player_female (_portrait.png)
                          placeholder/  face_ally.png  face_husk.png  face_wraith.png
                                        world_map.png (the aerial sheet, painted by
                                        placeholder_world.gd)
documents/   SOURCE.md (the design, Roberto's)  ARCHITECTURE.md  ROADMAP.md
             TERRAIN.md (the heightmap guide)  .gdignore (kept out of the game's resources)
             references/  Class Cards (PT BR).pdf and books on game architecture
tests/       run.sh  probes/  (the committed probe suite, §22)  look.sh  looks/  hook.gd (the
             TestHook autoload, which adds a run's script)  doccheck.py  strings.py
locale/      messages.pot (the string table, §17b)
```

---

## 24. Reading the code itself

There is no script index here any more. Every function in the project carries a brief comment line
directly above it (the house style, enforced by `audit.sh`), so what a script does is written beside
the script and cannot drift from it. §23 says where each file lives; the file says what it does.

What stays in this document is what no single function can say: the shape of the layers, the
contracts between them, the decisions and why they were made, the flows that cross several files,
the authored numbers, and the traps. **If a paragraph here only restates one function, it belongs
above that function instead.**

Check it with `python3 tests/doccheck.py`, which reports every path, class, member and call this
document names that the codebase no longer backs.
