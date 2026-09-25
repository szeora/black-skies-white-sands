# Black Skies White Sands — Architecture

The map of the game: every layer, every system, and the contracts between them. Read `CLAUDE.md` for
how we work and the `godot-developer` skill for the house style; this document describes what exists.

**What belongs here, and what does not.** Every function in the project carries a brief comment line
directly above it, so what one function does is written beside it and cannot drift. This document is
for what no single function can say: the shape of the layers, the contracts between them, the
decisions and why, the flows that cross several files, the authored numbers, and the traps. A
paragraph that only restates one function belongs above that function instead. `python3
tests/doccheck.py` reports anything here the codebase no longer backs.

Godot 4.7.2, GDScript only. The world, the tower and the battle are 3D (Forward+), measured in
metres; every interface is a 2D `CanvasLayer` over them, stretch mode `canvas_items` at a 1920×1080
reference.

---

## 1. The game

A fantasy RPG on a white-sand desert under a black sky.

- **Overworld.** The player walks their Character across a 3D desert seen from a fixed, angled
  camera in the manner of Hades, three companions trailing behind, gathering gear the sands have
  uncovered and facing the packs that stand their ground in it.
- **Battle.** Coming within a pack's reach starts a turn-based fight right there, on a stage of
  **areas** laid on the sand where the pack stands, turned to the way the party came —
  each side's Vanguard and Rearguard, plus an upper and a lower Flank on each side. Every unit acts once per
  round in initiative order (Dexterity), spending Energy on actions and Power on spells, and every
  hit is cut by the target's Guard. What burns in an area burns friend and foe alike.
- **Tower.** A 3D hall behind a fade. Sora won in battle raises the tower. Resting there advances
  the day, mends wounds and rolls an omen that may bring a new Character to the roster. The party is
  chosen here.

Everything drawn is a placeholder — Mixamo mannequins and capsules (`Avatar`, §18), boxes,
cylinders and a generated island (§15a) — except the character portraits, the night sky and the
title lettering. Every name and number is a placeholder
too, except the four Characters the game starts with.

---

## 2. The shape of it

```
  core        GameState · SaveManager · SceneManager · AudioManager · Settings · PauseMenu
              SaveData (the save) · State/StateMachine
      |
  interface   Title ──▶ Overworld (a Battle is staged inside it, then struck) ⇄ Tower
      |
  world       Terrain · PlayerBody · FollowerGroup/Follower · EnemyGroup · Pickup
  world/tower TowerStation · Resident · TowerGrid · DailyEvent, in a 3D hall
      |
  battle      Battle: Formation of BattleAreas · TurnCycle · PlayerController
              ActionRunner · BattleCamera · Hazard · Encounter · BattleRequest/BattleResult
      |
  characters  Entity (an Avatar body) · Character · Nightmare · Race · Vocation · Archetype · Trait
      |
  items       Article · Item · Inventory
      |
  actions     Action ──▶ Order ──▶ Outcome
```

**The dependency rule**: each layer knows only the layers below it. `battle/` never reaches into a
save; a `BattleRequest` goes in and a `BattleResult` comes out. `world/` knows `core/` and the
autoloads; the world hosts a battle through four public pieces — `hosted`, `FOOTPRINT`, `STAGE`
and the `dismissed` signal — and never touches its internals.

**Every scene runs standalone.** `battle.tscn` fights its exported `allies` against its exported
`foes`; `overworld.tscn` and `tower.tscn` call `GameState.start_run(GameState.new_run())` when no run
exists. A battle run alone adds `world/night.tscn` (sky and moon) and a flat `Terrain`
(`world/terrain/terrain.tscn` with no heightmap) itself; a hosted one borrows the world's. This is
how everything is tested, and it is worth keeping.

**The loop.** Title → who you are → World → walk up to a pack → the fight, on its spot → ResultScreen → back
to walking (or home, after a defeat) → tower door → Tower (party, upgrades, rest) → World. The pause
menu sits over all of it.

---

## 3. The decisions everything is built to

| Decision | Choice |
| --- | --- |
| Exploration view | A fixed, angled follow camera in the manner of Hades — 50° down, 45° around, 44 m back through a narrow 26° lens so bodies stand upright — with screen-relative movement and no camera input |
| Battle view | The camera is always tied to a character: over the acting ally's shoulder, or in front of the acting enemy from the party's side, far enough back to keep the party in frame. It never pulls up for a map view; targets are chosen from a list and the mini-map |
| Difficulty | Dawn, Twilight or Dusk, chosen at New Game (§14) |
| Commands | A two-level menu on the left, the Pokémon way: Move · Attack · Action · Spell · Item · Escape · End turn, then that group's deeds |
| Reading the field | Life is read from the ring around each dot on the mini-map; a unit's own bar appears only while the mouse rests on it, and its pools only on the party cards |
| Leaving a fight | **Escape** ends it with no spoils; the pack stays in the sands and the party keeps walking |
| Turn order | Rounds sorted by initiative (Dexterity); everyone acts once per round, shown as a queue |
| Turn economy | Energy `3 + Dexterity` per turn for actions; Power `3 + Intellect` per rest for spells |
| Encounters | Packs stand in the world with every foe in sight, the way Baldur's Gate 3 places its fights; coming within reach stages the fight on the pack's spot, turned to the party's approach, behind a quick fade, while the world waits around it |
| Reach | Melee reaches your area and its neighbours; Long reaches any area; anyone may stand anywhere, 3 to an area |
| Party | Leader + 3, each area holding up to 3 per side; everyone else waits at the tower |
| Time | Days advance only when resting at the tower, which rolls an omen |
| Loot | Sora (the one currency) is won in battle and pays for the tower; the sands hide items instead |
| Area effects | One hazard per area, timed; a newer one replaces it; it ticks at round end on everyone standing there |
| Terrain | One heightmap in metres (a float EXR) centred on the tower; props are placed by x and z and set down on it; a fight is levelled where it is met (§15a) |

Two consequences worth remembering:

- **The Hades angle shows no sky while exploring.** The sky belongs to the title and the battle,
  whose lower camera brings it into view when a fight starts; the angle is three exports on the
  `WorldCamera` if the horizon should come back.
- **The areas and their adjacency are scene data** — reshaping the battlefield means moving nodes
  and editing their `neighbours`, never code.

---

## 4. Autoloads

Registered in this order in `project.godot`; order matters because later ones use earlier ones.

### GameState — `core/game_state.gd`

The live run and the bridge between scenes.

| Member | Meaning |
| --- | --- |
| `save_data: SaveData` | The run in progress (also the save payload) |
| `battle_request: BattleRequest` | The fight about to be fought, or `null` |
| `result: BattleResult` | What the last battle returned |
| `slot: int` | Which save slot this run owns |
| `rolls: RandomNumberGenerator` | Day-to-day randomness, seeded `SEED + day` |

It starts and ends runs (`start_run`, `new_run`, `advance_day`), holds the battle in flight
(`start_battle`, `finish_battle`), saves and loads by slot, and loads the authored libraries the New
Game page and the tower ask for. Each call says what it does above itself in
`core/game_state.gd`.

Signals: `run_started(save_data)`, `day_advanced(day)`.

### SaveManager — `core/save_manager.gd`

JSON over `user://saves/slot<N>.json`, three slots, `VERSION = 6`. `save(slot, save_data)`,
`load_slot(slot) -> SaveData`, `delete(slot)`, `has_save(slot)`. Shape in §14.

### SceneManager — `core/scene_manager.tscn`

A `CanvasLayer` at layer 128 holding a black `ColorRect`. `go_to(path)` fades out over `FADE_TIME`
(`0.25`), swaps the scene, waits two frames, fades back, and ignores calls while `busy()`. Routes:
`TITLE`, `WORLD`, `TOWER`. `swap(rearrange)` fades out, calls `swap`, and fades back without changing scene
— the world stages and strikes its fights with it — and waits its turn instead of dropping when a
fade is already running. Signal: `arrived(path)`.

### AudioManager — `core/audio_manager.gd`

Creates the `Music` and `Sound` buses at runtime and plays through 8 voices. `play_sound(key)` resolves a
`Dictionary[StringName, AudioStream]`; an unmapped key is silently skipped, so every call site can
exist before its audio does. Keys in use: `hit`, `crit`, `fell`, `turn`, `pick`, `shift`, `weather`,
`gather`, `raise`, `rest`, `won`, plus `play_music(&"title")`.

**Music crossfades.** Two players take turns: `play_music(key)` hands the new track to the idle one,
raises it from silence over `FADE_TIME` (1.5 s) while the other falls, and stops the loser at the
end; a repeat of what is already playing is still ignored. `fade_music(seconds)` takes the music down
without replacing it — what the victory beat uses — and `stop_music()` cuts both at once.

**Ambience beds** run the same way on a second pair of players, on the `Sound` bus at
`BED_LEVEL` (−12 dB) under everything else, crossfading over 2.5 s: `play_ambience(&"sands")` in the
world, `&"tower"` on both tower floors, `&"battle"` in a fight, and `play_ambience(&"")` anywhere that
wants silence (the title), which fades the bed out.

**Footfalls** are per material. `GROUNDS` names the surfaces (`sand`, `stone`, `water`) and `TREADS` how many
variants each has; `get_footstep(ground, index)` hands back one, cycling by index rather than rolling, so a
walk sounds the same twice. `Walker` counts stride distance, and every `STRIDE` (2 m) rays straight
down, reads the collider's group against `GROUNDS` — the sands' `Ground` body is in `sand`, the tower
floors in `stone` — and falls back to its own exported `ground`; a walker wading more than 8 cm
deep (`WADE_HEARD`) splashes instead (`water`), before any ray. It plays through an
`AudioStreamPlayer3D` it makes the first time it needs one, so followers are heard where
they are, and a walker never pays for the node until it takes a step.

**Placeholder audio is in the game.** `PLACEHOLDER_STINGS` / `PLACEHOLDER_TRACKS` name one file per
key under `assets/audio/`, loaded on `_ready` **only for keys nobody has filled**, so anything Roberto
sets in the inspector or in code wins. The stings are **CC0** cuts from Kenney's free packs; the
ambience beds are **synthesized placeholders** (a script, not a library: seamless by construction,
which is what a looping bed needs); the music is four **CC0** pieces from OpenGameArt, one per place — `title` (*Fantasy: Rising Moon*),
`hub` for the tower and its floors (*Tragic Ambient Main Menu*), `world` for the sands
(*Lonelyhood*) and `battle` (*Medieval: Battle*) — real compositions, not the looping jingle that
had to be muted. `AudioManager.play_music()` ignores a repeat of what is already playing, so moving between
places never restarts a track, and the world puts its own back when a fight is struck.
`assets/audio/SOURCE.md` records every file's origin and the libraries worth raiding next.

### Fonts

**Cinzel Black is the title lettering and nothing else.** Everything else — the title's own menu, the
prompt and notice lines, and every label in the game — comes from the project theme
(`interface/skin.tres`, registered as `gui/theme/custom`), whose default face is **Spectral**
(SIL Open Font License 1.1, in `assets/fonts/` with its licence text). Swapping the game's face is one
line in that theme.

### Settings — `core/settings.gd`

`user://settings.json`: three bus volumes, fullscreen, window size, screen shake, the five **look
toggles** (`LOOKS`: ambient occlusion, bloom, distance haze, shadows, brushwork) and the key
bindings. A saved file that still carries the retired painted look's toggle has it ignored.
`rebind(action, event)` erases that action's events and seats the new one; `clashes(action)` reports a
duplicate binding; `reset_bindings()` reloads the project map; `set_look(key, on)` / `look(key)` carry
the toggles. Emits `changed()`. `BattleCamera.jolt()` obeys `screen_shake`.

**The 3D is drawn at about 1080 lines on any screen** (`RENDER_HEIGHT`, never under half the
window, `RENDER_LEAST`) and upscaled with FSR 1, refitted whenever the window changes size; the
interface keeps the screen's full resolution. A Retina or 4K display then costs what a 1080p one
does. This was half of the walking stutter: the default window on a Retina Mac drew the 3D at
3414 × 1920, 19.9 ms a frame, which missed every other refresh.

**`GameEnvironment` (`world/game_environment.gd`) is the one place a look toggle reaches the world.** It is the script on
every `WorldEnvironment` (the shared night, the tower hall), holds an exported `lamp` and `hazy`, and
on `_ready` and on every `Settings.changed` writes `ssao_enabled`, `glow_enabled`, `fog_enabled`,
the light's `shadow_enabled` and the `brushwork` shader global (§18). The authored environments carry the richer look — SSAO, bloom, ACES
tonemapping and a touch of contrast and saturation — and the toggles only switch parts of it off.
It also lays the place's **vignette**: a `CanvasLayer` at layer −1 (over the 3D, under every
interface) with a `ColorRect` running `assets/shaders/vignette.gdshader`, its strength and tint
exported per environment (`vignette`, `vignette_tint`; 0 lays none). Its layer is `shade`.
Nothing is painted over the picture: the painted look (a Kuwahara filter) was retired in the
graphics pass that brought the rock and the grass up, because it smeared exactly the detail they
add; the paint is laid on the surfaces instead (the brushwork, §18).

### PauseMenu — `interface/pause/pause.tscn`

Layer 64, `PROCESS_MODE_ALWAYS`, so it runs while `get_tree().paused` is true. Details in §17.

---

## 5. The action pipeline

Every action in a battle goes through one pipeline, and nothing else mutates the fight.

```
Action.targets(actor, battle) -> Array[Order]      what could be done
Action.resolve(order, battle) -> Outcome           what it would do        (read-only)
Runner.push(outcome)                               what actually happens   (the only mutation)
```

Because the same `resolve()` feeds the HUD preview, the enemy's scoring and the real execution, a
preview can never disagree with the result. An outcome that would change nothing is refused, so
neither the player nor the AI can spend energy on air.

### Action — `actions/action.gd`

| Export | Meaning |
| --- | --- |
| `display_name: String` | Shown on the command bar and in previews |
| `cost: int` | Energy, or Power when `spell`; `price(actor)` is the hook if a class ever discounts it |
| `spell: bool` | Pays with Power instead of Energy |
| `suit: Suit` | `DEFENSE`, `ATTACK`, `CONTROL`, `SUPPORT` — the card suit of the design |
| `reach: Reach` | `MELEE`, `RANGED`, `SPELL`, `SELF`, `ALLY` |
| `ends_turn: bool` | Drains the actor's energy after resolving |

Hooks a subclass overrides: `targets()`, `resolve()`, `price()` (the base subtracts the actor's rule
discounts), `power()` (the damage the AI should assume this action represents), and for reactions and
delayed effects `answers()` / `respond()` / `echo()` (§8).

### Order — `actions/order.gd`

An intent: `actor`, `action`, `target: Entity` **or** `area: BattleArea`, and `free` (costs nothing).
`Order.on(actor, action, unit)` targets a unit and adopts its area; `Order.at(actor, action, area)`
targets the area itself; `Order.gratis()` is a free unit-targeted order.

### Outcome — `actions/outcome.gd`

The computed consequence, built by `granted(order, spend)`, `refused(order)` or `natural()` (no order
— used by round-end weather, which spends nobody's energy).

| Field | Holds |
| --- | --- |
| `steps: Array[Step]` | Units changing area, the actor's own or forced |
| `blows: Array[Hit]` | Hits on Life, cut by Guard |
| `flows: Array[PoolChange]` | Pools drained or restored, past Guard |
| `effects: Array[ConditionChange]` | Conditions gained or lost |
| `weathers: Array[HazardChange]` | Hazards laid, aged or cleared |
| `gates: Array[CheckGate]` | Records that apply only if their checks land |

Queries: `kills()` (predicted lethal blows and drains), `expected()`
(chance-weighted, gates included), `barren()` (nothing would happen), `landing()` (where the actor
ends up), `lines()` (the preview text, gates indented under their odds).

### The records

| Record | Fields | Notes |
| --- | --- | --- |
| `Hit` | `target`, `source`, `raw`, `guard`, `amount`, `chance`, `critical` | `amount = max(raw − guard, 0)`; `lethal()` predicts, `roll(rng)` decides the crit, `crit_amount()` is `max(raw × 1.5 − guard, 0)` |
| `Step` | `unit`, `from`, `to`, `forced` | Applied before damage, so a Move reads as movement; `shove()` makes a forced one (push, pull, swap, teleport), which a `steadfast` unit ignores |
| `PoolChange` | `unit`, `pool`, `amount` | `drain()` / `restore()` Life, Power, Essence or Energy; never touches Guard; Essence reaching 0 on a Character makes it Shaken |
| `ConditionChange` | `unit`, `condition`, `turns`, `lifted` | `upon()` gains a Condition, `off()` removes one |
| `CheckGate` | `checks`, `wanted`, `then`, `otherwise`, `landed` | `winning(checks)` lands when every check passes, `unless(check)` when it fails; `then` is applied on landing and `otherwise` when it does not; `chance()` is the product of the checks' odds |
| `Reward` | `item`, `sora`, `from` | An item or Sora into `Battle.inventory`; Sora taken `from` a unit comes out of its purse |
| `DelayedAction` | `unit`, `action`, `area`, `target` | A follow-up the action resolves at the unit's next turn start |
| `HazardChange` | `area`, `hazard`, `rounds` | `cleared(area)` is the strip form |

### The action types

| Script | Shape |
| --- | --- |
| `OffensiveAction` | Everything offensive. `harm`, `crit`, `whole_area` (hit an area instead of a unit), `pierce` (ignore Guard *and* ward), `hazard` (leave one behind), `clears` (strip the area's hazard), `condition` (apply one to those struck). Attacking lifts the actor's `fleeting` Conditions (Hidden) |
| `Attack` | A `OffensiveAction` built at runtime from one equipped armament (or bare hands) and its wielder; see §13 |
| `SupportAction` | Self and ally blessings: a `condition`, or a `hazard` laid over an area (`whole_area`) |
| `Move` | Stride to a neighbouring area with room |

**Guard reduces every hit.** A blow lands for `max(harm + vulnerable − guard, 0)`, where guard is
the target's Guard (`Entity.guard()`: armor or Nightmare sheet, plus every worn Condition's `guard`)
plus the ward of its area's hazard, unless the strike pierces, and `vulnerable` is what its
Conditions add to every hit (Marked). Guard never turns a hit into healing, and Conditions' ticks are
flows, which it never touches. Crit chance is `crit + target.exposed()`. **Hidden** units cannot be
chosen by a single-target strike; area strikes still catch them.

### The authored library — `actions/library/`

| Action | Script | Cost | Reach | Effect |
| --- | --- | --- | --- | --- |
| Action | Script | Cost | Reach | Effect |
| --- | --- | --- | --- | --- |
| Mark | Strike | 1 | Ranged | No damage; applies **Marked** (Hunter's placeholder action) |
| Firebolt | Strike | 2 Power | Spell | 8 damage (Mage's placeholder spell) |
| Claw | Strike | 2 | Melee | 16 damage (Husk) |
| Hex | Strike | 2 | Spell | 12 damage (Wraith) |
| Veil | Boon | 2 | Ally | Lays **Veil** over a friendly area (Wraith) |
| Move | Move | 1 | Self | Stride to a neighbouring area (everyone) |

Attacks are not in the library: they are made per armament (§13).

---

## 6. The formation — `battle/formation.gd`, `battle/battle_area.gd`

`Formation` collects every `BattleArea` node beneath it, so the stage layout is scene data a designer can
move in `battle.tscn`. There are eight, as the design lays them out:

```
          Upper Left Flank ─────────────── Upper Right Flank
            │          │                     │          │
   Left Rearguard ─ Left Vanguard ─── Right Vanguard ─ Right Rearguard
            │          │                     │          │
          Lower Left Flank ─────────────── Lower Right Flank
```

| Area node | Camp | Row | Position | Neighbours |
| --- | --- | --- | --- | --- |
| `Allies/Rear` | ALLY | REAR | (−12, 0) m, 8 × 16 | Left Vanguard, both left Flanks |
| `Allies/Vanguard` | ALLY | VAN | (−4, 0) m, 8 × 16 | Left Rearguard, both left Flanks, Right Vanguard |
| `Allies/Top` | ALLY | FLANK | (−8, −12) m, 16 × 8 | Left Vanguard, Left Rearguard, Upper Right Flank |
| `Allies/Bottom` | ALLY | FLANK | (−8, 12) m, 16 × 8 | Left Vanguard, Left Rearguard, Lower Right Flank |
| `Foes/Vanguard` | FOE | VAN | (4, 0) m, 8 × 16 | Right Rearguard, both right Flanks, Left Vanguard |
| `Foes/Rear` | FOE | REAR | (12, 0) m, 8 × 16 | Right Vanguard, both right Flanks |
| `Foes/Top` | FOE | FLANK | (8, −12) m, 16 × 8 | Right Vanguard, Right Rearguard, Upper Left Flank |
| `Foes/Bottom` | FOE | FLANK | (8, 12) m, 16 × 8 | Right Vanguard, Right Rearguard, Lower Left Flank |

Positions are (x, z) in the stage's own frame, sizes are `BattleArea.size` (x by z). **The areas are
rectangles that touch like a tennis court**: the four middle ones in a row across the net, each
side's two Flanks running along its Rearguard and Vanguard, so the drawn edges are exactly the
authored adjacency. **An area has no floor of its own — only a border.** One sheet, draped over
the ground under it (§15a), carries
`assets/shaders/area_edge.gdshader`, which draws a **solid white perimeter** (`0.07` m wide with a
`0.06` m soft edge) and nothing at all inside, so the sand shows through and the court reads as a
marked-out ground rather than a set of tiles. The line warms toward the hazard's colour, goes gold
when the area is a valid target, and brightens when it is the one aimed at; it does not move. A
middle area is a tall rectangle as wide (8 m) as a flank is deep, and a flank is its mirror, so
the court reads as one grid: `Battle.FOOTPRINT` is 32 × 32 m.

Two things about that shader are worth knowing before touching it. **The line is centred on the
boundary, not drawn inside it**: the sheet overhangs the area by a line's width so it has room
to be. Drawn inside, two neighbours would put two lines side by side and every shared border
would read double the width of an outer one. And **`unshaded` ignores `EMISSION`** — ALBEDO goes
straight out — so the line's glow is ALBEDO pushed past `1.0`, which is what crosses the
environment's glow threshold and blooms. At `1.0` a white line is exactly as bright as the white
sand, and invisible.

**A warning is a second line, inside.** An area a foe or the battleground means to strike
(`BattleArea.set_threat()`, §11) draws a pulsing red line `THREAT_INSET` (`0.3` m) inside its
border, and its note names who is coming. Recolouring the border itself would not work: the
neighbour draws its own white line in the same place, so a red border shows only in patches.

**A hazard shows itself, inside its own lines.** When a `BattleArea` takes a hazard it grows a
`HazardVfx`
(`battle/hazard_vfx.gd`), and drops it when the hazard lifts:

- **the body of the effect, standing up off the ground**: a `GPUParticles3D` whose
  `ParticleProcessMaterial` is built from the hazard's data — an emission box the size of the area,
  rise, gravity, spread, `orbit_velocity` (what makes fire **spiral**), turbulence and a colour ramp.
  For fire and growth the draw pass is a tall quad running `assets/shaders/flame.gdshader` with
  `transform_align = TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY`, so each particle is a flame lick
  that leans the way it travels, eroded by scrolling noise seeded per particle and faded against the
  depth buffer; for everything else it is a soft additive mote (`assets/shaders/spark.gdshader`);
- a second emitter of **embers** riding higher and faster, for the looks that throw sparks;
- a `FogVolume` box with a `FogMaterial` for the `SHROUD` looks — genuine volumetric cloud standing
  over the area, which is why `world/night.tscn` now enables `volumetric_fog` at zero global density;
- a shaft of light (`assets/shaders/pillar.gdshader` on a capless cylinder) for the `BLOOM` looks;
- a faint ground pass — `assets/shaders/hazard_ground.gdshader`, one shader with the same five **looks**
  (`Hazard.Look`: `EMBER`, `SHEET`, `SHROUD`, `BLOOM`, `THORNS`) — at a third of its old strength, so
  scorched sand or a wet sheen reads *under* the 3D effect rather than instead of it. Its hem fades
  at the border, and the particle box and fog volume are cut to the area too, so an effect is
  **contained in its area** — the point, strategically as well as visually;
- an `OmniLight3D` for the looks that should throw light, flickering from `HazardVfx._process`.

Every knob lives on the `Hazard` resource (`look`, `vfx_tint`, `vfx_deep`, `vfx_strength`,
`vfx_speed`, `vfx_grain`, `vfx_motes`, `vfx_life`, `vfx_rise`, `vfx_gravity`, `vfx_spread`,
`vfx_swirl`, `vfx_light`), so a new hazard is a `.tres` and no code, and the eight authored ones are
tuned to taste in the inspector.

**Adjacency is authored**, as each `BattleArea`'s exported `neighbours`, in both directions; there are no
diagonals. `BattleArea.adjacent(other)` asks, `BattleArea.near()` lists. (`neighbours` is typed `Array[Node3D]`
on purpose: a typed array of the script's own class makes the script reference itself and leak.)

**Anyone may stand anywhere**, and each area holds **3 in total**, whichever side they are on
(`Formation.has_room(area, comer)`). A Nightmare marked `alone` (with a `stature` that scales its
body, its ring and its mini-map dot) **fills an area by itself**: nothing else may stand there and it
stands in the middle, not in the line. `characters/nightmares/colossus.tres` is the placeholder that
exercises it, and it marches with the Warband. Characters never have it. An area's `camp` and `row` only decide deployment and its name.

**`Entity.area` is the single truth.** `within(area)` and `crew(area, team)` read it back; `place()`
sets it and re-slots the areas involved. An `BattleArea` lays its occupants out in one line along `spread`
(allies first, then foes, each by roster rank), so no slot is ever authored by hand. `spread` is
turned by the stage's own rotation, and `behind()` / `ahead()` read x in the formation's frame, so a
stage turned to any bearing behaves the same. `contains(point)` is the rectangle test (in the area's own
frame) the ground ray uses.

### Reach

`reachable(actor, reach, from = null) -> Array[BattleArea]` is the single rule, and `reaches()` its
per-area form.

| Reach | Reaches |
| --- | --- |
| `MELEE` | The area you stand in and its neighbours |
| `RANGED` / `SPELL` (Long) | Any area |
| `SELF` | Your own area |
| `ALLY` | Any area |

So an enemy who walks into your Vanguard is open to every melee attack from it, and nobody on the
far side can melee a Rearguard without first standing next to it.

**Taunt cuts across it.** A unit wearing a `taunt` Condition draws every enemy single-target `MELEE` and
`RANGED` strike that can reach it — `OffensiveAction.can_hit()` refuses any other target while such a unit is
reachable. Spells ignore taunt, and area strikes are unaffected because they target the area.

### Positioning

Where two units stand changes how hard a blow lands, and every unit, either side, fights under the
same three rules (RPG.md, Positioning):

- **Engaged** — sharing an area with anyone hostile (`Formation.engaged()`).
- **Screened** — a target in a Rearguard whose Vanguard holds one of its own side, shot from
  anywhere but a Flank, that Vanguard or the Rearguard itself (`Formation.covered()`).
- **Flanked** — hostile bodies in two or more of the areas around a unit
  (`Formation.flankers()`, `flanked()`).

The first two only touch a **Long single-target strike that is no Spell** — an armament's Attack or a
Nightmare's own, the Wraith's Chill (`Formation._long_shot()`): each cuts it by its Condition's
`placement_share`, through `Formation.position_share()`, which `OffensiveAction.blow_on()` multiplies
in, so previews, the AI and the real blow all agree. `position_remarks()` names why, and the reason rides on the
`Hit` (`remarks`) into its forecast line ("Light Bow on Wraith: 2 (Engaged, Screened)").
What happens *because* of where units stand lives in one `Rule`, `characters/rules/positioning.tres`
(`Positioning`), which `Entity.rules()` appends for every unit: `on_move_seen` gives a free blow to
each foe a unit walks away from (forced steps and the hidden excepted), and `on_hit_landed` brings
one ally standing on **another** side of a Flanked target in with a follow-up at the Flanked
Condition's `placement_share` (`0.5`), marked `reflex` so it never chains. The Rogue's Opportunity no longer fires on a unit
leaving the Rogue's own area, which Engagement already covers.

**All three show as Conditions**, so they read as tags on every plate and card:
`characters/conditions/{engaged,screened,flanked}.tres`, each with a `Condition.placement` and the
`placement_share` that is its number. `Formation.refresh_placements()` puts them on and takes them off
from the positions alone, and the Battle calls it after every step, fall and settle and once at
deployment. The Formation stays the truth — `position_share()` asks `engaged()` and `covered()` for
the positions it is asked about, which is what lets the planner weigh a spot it has not walked to —
and the Conditions carry the numbers and the display. They are loaded on first use
(`Formation.placement_mark()`), never preloaded: a preload closes a cycle (Condition → Rule → Battle
→ Formation) and the load fails.

### Movement and placement

**Move** (`actions/types/move.gd`, `move.tres`) is the base action: stride to a **neighbouring** area with
room, for 1 Energy. `price()` is the hook passives will use to make it free.

`deploy(unit, row)` seats a unit in an area of its own camp in its preferred row (the vocation's, or
the Nightmare's), then in any area of its camp with room. `place(unit, area, snap)` moves it and
re-slots both areas, tweening over `SHIFT_TIME` (`0.25`) unless snapped. `rearrange(area)` re-slots
after a death.

---

## 7. Checks, Conditions and hazards

### Checks — `characters/skill_check.gd`

A **Test** is `d20 + skill ≥ difficulty`; a **Contest** is `d20 + skill` against the defender's
`d20 + skill`, and **the defender wins ties**. An `Edge` of `ADVANTAGE` rolls two d20 and keeps the
best, `DISADVANTAGE` the worst. **A natural 20 always succeeds** (a critical success). `shift` is a
flat modifier (Fortune's ±5 will use it).

`SkillCheck.test(who, skill, difficulty)` and `SkillCheck.contest(who, skill, rival, against)` build one, taking
each side's Advantage or Disadvantage from its rules (`Entity.edge()`) and its Fortune charges
(`Entity.luck()`, +5 while it has any; every roll spends one);
`SkillCheck.difficulty_of(caster, attribute)` is the placeholder difficulty of any Test an ability imposes,
`10 +` the caster's attribute;
`chance()` computes the exact probability from the face distributions (`faces(edge)`), which is what
previews print and the AI multiplies by; `roll(rng)` rolls it with the battle's seeded generator and
records `rolled`, `total`, `opposed`, `passed`, `critical`. `Entity.skill(kind)` reads a Character's
sheet (armor penalties included) or a Nightmare's `scores`.

Checks never run inside `resolve()`: they ride in an Outcome's **gates**, and the Runner rolls them at
apply time, exactly as crits are rolled — so a preview reads "44%  Finesse vs Perception" and the AI
values the gate at 44% of what it would do.

### Conditions — `characters/conditions/`

A `Condition` is what a unit wears. `turns` counts **the bearer's own turns** (0 lasts until lifted);
`bane` marks the harmful ones.

| Field | Effect |
| --- | --- |
| `burn`, `strain`, `sap` | Life, Essence, Energy lost at the start of each of the bearer's turns — flows, so Guard never stops them |
| `guard` | Added to the bearer's Guard |
| `exposed`, `vulnerable` | Crit chance, and flat damage, added to every hit on the bearer |
| `skips` | The bearer loses its turn |
| `hidden` | Single-target actions cannot choose the bearer |
| `fleeting` | Lifted when the bearer attacks |
| `steadfast` | Forced steps leave the bearer where it is |
| `taunt` | Enemy single-target strikes must pick the bearer while it is in reach |

Authored (numbers are placeholders): **Burning** (4 a turn, 2 turns), **Poisoned** (2 a turn, 3),
**Cursed** (1 Essence a turn, 3, a curse), **Stunned** (skips, 1),
**Shaken** (skips, 1 — Essence spent), **Unnerved**, **Marked** (+2 damage from every source,
lasting), **Hidden** (hidden, fleeting, a certain crit, lasting), and the Element and feat Conditions:
**Staggered**, **Soaked**, **Rooted**, **Impaired**, **Dismounted**, **Shrouded**, **Blinded**.

A Condition that must hold **during** the bearer's next turn needs `turns 2`: Conditions age at the
start of the bearer's turn, after ticks and skips are read but before it acts.

`Entity.adorn(condition, turns)` refreshes to the longer duration (a lasting one stays lasting),
`lift()` removes, `upkeep()` builds the tick outcome, `tick_conditions()` counts down at turn start. `curse`
marks a Curse (Grace cannot stop it); `Entity.shields()` decides immunity (`immune` stops every bane,
`hallowed` every bane but Curses). A fallen **ally** Character is **Unconscious**: its Conditions
clear, it stays on the field dimmed, out of the queue and out of every area's count. **Foes** —
Nightmares and enemy Characters alike — die at 0 Life and fade.

**Essence at 0.** An ally becomes Shaken (loses its next turn) and takes a Metaphysical scar when the
battle is settled. A foe instead loses a third of the Life it has left and becomes **Unnerved**
(Disadvantage on every Test and Contest for 2 turns — the design's "debuffed in some way", a
placeholder).

### Elements — `battle/elements/`

The vanquish-all-evil elements, remade for turns. `Element` is a resource per element (`fire.tres` …),
looked up by key (`Element.of(&"fire")`, `Element.KEYS`), each a small table of effects that
`Element.imbue(actor, outcome, battle)` appends to an outcome:

| Element | On each unit hit | On an area (a field hazard, sparing the caster's side) |
| --- | --- | --- |
| Earth | Staggered: 2 less Energy next turn | — |
| Water | Soaked: moving costs 1 more, 2 turns | Flood |
| Fire | Burning | Burning ground |
| Air | Driven one area away | — |
| Bolt | Arcs to another enemy in the area for half | — |
| Poison | Poisoned | Miasma |
| Bramble | Rooted: cannot move next turn | Thicket |
| Blood | A quarter of the damage returns as Life | — |
| Dark | Shrouded: Disadvantage on Perception and Reflex | Darkness |
| Light | Blinded: Disadvantage on everything; reveals the Hidden | Glare |

### Options — a choice riding an order

Some deeds carry a choice: a Warrior's feat, a Wizard's Element, Spark's element. `Order.option` holds
it; `Entity.options(deed)` lists what is available (the deed's own `choices()` plus every rule's
`options()`); `Action.outcome(order, battle)` resolves the order and then lets every rule `add_element()` the
fresh outcome — that is where a feat adds its gate and an Element its Conditions. **Everything that
means to act calls `outcome()`**: `PlayerController` (with the option picked on the HUD's option strip),
`Tactics` (which tries every option of every order), reactions and free attacks.

### Hazards — `battle/hazard.gd`, `battle/hazards/`

What an area carries, one at a time: `ward` (added Guard for everyone standing there), `condition`
(given to everyone standing there at each round end), `mend` and `cleanse` (Life and a clearing of
banes, for the layer's friends), `rounds`, `tint` and the thirteen `vfx_*` knobs the 3D blight reads.
Laying a new one replaces the old **unless the two react** (below). `PhaseClose` asks
`Formation.tick_hazards()` for an order-less Outcome that hands the condition to the area's occupants —
friend and foe alike — and ages every hazard by one; at zero the area clears. Authored: **Burning**,
**Flood**, **Miasma**, **Thicket**, **Darkness**, **Glare** and **Steam**, each carrying a Condition;
**Veil** (3 ward) and **Sanctuary** (4 mend, cleanses); all 2 rounds.

### Field reactions — `battle/hazard_reaction.gd`, `battle/hazard_reactions.gd`, `battle/hazard_reactions.tres`

**Two fields that meet react once, on the spot.** `HazardReactions` is one authored table of `HazardReaction` rows —
`one`, `two`, `into`, `rounds`, `burst`, and the line to narrate — and a row reads the same in either
order. `Action.outcome()` calls `HazardReactions.brew()` on every outcome it builds, right after the rules
imbue it, so the preview, the brain and the applier can never disagree about what the ground does;
`Battle.blends` holds the table for the fight. Brewing rewrites that outcome's `HazardChange` record to
the blended hazard (or clears the area) and appends the `burst` as a Blow on everyone standing there
— sourceless, and past Guard, the way a Condition ticks. The line rides on `HazardChange.note`, and the
HUD speaks it when the record lands. Gates are brewed too, so a reaction inside a check still fires.

Placeholder numbers; the pairings are the part worth keeping:

| Standing | Meets | Becomes | Rounds | Burst |
| --- | --- | --- | --- | --- |
| Burning | Flood | Steam | 2 | — |
| Burning | Thicket | Burning | 3 | 8 |
| Burning | Miasma | *cleared* | — | 16 |
| Flood | Miasma | Flood | 2 | — |
| Flood | Thicket | Thicket | 3 | — |
| Darkness | Glare | *cleared* | — | — |
| Veil | Glare | Glare | 2 | — |
| Sanctuary | Burning, Miasma or Darkness | Sanctuary | 2 | — |

Anything not in the table simply replaces what stood before. The same table is written out in
`documents/RPG.md` under Elements, for the authoring pass.

### Displacement

`Formation.behind(unit)` and `ahead(unit)` find the neighbouring area with room that lies furthest
back or forward for that unit's side (left is back for allies, right for foes). A forced
`Step.shove()` moves a unit there; swaps are two forced steps, and a teleport is a forced step to any
area with room.

---

## 8. Rules and reactions — `characters/rules/rule.gd`, `battle/action_runner.gd`

### Rules

**`Rule`** is the one interface behind every passive effect. `Passive` (archetype, class, race, trait
and amulet passives) and `Condition` both extend it, so a Barbarian's Fortress and a Druid's Dominion
answer the same questions. `Entity.rules()` is the Character's passives (cached at `rebuild()`) plus
every worn Condition, keeping only those whose `applies(bearer)` is true (`unarmored`,
`while_hidden`).

**Data modifiers** — plain exports, summed or multiplied by `Entity`:

| Field | Read by |
| --- | --- |
| `guard`, `guard_scale` | `Entity.guard()`: (armor + Σ guard) × Π guard_scale |
| `hurt_scale` | `Entity.frailty()`: Π hurt_scale on every blow the bearer takes (Broken's `1.5`) |
| `carry` | `Entity.carry()`: the most unspent Energy kept over to the next turn (Reserve's `2`) |
| `exposed`, `vulnerable` | Crit chance and flat damage against the bearer |
| `advantage`, `calm` | `Entity.edge(skill)`: Advantage from any rule; `calm` drops Disadvantage on Psyche skills; both at once cancel |
| `stride_free` | `Move.price()` is 0 |
| `discount`, `bonus`, `scale`, `heavy_only` | Attack Energy cost, flat damage, damage multiplier (Attacks only; Heavy ones only when `heavy_only`) |
| `reach_all` | Attacks reach every area |
| `sure_crit` | The bearer's next strike is a certain crit |
| `deflect` | Long-range Attacks miss the bearer while it has Power |
| `dodge` | The next single-target strike on the bearer misses, and the Condition lifts |
| `thorns` | The base `struck()` hits the attacker back for this much |
| `immune`, `undying` | No new bane Conditions; Life cannot drop below 1 |
| `steadfast`, `taunt`, `hidden`, `fleeting`, `foresight` | As in §7; `foresight` adds how hard each foe's declared move will land (§11) |

**Queries** a subclass may override (all read-only, so previews stay exact): `edge_for`,
`bonus_for`, `scale_for`, `discount_for`, `strides_free`, `deflects`, `rider` (a `CheckGate` a Strike adds
per target — Rubric's poison), `can_spare` (a fall the bearer survives at 1 Life).

**Events**, called by the Runner at apply time; each may return an order-less `Outcome` that becomes
a **reaction job**:

| Hook | Fires when |
| --- | --- |
| `on_turn_start(bearer)` | The bearer's turn opens |
| `on_struck(bearer, blow)` | A blow deals the bearer damage |
| `on_hit_landed(bearer, blow)` | The bearer's blow deals damage |
| `on_critical(bearer, blow)` | The bearer's blow is a critical hit |
| `on_check_won(bearer, check)` | The bearer rolls a natural 20 |
| `on_move_seen(bearer, step)` | Another unit moves |
| `on_ally_fell(bearer, fallen)` | An ally in the bearer's area falls |
| `on_protect(bearer, ally)` | The bearer shields an ally (called by a reaction action) |

Plus `gained(bearer)` when a Condition lands (a Condition's `charges` go into `notes[charge]`),
`spare(bearer)` when a fall is averted, and `break_condition(bearer)` to replace Shaken when Essence runs out.
`Hit.reflex` marks a reaction blow (thorns, bursts) that must not trigger more reactions.

**Per-battle state** lives on the `Entity`, never on a shared resource: `notes` (a
`Dictionary[StringName, Variant]` — charges, once-per-battle flags, tallies; `attacked` and `downed`
are reset at each turn start), `shell` (temporary Life spent before Life), `purse` (the Sora a
Nightmare carries), `echoes`.

**Keeping a state.** A Condition's `keep` decides when it lapses: `ATTACKING` and `KILLING` are
checked at the end of every turn after the one it was gained in (`Entity.expire_states()` from
`TurnCycle.close_turn`), `UNHURT` lifts the moment the bearer takes damage (`Entity.clear_unhurt_states()`).

### Chosen reactions

An Action may answer another unit's outcome before it is applied: `answers(reactor, pending, battle)`
says whether it can, `respond(reactor, pending, battle)` returns the outcome that should be pushed
instead. `Battle.replies(pending)` lists every affordable answer from units hostile to the actor.
`PhaseEnemy` asks for them before pushing its plan: a player-controlled reactor is asked through the
HUD's prompt ("Gwendolyn: Valor?  2 energy" — React / Let it pass), an AI-controlled one always takes
it; the reactor pays from its **leftover Energy** (or Power). Reaction actions return no `targets()`,
so they are never used on their own turn.

### Echoes

An `DelayedAction` in an outcome stores a follow-up on its unit; at that unit's next turn start the Cycle calls
`echo.action.echo(unit, echo, battle)` and pushes what it returns (Judgement).

### The runner — `battle/action_runner.gd`, `battle/action_job.gd`

`ActionRunner` holds a stack of `ActionJob`s, one outcome each; reactions push onto the top, run, and the job
underneath resumes. A job runs through beats:

1. **EFFECT.** Steps apply at once (`stepped`; a forced step on a `steadfast` unit is refused and
   restores its Conditions' `rebuff` Power; every other living unit's `noticed` hooks run), and the
   actor **acts it out**: `ActionRunner._enact()` calls `Entity.enact(action)` → `Avatar.enact(mood)`, which
   plays the placeholder animation for that kind of deed (a lunge for an attack, a rise for a spell,
   a nod otherwise) and **returns how long it lasts**. That length becomes `ActionJob.wind`, and nothing is
   calculated until it has run out — the seam where a real animation replaces the placeholder is a
   longer return value, nothing else. After `ActionJob.wind` (never under `BLOW_TIME`, `0.25` s),
   `_apply()` runs: each blow rolls its crit and wounds (`struck`), then the
   target's `UNHURT` states lift and `struck` / `landed` / `critical` fire; each flow pours
   (`flowed`) — Essence reaching 0 on a Character adds Shaken (or what a `break_condition` hook returns); Conditions
   land or lift (`marked`); weathers apply (`weathered`); gains go into `Battle.inventory`; echoes are
   stored; each gate rolls its checks (`checked`, and `triumphed` on natural 20s) and its `then` or
   `otherwise` goes through the same steps; finally anyone at 0 Life is spared by a rule or felled
   (`felled`, and `mourned` for its allies in the area). A kill marks the attacker's `downed` note.
2. **MOURN.** If anyone fell, hold `FELL_TIME` (`0.5` s) so a death gets its own beat.
3. **DONE.** Remove the job, emit `ended`, and `settled` when the stack empties.

`push(outcome)` spends the actor's Energy or Power (drains Energy if the action `ends_turn`, marks
`attacked` for Attacks) before queuing; `react(outcome)` queues without spending. `resolve_all()`
fast-forwards the stack in `TICK_TIME` steps for probes and headless runs, guarded by `SETTLE_LIMIT`.

**Poise wears in the runner.** After a blow wounds, `ActionRunner._wear_poise()` takes 1 from a
Nightmare's `Entity.poise` for a weak element, 1 for a blow from a FLANK-row area and 1 for a
critical. At none it adorns `characters/conditions/broken.tres` (skips its next turn,
`hurt_scale 1.5`) and emits `broke`. `TurnCycle.open_turn()` refills the pool once Broken has
lifted and notes `rallies`, which `TurnCycle._before()` sorts first in the next round. Characters have
no poise (`Entity.poise_most()` is 0), so they can never break.

**Damage lands, then the runner asks `alive()`.** `Hit.lethal()` is a prediction for previews and AI
scoring only (it knows about shells, `undying` and a fall that would be spared).

---

## 9. Turn flow — `battle/turn_cycle.gd`, `battle/phases/`

`TurnCycle` is a `StateMachine` over the house `State` pair in `core/`.

| State | Enter | Process → |
| --- | --- | --- |
| `Opening` | `Battle.open_stage()`: the sides walk on from where they stood in the world, or from the wings; holds for the walk | `Round` |
| `Round` | `open_round()`: number up, queue sorted by initiative | `Turn` |
| `Turn` | — | verdict settled → `Finish`; queue empty → `Close`; else `open_turn(unit)`, then `Player` or `Enemy` — or straight to the next unit when it `skips` |
| `Player` | Hands the unit to `PlayerController` | Runner busy → wait; verdict → `Finish`; End Turn, death, or **nothing left that can be done** → `Turn` |
| `Enemy` | — | Asks `Tactics.plan()`, which holds to the unit's declared intent first (§12); pushes it, or returns to `Turn` when there is no plan. Any deed but a step spends the declaration |
| `Close` | `close_round()`: pushes the weather outcome and calls `Battle.stir_events()` (§11) | Runner busy → wait; verdict → `Finish`; else `Round` |
| `Finish` | Sleeps `PlayerController`, `Battle.hail()`, holds `hail`, then `Battle.finish()` | — (not interruptible) |

**Energy running out does not end a turn.** `Battle.can_act()` asks whether *any* deed in the unit's
menu is affordable with a target — a Spell on Power, a free Move, an Item — and only when the answer
is no does `PhasePlayer` hand the turn on by itself. Ending it is otherwise the player's call.

**The fight breathes.** `TurnCycle` holds a rest clock (`hold(seconds)` / `resting()`, counted down in
`process`) and five exported beats a designer can tune: `think` (`0.75` s, held when an enemy's turn
opens, so you see whose it is before it moves), `beat` (`0.75` s, held whenever the runner settles, so
two deeds in one turn read as two) and `breath` (`2.0` s, held by `close_turn()` **only when something actually resolved in that turn**, so
the numbers stand for two seconds with the camera still on the actor before the turn passes, while a
turn the player simply hands over moves on at once), plus the two staging beats: `march` (`1.1` s,
the walk-on) and `hail` (`1.6` s, the beat the field holds before the debrief). `Turn` and `Enemy`
wait while `resting()` is true; the player's own menu never waits, only the passing of their turn
does. `TurnCycle.rush()` zeroes all five, which is what probes that autoplay a fight call.

**The stage fills by walking on.** `PhaseOpening` calls `Battle.open_stage()`, which widens the lens
and asks `Formation.march_in()` to walk every unit to its seat, staggered by `rank` so a side files
in rather than arriving in a block. A hosted fight starts each from where it stood in the world
(`BattleRequest.ally_spots`, the leader then the followers, and `foe_spots`, the pack's figures), at
`MARCH_PACE` (6 m/s); a fight with no spots sets every unit 14 m out along the stage's own x —
allies from their own rear, foes from theirs. `march_in()` returns how long the last walker takes and
the phase holds exactly that, so the first turn never opens on someone still walking.

**And it closes on a beat.** `PhaseFinish` calls `Battle.hail()` before anything else: the lens
widens onto the winning side, the music fades out, and the survivors turn to camera (`Entity.cheer()`
on a win). Only after `hail` seconds does it call `Battle.finish()` and raise the debrief. With
`hail` at `0` the two happen in the same frame, so a rushed fight behaves exactly as before.

`TurnCycle.ordered()` sorts living units by `initiative` descending, ties broken allies-first then roster
order, so a round is fully deterministic — after any unit that has just come back from being
Broken, which goes first. `open_turn()` clears the unit's turn notes, refills its
Energy, notes whether it `skips` (Stunned, Shaken), queues its **upkeep** (the flows of every ticking
Condition), every rule's `began` reaction and its stored echoes, ages its Conditions, emits
`turn_opened`, and returns whether the unit acts. `close_turn()` keeps up to `Entity.carry()` of the
unit's unspent Energy in `notes["kept"]`, which `Entity.renew()` adds to the next refill, and runs
`Entity.expire_states()` so states that demand an attack or a kill every turn lapse. A **turncoat** ally (Possessed) is routed to `Enemy` and
played by its brain (`Entity.tactics()` falls back to the brute). Signals: `round_opened`, `round_closed`,
`turn_opened`, `turn_closed`, `queue_changed`.

Objectives are nodes under `%Goals`: `ObjectiveEliminate` (win when no foe stands) and
`ObjectiveWipe` (lose when no ally stands). `Battle.verdict()` returns `0` lost, `1` won, `-1` still
going; a met LOSE goal outranks every WIN.

---

## 10. Player control — `battle/controller/`

`PlayerController` is a `StateMachine` driving exactly the unit whose turn it is.

| State | Behaviour |
| --- | --- |
| `Idle` | Not the player's turn; releases the unit |
| `Chosen` | Smart click: hovering anything previews that unit's **first valid action** on it; clicking commits |
| `Aiming` | A deed was picked from the menu: every valid target lights, the hovered one brightens, click commits, `cancel` returns to `Chosen` |
| `Busy` | Waits out the runner, then back to `Chosen` while energy remains (not interruptible) |

`order_here()` walks the pool (the picked deed, or every deed) for an order matching what is under the
cursor and returns the first valid `Outcome`. `_matches()` is what makes hovering sane: a
unit-targeted order matches the hovered unit; an area-targeted order matches the hovered area, and
while a deed is picked, hovering a unit counts as hovering its area.

`refresh_targets()` sets every `BattleArea.set_highlight()` and `Entity.set_highlight()` — `LIT` for a valid target, `HOVER` for the one
under the cursor — and runs on aim changes, state changes and when the runner settles.

Input: `select` commits, `cancel` backs out, `end_turn` passes (`passed` signal). There are **no
action hotkeys** — the menu is walked with the cursor or the mouse, so a controller and a keyboard
reach exactly the same things. **Targets come from the mini-map**, never from the 3D stage: `BattleMinimap` hit-tests its
own drawing — a dot for a unit, a cell for an area — and calls `PlayerController.hover()` and
`PlayerController.press()`. `PlayerController.minded()` refuses everything while the camera watches an ally who is not
the one acting.

---

## 11. The battle scene — `battle/battle.gd`, `battle.tscn`

```
Battle (Node3D)
├── BattleCamera (Camera3D, BattleCamera)            orbit around the fight in the stage's frame, player-controlled
├── Runner (Node)
├── Formation (Node3D)
│   ├── Allies/{Rear, Vanguard, Top, Bottom}   Area
│   └── Foes/{Vanguard, Rear, Top, Bottom}     Area
├── Units (Node3D)
├── Cycle (Node) + Opening/Round/Turn/Player/Enemy/Close/Finish
├── Command (Node) + Idle/Chosen/Aiming/Busy
├── Goals (Node) + Rout/Wipe
├── Hud, ResultScreen (CanvasLayer instances)
└── Shell (CanvasLayer) → Tooltip
    (+ Night and a flat Terrain, from world/night.tscn and world/terrain/terrain.tscn,
       when the battle runs alone)
```

**Alone or hosted.** With `hosted` false — the scene run from the editor, or loaded by a probe —
`_ready()` adds `world/night.tscn` (the sky and the moon) and `world/terrain/terrain.tscn` (flat
sand), and Continue travels as it always did. The world sets `hosted` and places the node on the
pack's spot, at the mean height of the ground under its court, turned so the party's side faces the
way the party came (§15); the battle then borrows the world's sky and ground, and Continue only
emits `dismissed` for the world to act on. `FOOTPRINT` (32 × 32 m) is the ground the court needs,
which the world keeps dry, gentle and clear of props (§15); `STAGE` (60 × 32 m) is that and the lanes
the sides march in along from the wings, which only a fight with no world spots uses (a battle run
alone, or at sea). Nothing is levelled: the stage lies over the ground as it is (§15a).

**Taking the fight.** `_ready()` reads `GameState.battle_request`: when there is one, the foes and the RNG seed
come from it and the party is enlisted from `GameState.save_data.party()`; otherwise copies of the
exported `allies` (roster Characters) fight the exported `foes` (Nightmares), which is what makes the
scene runnable alone. Each unit is built from `characters/entity.tscn`, given its `character` or `nightmare`,
`rank` (roster order, the tie-break in the queue), and seated by `Formation.deploy()` in its
vocation's (or the Nightmare's) row.

**The stage is 3D; everything else is not.** The battle is a `Node3D` scene measured in metres:
the areas lie on the sand as a 32 × 32 m court (§6),
units are `Node3D` stand-ins, and the HUD, ResultScreen and Tooltip stay 2D `CanvasLayer`s on top. The
Runner, Rules, Outcomes, Cycle, Command states and Tactics did not change at all in the move — the
compute → preview → apply split kept every rule free of how it is drawn. The whole stage is one
relocatable node tree, which is what lets the world stage a fight where it is met.

**The camera** (`battle/battle_camera.gd`) works in the stage's own frame (so a turned stage frames the
same) and eases between two **shots**, never cutting:

| Shot | When | Where it sits |
| --- | --- | --- |
| `SHOULDER` on an ally | That ally's turn, or the ally Z/C picks (`follow()`) | Behind and over their shoulder — 6 m back, 2 m up, 2.2 m aside — **aimed more than half way toward the middle of the enemies**, so they stand whole on the left with the fight ahead of them |
| `SHOULDER` on a foe | That foe's turn | **Behind the party, looking past them at it**: out along the line from the foe to the middle of the party and 12 m further, 7 m up (never under 16 m out), aimed 30% of the way back toward the party so the marchers stand in the foreground |
| `SHOULDER`, leaning | Aiming, and while an action resolves | The same shot, with `BattleCamera.mark()` leaning it toward whatever is aimed at |
| `FIELD` | Only as a fallback, when no unit can be watched | The party's corner, 50 m back |

`BattleCamera` raises the eye further when another body stands in the **far half** of the corridor between
the camera and the subject (`_clearance()`), so a Colossus never hides the Nightmare whose turn it is
— the party in the near half is meant to be in shot, so it never counts as a blocker.

**Everyone turns to the fight.** `Battle.face_all()` runs `face_foes()` over every living unit
whenever the runner settles, so a unit that was moved, pushed or re-slotted is never left facing
nowhere; `Entity.stand_at()` also turns a walking unit toward where it is walking. `Battle.face_foes()`
points them at the middle of every living enemy — diagonally when the fight is on a flank — and the shoulder shot follows, because both
are built from the same point (`Battle.enemy_middle()`). It runs when a turn opens and again whenever
the runner settles. `Entity.turn_to()` works in the **stage's frame**, so it is right in a hosted
battle, where the whole stage is turned to the party's approach.

**Handing the turn over is instant.** End Turn (or the `end_turn` key) calls `BattleHud.stand_down()`
before anything else: the menu, the option strip, the preview, End Turn and Escape all leave the
screen on the same frame, and `PlayerController` sleeps. Nothing waits on the breath but the *next* turn.

**Watching the others.** `focus_left` / `focus_right` (A and D, or the shoulder buttons) walk
`Battle.shift_focus()` along the living allies: the camera watches whoever is picked and their card
leads the row, but **the turn still belongs to whoever is acting**. While the two differ,
`Battle.acting()` is false: the menu, End Turn and Escape all grey out, the menu says whose turn it
really is, and `PlayerController` refuses every order — nothing can be commanded by accident. Picking a deed,
or Z/C back to the actor, hands the orders over again.

**A barred command says why.** `BattleHud._why()` separates the two reasons a deed cannot be taken —
"Not enough Power — 1 of 2.  Power comes back on Rest" and "Nothing it can reach from here" — paints
the unaffordable ones in a dim red, puts the reason on the tooltip, and prints it under the menu when
the cursor rests on the entry. (Power is a **per-rest** pool by design, `3 + Int/2` against a flat
cost of 2, so a Barbarian gets one cast between rests; that is the authored rule, and how generous it
should be is a balance question, not a bug.) Elements are offered to **Spells only** — the Wizard's
Attunement no longer lends them to a swing of a focus.

**Nothing is foretold until a deed is aimed.** `Battle._on_previewed()` and the `Tip` both refuse
while `PlayerController.deed` is null, so no damage floats over anyone until the player has actually chosen
something. Once a deed is aimed, the `Tip` reads the deed's **name, its authored blurb, the area it
would land on** and the effect lines — and a hazard says what standing in it does
(`Hazard.describe()`, e.g. "Sanctuary, 2 rounds — mends 4 Life a round for allies; clears their banes"),
because an area effect nobody can read is a mystery.

**Pointing at the field.** Targets come from two places, never from clicking the 3D stage: the
**target list** (`TargetList`, top right) that opens with every deed, and the **mini-map**. Both feed
`PlayerController.hover()` — lighting the area or unit on the real stage, and every unit standing in a
targeted area with it — and `PlayerController.press()`, which pushes the order. Clicking an ally on the map
with no deed picked watches them instead. The camera leans toward whatever is pointed at
(`BattleCamera.mark()`). Hovering a **body** in the 3D scene picks nothing; it only shows that unit's name
and Life bar (`Entity.covers()` projects the body and `Battle` sets `Entity.peek()`).

The menus probe checks the acting character stands whole and clear of the menu with foes ahead, and
that an enemy is watched from the party's side; the world probe checks the wide shot holds all eight
areas. **There is no manual camera control**: the framing is authored, as everywhere else in the
game.

**The fight narrates itself.** Every job announces its deed as it begins
(`Battle.deed_line()` → "Wraith uses Hex on Evan", "Trevelyan walks to Upper Left Flank"), every
check says how it went ("Trevelyan holds at Finesse") and every fall is called. The lines go through
one **queue** in the `BattleHud` (`tell()` → `_speak()`, at most `BANNER_QUEUE 4` deep, each held
`BANNER_HOLD` before the next), and the runner will not calculate a deed in under `TELL_TIME 0.9` s,
so there is always time to read what is happening before the numbers move.

**Feel.** `_on_struck` leans the camera onto whoever is being hit (`BattleCamera.mark()`), flashes the target
and pops the number (orange on a crit); only a crit jolts
the camera (`CRIT_JOLT 0.05` m) and hit-stops; `_on_felled` sinks or lays down the unit, re-slots the
area, **pushes the camera in on the body** (`BattleCamera.punch()`: the eye goal leans 35% of the way toward
the point and eases back out over half a second), jolts `FELL_JOLT 0.08` m and hit-stops. The shake peaks at 0.15 m and fades in a fraction of a
second; the screen-shake setting turns it off entirely. `_hitstop()` drops `Engine.time_scale` to `0.2` for `0.1` real
seconds using a timer that ignores time scale.

**The bag.** `inventory` is the run's `Inventory` (a fresh one when the battle runs alone): items
and Sora gained mid-battle go there.

**Every foe says what it will do.** `Battle.declare(unit)` asks the brain of every unit the AI plays
(foes, and turncoat allies) for an `Intent` (`battle/intent.gd`: a deed and a unit or an area, with
its forecast) and keeps it on `Entity.declared`; the party declares nothing. It runs for everyone
without one when a round opens, for a unit when its turn closes, and again for anyone whose named
target has just fallen. `show_intents()` repaints it all whenever a turn opens or closes and the
runner settles: the words over the foe (`Entity.intend()`, warm for harm, pale for anything else,
with "(n)" when any ally has `foresight`), a red ring under the unit it names
(`Entity.set_threat()`), a red line inside the area an area strike names (`BattleArea.set_threat()`),
and on the mini-map an arrow from the foe to its mark and a red ring or edge.

**The battleground can act too**, for bosses and special places. An `Encounter` lists
`BattleEvent`s (`battle/battle_event.gd`: `first`, `every`, `harm`, `hazard`, `rounds`), which
`Battle.events` takes from the request (or its own export, alone). `stir_events(round)`, at every
round's close, first strikes each area marked last time (`_eruption()`: a blow past Guard to
everyone standing there, and the hazard), then marks the area holding most of the party
(`_thickest()`) for each event whose round has come. The mark is shown exactly like a foe's area
strike, so the party always has a round to step out. The Leviathan's fight carries the only one, a
placeholder wave.

**Escaping.** The **Escape** button under the mini-map shows the odds and asks once; a second press
runs a **contest of legs** (`Battle.escape_check()` → `SkillCheck.between()`): the party's summed Dexterity
against the foes', ties to the foes. Winning sets `fled`, which makes `verdict()` a loss, so the
fight ends on the spot; losing costs the turn and says so. `BattleResult.fled` tells the run to hand out
nothing — no experience, no Sora, no loot, and the pack is not recorded as cleared — while leaving
the party `abroad`, so the world puts them back on their feet where they fled with a **6 s** respite
instead of the usual 2. Nothing blocks fleeing yet; an encounter that refuses it is a later flag.

**Finishing.** `finish()` builds a `BattleResult`, hands it to `GameState.finish_battle()`, shows the `ResultScreen` and
emits `ended`. ResultScreen's Continue emits `dismissed` when hosted; run alone, it travels to the world
(the tower after a banishment, the title with no run).

---

## 12. Enemy tactics — `battle/tactics/tactics.gd`

A `Tactics` resource sits on a Nightmare (or a Character, for AI-driven ones). `plan(actor, battle)` enumerates every order of every
action, resolves each, scores the valid ones and returns the best — or `null` when nothing beats
`stir_edge`, so a foe never shuffles for a marginal gain.

```
score = worth(outcome) + kills × kill_weight − energy × cost_weight − power × power_weight
      + (standing at landing − standing here)  when the outcome moves the actor

worth = expected damage × harm_weight        capped at what the target can still take, the spill
                                               at spill_weight; negated and doubled on your own side
      + flows                                  drained at harm_weight, mended at mend_weight
                                               (foes negative, friends positive, Essence × 2)
      + (hazard laid − hazard replaced)        each worth bite × (foes − friends) × rounds
      + conditions                             ticks, exposure, vulnerability, skips on foes;
                                               guard, hiding and taunt × exposure on friends
      + forced steps                           the threat a displaced foe loses
      + Σ gate chance × worth(then) + (1 − chance) × worth(otherwise)
      + gains × GAIN_WORTH, echoes at their action's threat
```

`standing(actor, area)` is `threat × threat_weight − (exposure × exposed_weight + hazard bite) ×
peril`, where **threat** is the best damage the actor could reach from that area, **exposure** is how
many enemies could reach it, and **peril** is `1 + caution_weight × (1 − Life left)` — so the same
brain that presses forward while whole backs off once it is hurt. That single term is what sends a
stranded melee foe forward, keeps a caster in the back, and pulls a wounded one out of the fire. A
hazard's bite counts its `mend` as a gift, so a Sanctuary reads as somewhere worth standing.

**Saying it first.** `declare(actor, battle)` is the same search, run for the unit's *next* turn:
its Energy whole (plus what it will carry), from where it stands and from every free area one
step away, less `STEP_TOLL` (`2`) for the step, Moves left out. It keeps anything scoring over
`DECLARE_EDGE` (`0`), not `stir_edge`: a foe that says what it will do and then idles tells the
party nothing. `hold_to(actor, battle)`, which `plan()` asks first, turns the declaration back
into an outcome: the deed itself if it is still valid; an area strike on an emptied area anyway
(`Outcome.granted()` with nothing in it, the Energy spent, which is the point of seeing it
coming); otherwise the step that brings it back into reach; or `null`, which drops it. It reads
`Entity.declared` and never writes it, so a probe or a preview may call `plan()` freely;
`PhaseEnemy` spends the declaration. A foe declares in 0.6–1.4 ms, a Character in 2–4.5 ms.

**Allies plan around each other.** `worth()` counts what the actor's allies have declared as done
(`_claims()`, every standing `Intent.outcome` but the actor's own): the harm owed to a target is
spent from what it can still take before a new blow is valued (`_claimed_harm()`, which also drops
the kill bonus on a target already owed its death), a hazard promised to an area is what a new one
replaces, and a Condition promised to a unit is worth nothing twice (`_promised()`). Declarations
are made one unit at a time, so the second Wraith sees the first one's Veil and puts its own
somewhere else, or strikes.

**A Nightmare weighs its own reactions.** `Tactics.answer(reactor, offer, pending, battle)` scores
the pending outcome as it stands, scores what `Action.respond()` would make of it, and takes the
reaction only when the difference beats its price and `answer_edge`. `PhaseEnemy` asks it instead of
saying yes to everything, which is what it used to do; the player is still asked.

**What a plan costs.** A plan resolves and scores every outcome a unit could choose — 6 for a Husk,
51 for the Wanderer, whose spells are weighed once for every element — and on this Mac a foe plans in
0.3–0.45 ms and a Character in 0.8–7.6 ms. A Character used to take 16–18 ms, a dropped frame each time, for two reasons that
had nothing to do with tactics and are worth knowing: `SkillCheck.chance()` asked for the actor's
skill inside a 400-step loop over both dice (it reads it once now, and walks the rival's running
odds in 20 steps), and `Element.of()` called `load()` for every outcome, which costs 0.12 ms even
for a resource already in memory (it keeps each element once looked up). The field probe fails if
any unit of its battle takes 12 ms.

| Brain | Differs by |
| --- | --- |
| `brute.tres` | `exposed_weight 0.5` — presses the Vanguard |
| `caster.tres` | `exposed_weight 3.0`, `power_weight 1.0` — spends Power freely from the back |
| `stalker.tres` | `exposed_weight 4.0` — hangs back and casts |
| `warden.tres` | `exposed_weight 0.25`, `stir_edge 8.0` — holds its ground unless the gain is real |
| `skirmisher.tres` | `caution_weight 3.0`, `exposed_weight 5.0` — strikes and gets out |
| `mender.tres` | `mend_weight 3.0`, `harm_weight 0.5` — keeps its side standing |

Weights: `cost_weight 0.25` per Energy (Energy refills every turn, so it is nearly free) and
`power_weight 2.0` per Power (Power only refills at rest). Constants: `SAP_WORTH 8`, `MARK_WORTH 32`,
`TAUNT_WORTH 8`, `VULNERABLE_WORTH 4`, `SKIP_WORTH 24`,
`HIDE_WORTH 8`, `ESSENCE_WORTH 2`, `FRIENDLY_SCALE 2` (how much worse it is to hit your own side than
it is good to hit theirs), `HAZARD_HORIZON 2` (rounds of a hazard or Condition the AI bothers
to value). A hidden unit's exposure is 0. All six brains are placeholder numbers on a finished
system; the balance pass re-cuts them.

---

## 13. Characters, Nightmares and units

The sheet follows `documents/RPG.md`. Three objects, deliberately separate:

| Object | Lives | Holds |
| --- | --- | --- |
| `Character` (`characters/character.gd`) | Authored in `characters/roster/`, copied into the run | A full sheet: `id`, name, cognomen, story, portrait, `gender`, its own `model` once it has one, race, vocation, archetypes, trait tree and picked traits, base attributes, level, `hurt` / `spent` / `strain`, scars, two armaments, an armor, an amulet, `in_party` |
| `Nightmare` (`characters/nightmare.gd`) | On disk, shared | A monster: Life, Energy, Power, Essence, initiative, Guard, row, tint, portrait, actions, tactics, experience and Sora it is worth, plus `stature` (how big it stands) and `alone` (it fills an area) |
| `Entity` (node) | One battle | Life, energy, power, essence, initiative, guard, Conditions, area, rank, and every visual; built from a `character` **or** a `nightmare` |

**Attributes** (`characters/attributes.gd`) are Strength, Dexterity, Intellect and Psyche, coloured red,
green, blue and yellow (`Attributes.TINTS`). `Character.attributes()` folds, in order: a base of
`BASE_SCORE 1` each, the vocation's modifiers, every archetype's bonus, every picked trait's boon, and
`-1` for every scar.

**Fundamentals** come from one seam, `Stats.derive(character) -> Vitals`:

```
life       = 20 + (10 + Strength) × level
energy     = 3 + floor(Dexterity / 2)          refilled every turn
power      = 3 + floor(Intellect / 2)          spent by spells, kept between battles
essence    = 3 + floor(Psyche / 2)             kept between battles
initiative = Dexterity                         turn order
```

`Stats.of_nightmare()` is the path for monsters, which carry their numbers directly.
`Character.life()` / `power()` / `essence()` subtract the carried `hurt` / `spent` / `strain`.

**Skills** (`characters/skills.gd`) are the sixteen of the design, four per attribute in the doc's order;
`Skills.attribute_of(kind)` names the attribute, and `Character.skill(kind)` reads its score (minus a
heavy armor's Finesse penalty); Tests and Contests roll against them (§7).

**Race** (`characters/races/`), **Vocation** (`characters/vocations/`) and **Archetype** (`characters/archetypes/`)
are authored resources. A race carries `immortal` (the Dreamer) and one Action and one Spell slot. A
vocation carries modifiers, a colour (the unit tint), the row it deploys to, its class passive and
class actions. An archetype names its vocation and carries its bonus, `farsight`, a passive and one
Action and one Spell slot. `Character.archetypes` is an array because level 5 adds a second.

| Vocation | Modifiers (Str/Dex/Int/Psy) | Row | Class passive | Archetypes |
| --- | --- | --- | --- | --- |
| Warrior | +2 / +1 / 0 / 0 | Vanguard | **Edge** (`feats.gd`) | Barbarian, Gladiator, Knight, Paladin |
| Rogue | 0 / +2 / +1 / 0 | Flank | **Hide** (`stealth.gd`) | Thief, Assassin, Sentinel, Hunter |
| Wizard | 0 / 0 / +2 / +1 | Rearguard | **Attunement** (`attunement.gd`) | Mage, Arcanist, Alchemist, Warlock |
| Cleric | +1 / 0 / 0 / +2 | Rearguard | **Grace** (`grace.tres`, `hallowed`) | Theurge, Druid, Monk, Oracle |

The class passives follow the design; their names are placeholders:

- **Edge** (Warrior). Every Attack offers six *feats* as options — Bolster (+2 damage past Guard), Dash
  (the Warrior steps to the area behind it), Repel (the target is driven one area away), Block
  (Rooted: cannot move on its next turn), Impair (its first weapon is unusable on its next turn),
  Dismount (its mount's rules lapse) — each a Contest of the Warrior's Instinct against the target's
  Reflex, riding the attack as a gate.
- **Hide** (Rogue). At the start of each turn spent in a Rearguard or a Flank, a gate of Contests —
  Finesse against the Perception of every enemy with reach (`Stealth.watchers()`) — lands **Hidden**
  (untargetable by single targets, lifted by attacking, and that attack is a certain crit).
- **Attunement** (Wizard). Every Action and Spell but Move offers the ten Elements as options (§7).
- **Grace** (Cleric). Bane Conditions do not take hold, except Curses.

**Deeds.** `Character.deeds()` gathers, without duplicates: **one Attack per equipped armament**
(or an Unarmed one), Move, the vocation's actions, the race's Action and Spell, each archetype's
Action and Spell, trait grants and the grants of whatever is equipped. An `Action` with
`spell = true` costs **Power** instead of Energy (`Entity.spend()`). A `Entity` builds its deeds once, in
`rebuild()`, so the same Attack object is picked, previewed and applied.

### The kits — `actions/kits/`, `characters/passives/`, `characters/conditions/`

Every archetype carries a passive, an Action (2 Energy) and a Spell (2 Power); every race an Action
and a Spell. Data-only abilities are `SupportAction`, `OffensiveAction` or `Passive` resources; the rest are small
scripts under `actions/kits/`. Numbers not given by the design are placeholders.

| Archetype | Passive | Action | Spell |
| --- | --- | --- | --- |
| Barbarian | Fortress: unarmored +5 Guard, Advantage on Endurance | Fury: Heavy attacks −1 Energy, +2 damage while you attack every turn | Frenzy: attacks add your Ferocity while you down a foe every turn |
| Gladiator | Tenacity: heal 2 when hit; the first fall each battle leaves you at 1 | Roar: every foe tests Instinct or is driven one area away | Arena: Advantage on everything while a foe stands adjacent |
| Knight | Mount: Move is free, +4 Guard (lapses while Dismounted) | Stance: steadfast until your next turn; each attempt refused restores 1 Power | Impetus: charge up to 4 areas, striking at ½, ¾, 1, 1¼ damage, then return |
| Paladin | Oath: protecting doubles your Guard and grants 2 Essence; an ally falling beside you zeroes it and costs 2 | Valor (reaction): take a hit meant for an ally, with +5 Guard | Judgement: ends your turn; next turn it falls on an area, adding your Essence |
| Thief | Silence: Advantage on Finesse; Move free while Hidden | Pilfer: take a foe's Sora; a lost Contest gives you away | Fortune: 2 charges of +5 on the target's next checks, stacking |
| Assassin | Lethality: a crit with a Light armament grants a free attack, chaining | Rubric: the next 3 enemies hit test Endurance or are Poisoned | Mask: Invisible until you attack, and that attack is a certain crit |
| Sentinel | Opportunity: a free attack when an enemy beside you or an ally leaves its area | Readiness: ends your turn; your next attack is doubled (+1 Power if it beats twice the Guard) | Vigilance: attacks reach every area and Advantage on Perception, until you take damage |
| Hunter | Companion: a beast strikes a Marked (or the nearest) foe at each turn start | Mark: +2 damage from every source, up to three foes | Territory: Advantage on Reflex, free movement, nothing impedes you, until you take damage |
| Mage | Cognition: Advantage on Logic; crits and natural 20s restore 1 Power | Convergence (reaction): the caster contests Volition against your Logic or the spell is cancelled | Divergence: two rays of one Element into an area |
| Arcanist | Barrier: Long-range Attacks miss you while you have Power | Rift: teleport or swap places; your next attack costs 1 less | Spark: your area becomes an Element until you end it (ending is free) |
| Alchemist | Research: potions and elixirs work a tier higher, thrown consumables keep full effect | Elixir: brew a potion into the inventory, its tier rising with level | Alteration: a failed Endurance Test turns it into a harmless creature |
| Warlock | Contract: hits drain 1 Essence, an emptied soul bursts for 20; your own 0 Essence brings the patron (Possessed: turncoat) | Malice: your first armament leaves Darkness, restores Power on crits, and cannot be trapped | Horror: a Volition Test — pass for 4, fail for 8 and 4 Essence |
| Theurge | Communion: allies in your area regain 2 Life at your turn start | Mend: restore twice your Psyche to an ally in reach | Sanctuary: an area that heals and cleanses your side each round |
| Druid | Bond: never at Disadvantage on Psyche skills | Dominion: +10 Guard for your area, and thorns for 4 | Mutation: a wild form with 4 × level bonus Life |
| Monk | Karma: damage taken is added to your next hit on that enemy, up to twice your Psyche | Palm: drive an adjacent area back to its Rearguard; a failed Endurance Test Stuns, each giving 1 Essence | Balance: immune to Conditions, and your area cannot fall this turn or the next |
| Oracle | Design: foresight — how hard each foe's declared move will land is shown with it | Presage: the next attack that would hit an ally misses | Reversal: Volition against Logic — cancel its next turn, or both lose 3 Essence |

| Race | Action | Spell |
| --- | --- | --- |
| Dreamer | Dawn: heal twice your Psyche and cleanse one Condition | Radiance: 4 + Psyche to an area, with Light (Blinded, revealed) |
| Human | Adapt: shed every Condition that is not a Curse | Improvise: regain 2 Energy |
| Faerie | Flit: move to any area with room | Starfall: 8 to one enemy anywhere, and Blinded |
| Daemon | Siphon: drain 2 Essence in reach and regain 2 | Umbra: Darkness over an area |
| Leshen | Take Root: +4 Guard and steadfast until your next turn | Overgrowth: a Thicket over an area |

All race abilities are **recommendations** (the design left them blank and asked for them), and their
blurbs say so.

### Equipment

`items/` holds the `Article` family, following the design's inventory:

| Class | Slot | What it adds |
| --- | --- | --- |
| `Armament` | Two per Character | `attribute` (Str/Dex are Physical, Int/Psy Metaphysical), `weight`, `span` (Melee or Long), `base` damage |
| `Armor` | One | `weight`, `base` Guard; Heavy costs 5 Finesse |
| `Amulet` | One | A `passive` slot and `grants` |
| `Consumable` | — | `brew` (Potion, Elixir, Tonic), the pool a potion `restores` and by how much, an elixir's `boost` |
| `General` | — | `harm` — grenades and simple goods |

Every article has `value` (in Sora), `throwable` and `grants`. **An `Item` is an article at a
`tier`, with a `count`**: equipment never stacks (each piece carries its own tier for the smith),
everything else stacks by article and tier.

```
attack damage = base + (attribute + weight bonus + melee bonus + level) × tier
                weight bonus 0 / 2 / 4 and energy cost 2 / 3 / 4 for Light / Medium / Heavy
                melee bonus 2; Long reaches any area
unarmed       = Strength, melee, 2 energy
armor guard   = base + (Dexterity | Strength | Strength × 2 + level) × tier   for Light | Medium | Heavy
```

`Character.wear(item)` returns whatever it pushes out (a third armament replaces the second; a new
armor or amulet replaces the old); `strip(item)` takes one off; `guard()` and `skill()` read the
armor. `SaveData.equip()` / `unequip()` move items between the inventory and a Character.

**Traits** (`characters/traits/`): a `TraitTree` per Character offers two `Trait`s per level from 2 to 10;
a trait has a `key`, a `level`, and may carry an attribute `boon`, a granted action or a passive. Both
trees today (`dreamer.tres`, `companion.tres`) are placeholders of +1 attribute picks, so levelling can
be exercised.

**Scars** (`characters/scar.gd`) are permanent: `-1` to one attribute. A fall in battle writes a Physical
scar (Strength or Dexterity), Essence reaching 0 a Metaphysical one (Intellect or Psyche).
`Character.doomed()` is true at `SCAR_LIMIT 3`; the fourth fall's consequences arrive in phase 8.

### Items in battle — `actions/types/use.gd`, `actions/types/throw.gd`

Both are base deeds every Character carries, and both spend from **`Battle.inventory`** (the run's
inventory, or a fresh one when the battle runs alone), so only the player's side can reach them.
Which item is used rides on the order's **option** (the article's resource path), so the HUD option
strip lists the stock by name.

- **Use** (1 Energy, own area and its neighbours): a potion restores `amount × tier` of its pool; an
  elixir lays a runtime Condition carrying its attribute `boost`; tonics are refused in battle. The
  item is spent through a `Reward` marked `lost`.
- **Throw** (2 Energy, anywhere): a **General** item (a grenade) hits everyone in the area; a
  **consumable** covers the area at half effect (`DILUTED`); a loose **armament** strikes one foe for
  its own damage, and a Heavy one needs Strength 5. The Alchemist's **Research** raises a brew's tier
  by one and throws consumables undiluted.

### Nightmares

Beyond their numbers, a `Nightmare` carries `resists` and `weak_to` (damage-kind keys: `physical`,
`metaphysical`, and an Element's key), `immunities` (Conditions that never take hold) and `loot`
(Items that fall to the party on victory, alongside the `purse` of Sora a Thief can steal first).
Every `OffensiveAction` has a `kind` (an `Attack` takes it from its armament's attribute), and
`Entity.affinity(kind)` halves or doubles the raw damage. Authored: the **Husk** resists poison, burns
for double and cannot be Poisoned; the **Wraith** turns steel aside, fears light, strikes from afar with
Chill (a Long strike on Energy, beside its Hex on Power and its Veil) and leaves a potion.
Brains: `brute`, `stalker`, `caster` and `warden` are `Tactics` weights. An `Encounter` may also list
**villains** — full Characters that fight on the foe side with their own kits — and **events**
(§11). Every Nightmare has `poise` (§8): Husk 2, Wraith 3, Colossus 5, Leviathan 8.

### The roster

`units/roster/<id>.tres` holds every authored Character; `Character.template(id)` loads one. The
A run never holds a template itself — always `copied()`, so runtime changes never touch the file.

| id | Name | Sheet |
| --- | --- | --- |
| `dreamer` | Wanderer | Dreamer Wizard Mage — the standalone stand-in for the player |
| `trevelyan`, `sharona`, `evan` | Trevelyan, Sharona, Evan | Human Rogue Hunter, Faerie Warrior Paladin, Daemon Warrior Barbarian — the starting companions |
| `adam`, `gwendolyn`, `leonie` | Adam, Gwendolyn, Leonie | Human Warrior Knight, Human Wizard Arcanist, Human Cleric Monk |
| `owen`, `morgan`, `bellanor` | Owen, Morgan, Bellanor | Faerie Rogue Thief, Faerie Wizard Mage, Faerie Cleric Oracle |
| `astraros`, `rya`, `olga` | Astraros, Rya, Olga | Daemon Rogue Assassin, Daemon Wizard Warlock, Daemon Cleric Theurge |
| `wallace`, `mistra`, `alpachol`, `erina` | Wallace, Mistra, Alpachol, Erina | Leshen Warrior Gladiator, Rogue Sentinel, Wizard Alchemist, Cleric Druid |

Every companion has a portrait in `art/portraits/<id>_portrait.png`; names and portraits are the
designer's working ones.

**For now every Character is in the game from the start**: `core/library/start.tres` lists the
dreamer and all sixteen companions, with Trevelyan, Sharona and Evan marching and the other thirteen
waiting at the tower. `GameState.new_run()` copies each. The **stranger omen** lists the thirteen and
adds one the run does not know yet (`SaveData.member(id)`) — so it only brings someone once
recruitment trims the starting roster again.

### Who the game starts with

`NewGamePanel` (`interface/panels/new_game.gd`) opens over the title's starfield on New Game and asks for **a
name, a vocation, one of that vocation's four archetypes, and one of two portraits**, previewing the
attributes and fundamentals as they are picked. `Character.dreamer()` makes the player: race Dreamer
(immortal), cognomen always **"Vanquisher of the Night"**, the Dreamer trait tree. `SaveData.lead()`
puts them at `roster[0]`, and the run is written to the first free slot at once.

**The leader is locked into the party**; anyone else may stand down at the PartyPanel. That test is
`one == save_data.leader()`.

---

## 14. SaveData and persistence

`SaveData` (`core/save_data.gd`) is both the run and the save.

| Field | Holds |
| --- | --- |
| `day`, `experience`, `tower_level` | The run's counters; experience is the party's |
| `difficulty: Difficulty` | `DAWN`, `TWILIGHT` or `DUSK`, chosen at New Game |
| `over: bool` | The Dreamer died on Dusk: the run is finished and its slot cannot be loaded |
| `roster: Array[Character]` | Everyone; `roster[0]` is the leader |
| `inventory: Inventory` | The party's shared purse and stores: `sora` and `items` |
| `found`, `cleared: Array[StringName]` | Relic and pack keys already dealt with |
| `abroad: bool`, `spot: Vector2` | Whether the PlayerBody is out in the desert, and where (x and z on the sand, in metres) |
| `pins: Array[Vector2]` | The marks the player has set on the Map page, in the same world metres |

**Levelling is the party's.** `party_level()` turns the shared `experience` into a level (each level costs
`LEVEL_STEP 100 × level`, capped at 10), `toward()` is the progress into the next, and
`pending(one)` how many levels a Character still owes. `Character.advance(trait, archetype)` takes
one: the level rises, the chosen `Trait` is kept, and at level **5** a second `Archetype` joins, kit
and all. `Character.choices()` offers the two traits of the next level. `reborn()` is the Tonic of
Rebirth: traits and the second archetype go, and the levels are taken again. Recruits arrive at
level 1 and owe the difference, so the player picks their traits.

**Difficulty never touches a stat.** The three modes change **only what a fall costs** (the table
below). What makes a fight harder is **which foes are in it** — every encounter is authored by hand,
and a Husk is a Husk wherever it is met. There is no scaling by distance from the tower and none by
mode: nothing multiplies a Nightmare's Life or damage at runtime. `BattleRequest.against()` carries
only the encounter, its key, a seed seeded from that key and the day, so the same pack on the
same day replays identically, and where everyone stood when it was met (for the walk-on).

An earlier version graded encounters by how far out they were met. It is gone: harder ground is made
by placing harder encounters on it (ROADMAP §4).

**Death and difficulty.** `SaveData.apply_result()` sends every fall (Life 0) and every break (Essence 0) through
`_wound()`, which follows the difficulty (names and lines in `SaveData.MODES` / `MODE_LINES`):

| Difficulty | A companion falls | A companion's fourth fall | The Dreamer's fourth fall |
| --- | --- | --- | --- |
| **Dawn** | Takes a scar | Nothing more; nobody dies | Banished: the battle ends and they wake at the tower |
| **Twilight** | Takes a scar | **Lost for good** | Banished |
| **Dusk** | **Dies at once** | — | **Dies**: `BattleResult.perished`, `over` set, Game Over |

A fled battle (`BattleResult.fled`) settles like a loss that costs nothing: pools are kept, falls still
scar, and the party stays out in the world.

A break of the mind always scars (a companion on Dusk dies of Life reaching 0, not Essence). The lost
are removed from the roster and listed in `BattleResult.lost_forever`. On Dusk the battle lets a fallen
companion sink like a Nightmare (`Battle.permadeath`) instead of lying unconscious. **Game Over**: the
ResultScreen reads "Game Over", its button returns to the title, and the run is saved with `is_over`
set, so the slot shows "*leader* fell on day *N*", Continue and Load skip it, `GameState.load_slot()`
refuses it, and a New Game may claim it once no slot is empty.

API: `leader()`, `lead(one)`, `member(id)`, `party()` (roster filtered by `in_party`), `enlist(one, wanted)`
(caps at `PARTY_SIZE 4`, refuses to bench the leader), `farsighted()`, `raise_cost()` / `may_raise()` /
`raise_tower()` (`level × 32` Sora), `rooms(all)`, `stow(key, article)`, `equip()` / `unequip()` /
`bearer_of()`, `advance_day(rolls, omens)` (a day passes and everyone is fully rested), and
`apply_result(result, battle_request, rolls)`.

`apply_result()` is the battle's only write-back: everyone keeps the Life, Power and Essence they ended on;
the fallen take a Physical scar and come out at 1 Life; the broken (Essence 0) take a Metaphysical scar;
a win adds the encounter's and the slain Nightmares' experience to the party, records the pack key as
cleared and banks the Sora (the encounter's plus each slain Nightmare's); a loss sets `abroad` false, which sends the party home.

**Where the party stands.** The world sets `abroad` when it loads and writes `spot` every physics
frame while the leader walks, so a save made anywhere in the sands comes back to the same place.
Entering the tower, resting and a defeat clear `abroad`, which brings the party back at the door.

### The save file

`user://saves/slot<N>.json`, `VERSION = 6`, storing only what cannot be derived:

```json
{ "version": 4, "day": 5, "experience": 120, "sora": 72, "tower": 3,
  "difficulty": 1, "over": false,
  "found": ["shard_dune"], "cleared": ["husks_east"],
  "abroad": true, "spot": [26.0, -12.5], "pins": [[-30.0, 20.0]],
  "inventory": [ { "path": "res://items/library/life_potion.tres", "tier": 1, "count": 2 } ],
  "roster": [
    { "id": "dreamer", "name": "Roberto",
      "face": "res://assets/textures/portraits/player_male_portrait.png", "gender": 1,
      "race": "res://characters/races/dreamer.tres", "vocation": "res://characters/vocations/cleric.tres",
      "party": true, "level": 1, "hurt": 0, "spent": 0, "strain": 0,
      "archetypes": ["res://characters/archetypes/oracle.tres"], "traits": [],
      "armaments": [ { "path": "res://items/library/light_focus.tres", "tier": 1, "count": 1 } ],
      "armor": null, "amulet": null,
      "scars": [ { "name": "Broken mind", "attribute": 3 } ] },
    { "id": "gwendolyn", "party": true, "level": 2, "hurt": 5, "spent": 0, "strain": 2,
      "archetypes": ["res://characters/archetypes/paladin.tres"], "traits": ["knack_2_1"],
      "armaments": [ { "path": "res://items/library/medium_blade.tres", "tier": 2, "count": 1 } ],
      "armor": { "path": "res://items/library/medium_armor.tres", "tier": 1, "count": 1 },
      "amulet": null, "scars": [] } ] }
```

**The Dreamer is stored in full** (name, face, gender, race, vocation) because the player made it. **Everyone
else is relinked by `id`** from `units/roster/<id>.tres`, and only their mutable state is laid over the
copy — including equipment, which replaces the template's starting kit. Archetypes and articles are
saved by path, traits by key within the Character's tree. **A missing key keeps whatever the
template gave** for equipment, so a save that never stored a slot does not strip it.

**Older saves are carried forward, not refused.** `_migrate()` walks a ladder one version at a time
from `OLDEST` (2) to `VERSION`, each step a small named function that fills in what its format never
had — `_from_two()` reads `fragments` as `sora` and a `satchel` as the inventory and gives every
record its empty `archetypes` and `traits`; `_from_three()` supplies `pins`, `abroad`, `spot` and the
three per-character counters; `_from_four()` rewrites every stored `resource_path` — the articles,
the archetypes, the race, the vocation, the portrait — to where the regroup moved the file, reading
one `MOVED_FOLDERS` table, and touches only keys a record actually has so it can never strip gear
nothing stored; `_from_five()` gives the Dreamer the gender of the face picked for them, the only
choice of it the game made before there were models. Anything older than `OLDEST`, or newer than `VERSION`, is still
**refused** rather than half-read, and each step pushes a warning so a carried save is visible in the
log. The pre-v4 steps are written from the known renames and have no real files to test against —
what is proven is the ladder itself, and that from here on a format change is a step, not a wipe.
The title's slot line reads "*leader*, day *N*". A new game claims its slot the moment the leader is made, and resting at the tower saves over
it.

---

## 15. The overworld — `world/`

`overworld.tscn` is one 3D scene on a heightmap terrain (§15a); Roberto's terrain replaces the
placeholder desert by replacing one file.

```
World (Node3D)
├── Night (world/night.tscn)         the sky shader, the moon and a faint fill light
├── Terrain (world/terrain)          the heightmap ground and its collision (§15a)
├── Sea (world/terrain/sea.tscn)     the sea round the island, a WaterBody, and its shore (§15a)
├── Inland (Node3D)                  the pools (pool.tscn) and the river (river.tscn), WaterBodies
├── Ripples (WaterRipples)           the rings and foam bodies leave on the water (§15a)
├── Surf (world/terrain)             the waves crashing on whoever stands in them, and on rock (§15a)
├── Growth (BranchingGrowth)         the blue grass spreading from the Tower over the sand (§15a)
├── GrassField (world/terrain)       the Tower's blue grass, laid round the camera (§15a)
├── Meadow (GrassField)              green grass wherever life is painted on thick (§15a)
├── Vegetation (world/terrain)       weed in the river and seagrass offshore (§15a)
├── Boulders (world/terrain)         the stones fallen round the rock formations (§15a)
├── GrassBend (world/terrain)        where walkers have pushed the grass aside (§15a)
├── SandMarks (world/terrain)        the prints feet leave in the sand, their puffs and grains (§15a)
├── DeepSeaGuard (world)             what rises against a swimmer out over the deep sea (§15a)
├── Dust (world/dust.tscn)           motes drifting around the leader, hidden during a fight
├── Camera (Camera3D, WorldCamera)   the fixed, angled follow camera
├── Actors (Node3D)
│   ├── Tower (StaticBody3D) + Gate (Station) + Home (Marker3D)
│   ├── PlayerBody (CharacterBody3D)
│   ├── FollowerGroup (Node3D)              spawns the followers
│   └── Pack1..3, Relic1..4
├── Battle                           only while a fight is staged
└── Trail (CanvasLayer)              day, Sora, inventory count, interact prompt, the corner map
```

- **`WorldCamera`** (`world/world_camera.gd`) follows a target at a fixed `angle` (36° below the
  horizon), `bearing` (45° around) and `distance` (30 m, FOV 26° — narrow, so the view stays close
  to flat and bodies at the edges do not lean), easing toward it. **One framing serves every
  place** — the sands, the tower hall, the loft — read from `world/framing.tres` (`CameraFraming`),
  so tuning it tunes them all and no scene can drift from the rest; an optional `bounds` rectangle keeps
  its focus inside a room, which the tower uses. It takes no input: the frame is authored, as in
  Hades. `yaw()` is the bearing in radians, which the world also turns its battles by.
  **It also clears its own view**: `_cloak()` casts rays from the camera to the leader's feet,
  chest and head and a little to either side (`VEIL_SPOTS`, up to `VEIL_DEPTH 3` bodies deep
  each) and eases whatever it finds to `transparency 0.8`, easing it back only once the way has
  been clear for `VEIL_LINGER` (0.75 s) — so a tower, a rock or a wall never hides the party at
  this angle, and walking along the edge of one never fades it in and out at every step, which
  flashed the ground behind a tower as big as the view.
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
  eased toward `speed 6` m/s. `shelter(time)` makes it untouchable for a moment, `touchable()` is
  what the packs ask, and `set_sight_range(farsighted)` widens the reach packs and relics are seen at.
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
  for a second, and one left more than `LOST 28` m behind catches up at its slot. Circling a rock
  formation's cliff, the old seek-and-push left a follower 48 m behind for most of the walk; now
  none strays past 3.2 m (the world probe checks it).
- **They are not twitchy.** Following has hysteresis: a follower starts walking only when its slot is
  `SETTLE 0.6` m away and stops again within `REST 0.25` m, so a step by the leader no longer
  shuffles the whole line.
- **Everyone faces where they walk.** `Walker._turn()` eases the body's yaw toward its motion every
  frame, and `floor_snap_length` keeps them on slopes, so the tower stair can be climbed.
- **The map.** `WorldMap` (`interface/world/map.gd`) draws one **pre-rendered aerial image** of the
  whole island (`assets/textures/placeholder/world_map.png`) and paints marks on it from world coordinates.
  **The corner map follows the party** (`follow`): the leader stays at its middle and the sheet
  slides under them, showing `view_span` (160 m) of the island, clipped to the corner; the pause
  menu's Map page shows the whole sheet.
  **The sheet is turned to the camera**, because the Eye looks along a 45° bearing and a north-up map
  would send the player diagonally: it is rendered by an orthographic camera pitched −90° and yawed
  to `WorldCamera.bearing`, with the moon's shadows off so the sheet carries no sun, `size` 512 m
  (the island and a band of sea round it) at 1024². `WorldMap.turn` (45°) and
  `WorldMap.span` (512 m) repeat that same transform, so `to_pixels()` and `place_of()` convert both
  ways and **right on the screen is right on the map**. Re-render it with a throwaway probe whenever
  the ground or the night changes, hiding whatever stands or is gathered (packs, relics, the party,
  the dust), the HUD, the pause button and the vignette, with the fog off and every water's glitter,
  gloss, sheen, wind and swell at 0 (from straight above, the moon's reflection covers a quarter
  of the sea, and ripples would freeze into the picture): the sheet
  shows the relief
  and the tower and the rock formations, and the marks carry the rest. The world feeds it every frame
  (`Overworld._map_marks()`): the Tower, every pack, every relic still out there, and the party.
  The same control fills the **Map page** of the pause menu, where `pinning` is on: clicking the
  sands drops a pin, clicking a pin lifts it, and the pins live on the run (`SaveData.map_pins`,
  saved). Elden Ring's "find the map fragments" comes later; today the whole sheet is shown.
- **`EnemyGroup`** (`world/enemy_group.gd` and its scene, the overworld's `Pack1..3`) carries an `Encounter` and
  a `key` and never moves: it stands one `Avatar` for every foe of its encounter (`figures`, the
  Nightmares then the villains, tinted and scaled by stature, a villain dressed as its Character),
  laid out in the rows they will fight in — Vanguard in front, Rearguard behind, Flanks out to the
  sides. Inside `notice_range` (16 m) its figures turn to face the leader; inside `trigger_range`
  (10 m), when the leader is `touchable()` and the pack is armed, it emits `engaged`. A pack the party
  fled is `disarm()`ed and re-arms only once the leader is `REARM_MARGIN` (2 m) past its reach, so a
  party that got away is not caught again where it stands. Its figures have no collision.
- **`Pickup`** bobs and turns over the sand with a small light, and is gathered once by key, putting
  its `Article` in the inventory.
- **`TowerStation`** (`world/tower/tower_station.tscn`) is an `Area3D` reach box with a tinted plinth and a floating
  name; the world's tower door hides both.
- **Sight.** Packs and relics fade in within the PlayerBody's `reach` (24 m, or 36 m with a
  farsighted class in the party) over an 8 m band, and out beyond it.
- **Bounds.** There are no walls anywhere, visible or not. The island is ringed by the sea; the
  party can wade out and swim, and what stops them going far is shown, not blocked: out over the
  deep sea something vast circles closer and strikes (§15a).
- **Every body is a `Avatar`** (`characters/avatar.tscn`), the same stand-in the battle uses.

**Battles happen on the pack's spot.** A pack engaging:

1. freezes the PlayerBody, takes the bearing and holds the sands still (`Actors` is disabled, so
   nothing walks, bobs or triggers);
2. `SceneManager.swap()` fades to black and `_host()` instances `battle.tscn` with `hosted`, on the
   pack's spot, turned to the bearing; the walkers, the pack, the Trail and whatever stands on the
   court (props, relics, another pack) are hidden, and everyone walks on from where they stood;
3. the battle's camera takes over and the fight runs exactly as it always has;
4. on `dismissed`: a banishment travels to the tower; a defeat (`abroad` false) reloads the world
   with the party at the door; a win cuts back — the stage is freed, the beaten pack removed,
   everything shown again, the parade re-formed, the Eye made current, and the PlayerBody granted a
   2 s respite (6 s, and the pack disarmed, after an escape).

**Choosing the bearing.** The court is centred on the pack and turned so its local +x — the foes'
side — runs from the leader to the pack (`Overworld._approach()`). When the ground that way is not
**usable and gentle**, it turns a sixteenth of a turn at a time either way, out to an eighth, and
takes the first bearing that is; failing that, the gentlest usable one. A court is **usable** when
it stands on ground at least `SHORE_MARGIN` (0.3 m) above every water (`Overworld._dry()`: the
`is_dry()` of the sea, each pool and the river) and **gentle** when it lies within `COURT_RELIEF`
(1.5 m) of its own level with nothing under it steeper than `STAGE_STEEP` (35°). Only the court is
asked, since nobody walks the march lanes past it any more. Whatever overlaps it on the World and
Roamers layers (`_blockers()`, a shape query as tall as any relief, which cannot find the ground
because the terrain is on its own layer) hides for the fight. The terrain probe checks every
authored pack from eight directions, so a pack Roberto places where no court fits is caught
before it is played. Only a pack standing somewhere wet falls back to `_clearing()`, which
searches eight directions every 4 m out to 48 m for the nearest usable, gentle spot. Nothing is
levelled for the fight (§15a).

Collision layers, named in `project.godot` and once in code, in `PhysicsLayers`
(`core/physics_layers.gd`), so no script spells a bit by hand: **1** World (the tower and its
floors), **2** PlayerBody, **3** Roamers, **4** Followers, **5** Pickable (residents, for the mouse),
**6** Ground (the terrain and the shore, §15a). Walkers mask World and Ground; station and relic
areas watch the PlayerBody only. `GroundRay` (`core/ground_ray.gd`) is the one ray anything casts
to find the ground under a point — a battle's units, borders and camera — so a fight stands on
whatever the Ground layer holds.

---

## 15a. The terrain — `world/terrain/`

**The ground is one heightmap.** `Terrain` (`world/terrain/terrain.gd`, `terrain.tscn`) builds
everything from its `heightmap`: a float EXR in metres, centred on the tower,
`world/terrain/height.exr`, **1201 × 1201 samples at `pixel_size` 0.5 m** today (600 m a side). What
makes a good one — format, orientation, the rules the game relies on, and how to export from
Blender or a terrain tool — is `documents/TERRAIN.md`, written for Roberto. The placeholder island
is written into that same file by `world/terrain/placeholder_desert.gd`, a headless script taking
about 11 s, so replacing it is replacing a file.

**The ground map.** Beside the heightmap lies `world/terrain/ground.png` (`Terrain.ground_map`), an
image of the same size saying what covers the ground: **red is rock** whatever the slope, **green
is damp sand**, **blue is how alive the ground is** — lush soil from 0.75 up, dry dirt and
gravel round 0.3, sand under about 0.1, and grass (the `Meadow`) from 0.6 up; alpha is free for
whatever Roberto's map brings. **This island is a desert of white sand**: the generator bakes blue
only into the river's bed and a couple of metres up its banks (`SOIL_REACH`), at half life
(`SOIL_LIFE`: soil, never grass), and none round the pools. Anything more is painted (below). It
fixes
what slope alone could not: a rock formation's crest and foot are gentle enough to read as sand, so
by slope a formation was rock sandwiched between sand. The sand shader reads it (`ground_on`),
breaks the rock's edge up into scree, and darkens damp sand toward wet. The blue turns the sand
to dark, clumpy soil the violet of the rock where it is lush, to dry dirt strewn with gravel
where it is less so (its edge broken up where the sand swallows it), silt on the beds
themselves, and a `GrassField` without a mask of its own would grow grass on it. **Its
mips are a neighbourhood**: read at mip `stone_reach` (4.5, about 11 m) the red says rock is near,
and stones lie strewn round it, thinning with the distance and gathered in patches a few metres
across (`strewn_stones()`, two sizes, one oval dome to a cell; `stone_patch`), with `Boulders`
standing the bigger ones as meshes. The damp could not stand in for the blue: a resize or a mip of it keeps its edge
sharp, so "near the water" reached only a metre or two past the bed. It is imported **lossless, with mipmaps** (`ground.png.import`): a compressed
splat bleeds.

**Painting the ground.** The ground map is painted in the editor with the **ground painter**
(`addons/ground_painter/`, an `EditorPlugin` enabled in `project.godot`), after the painterly
terrain a Godot user shared, whose splat map is painted live and read through noise. With the
Terrain node selected, a bar in the 3D view's toolbar switches painting on and picks the layer
(rock, damp, life, the free fourth), the brush's size, strength and hardness, and erasing. A drag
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
world as the tower is (a `StaticBody3D` on the World layer, so the veil fades them); the
formations in the heightmap and `Boulders` round them are placeholders until they come.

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
- **The collision** is one `StaticBody3D` holding a `HeightMapShape3D`, in the group `sand` (for
  footfalls) on physics layer **6, Ground**. A heightfield's samples are one unit apart, so its
  heights are divided by the pixel size and the shape scaled back up — in one call,
  `update_map_data_from_image()`, rather than a loop over 1.4 million heights.
- **The queries** — `height_at()`, `ground_at()`, `mean_height()`, `unevenness()`, `steepest_under()`,
  `lowest_under()`, `contour()` — read the same heights bilinearly on the CPU.

**Reading the file.** The EXR is imported as a `Texture2D`, **VRAM Uncompressed, no mipmaps**
(`height.exr.import`), and read back with `get_image()`: an exported game carries no EXR decoder,
and a 16-bit PNG would arrive as 8-bit, 256 terraces. The terrain makes its own mipmaps. The whole
build takes about 50 ms at 1201², measured.

**The camera the ground is chosen for is read from `get_camera_transform()`**, the transform it is
drawn from, never its node's. An interpolated camera reaches a new place a frame late, and
`get_frustum()` follows the drawn transform: read from the node, a camera made current outside the
physics step had half the island culled for good, because its node never moved again to trigger a
new choice. The game's own cameras are not interpolated; the terrain probe checks one that is.

**The waters are open.** Every water is a `WaterBody` (`world/terrain/water_body.gd`): one sheet
drawn by `assets/shaders/water.gdshader`. **The sea** (`sea.tscn`) has no edge and stands at −3 m.
**A pool** (`pool.tscn`) stands at its own level, and its shape is its basin's: the water shows
wherever the ground dips under its level inside an elliptical patch, `size` across, and nowhere
past it. **The river** (`River`, `world/terrain/river.gd`) is a `WaterBody` whose sheet is a ribbon
laid along a `course` (a `Curve3D` whose points sit on the surface of its water, so it runs
downhill to the sea), carrying its current in the ribbon's second UV; it overrides where it covers,
how high its water stands at a spot and its extent, and shares the rest. Where it comes down to
`mouth_level` it gives way to the sea, whose sheet is drawn a hair over its own. Every sheet stands
a few centimetres over its water, so the ground's triangles never pierce it and the shader's smooth
waterline shows. Every water joins the `waters` group, and `WaterBody.deepest_at()` tells anyone
how deep the water is over a spot.

- **The water is clear.** It reads the image already drawn under it (a screen texture) and the
  depth there: what lies beneath is bent a little by the waves (`refraction`), dimmed by the water
  the moonlight came down through (`light_path` of the depth) and the water the eye looks back up
  through, red first (`murk`, 0.3 / 0.14 / 0.09 a metre), so the bed sinks gradually into a deep
  blue glow of scattered moonlight (`deep_glow`) rather than into black, and the moon's caustics
  play faintly over a shallow bed. A walker's legs show through it; the bed shows near the banks
  and fades toward the middle. The terrain's heights still say where the water has depth at all,
  which draws the waterline.
- **It gives back what stands over it.** Each reflected ray is traced through the image already
  drawn (`traced()`, 12 growing steps and 3 to narrow the crossing), so whoever wades in it, the
  banks and the rocks show in it, wobbling with its waves; where the trace finds nothing, the sky
  is given back (`night_sky.gdshaderinc`), and its stars are a second pass (`water_stars.gdshader`).
  How much it reflects is the Fresnel term with a floor (`mirror`,
  0.6), held well up even in a gust, which blurs a reflection rather than erasing it; the trace
  follows a nearly calm facing (`mirror_bend` 0.15), so a wader's reflection reads as them and not
  as a second, darker shadow beside the one on the bed. A star sits still:
  it is found from a calm facing and goes out where a gust breaks the surface.
- **The coast is not a fence.** The beach does not stop at the water: the sand runs on under it
  as a shelf, a few steps to 30 m wide round the island, easing down to 0.9 m deep at its edge
  (`SHELF_DEPTH`, `SHELF_EASE`), wadeable all the way, and the seabed leaves it over a 12 m drop in
  places and a 40 m slope in others (down to 8 m), then falls away over 45 m to the deep floor at
  −22 m. The surf breaks on a reef edge here and spills over a long shallows there, and seagrass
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
  `set_mask()` before it lays itself — on this island, the Tower's blue grass
  (`world/terrain/flora/tower_grass.tres`), and nothing else. At load the field cuts the land into
  2 m tiles and notes each one with any grass in it (from the mask, or from a mip of the ground map
  that averages a tile's pixels, so a thin line is never missed), by 16 m blocks with their lowest
  and highest ground. Whenever the camera moves a metre or turns, it draws the tiles of the blocks
  in view: those within 42 m with a dense mesh (96 blades a square metre, two segments each),
  those from 36 to 100 m with a quarter as many, wider blades of one segment, the two handing over
  by dithering on opposite patterns. Every tile draws the same mesh, blades spread evenly over it;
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
  it again over a map just painted. Two stand in the overworld: `GrassField`, the Tower's blue
  grass (`masked_only`), and **`Meadow`**, green grass (`world/terrain/flora/grass.tres`) from 0.6
  of the life, which grows nothing on the island as generated and grows wherever Roberto paints
  life on thick. A green meadow over the river's banks was built and taken off this island at his
  word; it and its soil were not the desert's look.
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
  near and far, since only the water knows where they may stand. A weed is laid downstream and
  wavers; seagrass sways back and forth with every wave (`tide_clock`). `roots` keeps every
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
- **Boulders lie round the formations** (`Boulders`, `world/terrain/boulders.gd`): small stones and
  big blocks on each formation's talus, thinning out onto the sand where the ground map's red at a
  coarse mip says rock is near. Six shapes are made at load the way a stone breaks — a lumpy ball
  cut flat by a few fracture planes, so its faces meet in hard edges — then turned, tipped, sized
  (0.18 to 2.4 m) and sunk into the ground by a seeded luck. The small ones are one `MultiMesh` a
  shape; the big ones (from 0.9 m) are bodies of their own on the World layer, so walkers go round
  them and a fight staged over one hides it like any prop. They wear the formations' own stone
  (`Boulders.stone_paint()`: `assets/shaders/rock.gdshader`, the same `rock.gdshaderinc` the
  ground's rock uses, laid in the world, with every `rock_` value the ground's material carries
  copied over), so a boulder matches the cliff round it. `stones`, `blocks` and `spots` are kept for
  the probes.
- **Waves crash on whoever stands in them** (`Surf`, `world/terrain/surf.gd`). The sea runs its
  own clock (`WaterBody.tide`, handed to every shader as the `tide_clock` global) and the water
  and the sand draw their waves by it, so a script can know exactly when a crest reaches a spot:
  `WaterBody.wave_at()` works out the same wave the shader draws, from the same shore field and
  the same noise (`ShaderNoise`, `world/terrain/shader_noise.gd`, the shaders' sine-free hash
  ported to GDScript). When a crest reaches a body standing 5 cm to 1.6 m deep, spray is thrown
  up round it (`Spray`), a ring and its foam are pushed out, and a splash is heard, as hard as the
  wave has broken there (`crashed` says so, for the probes). **And on rock**: the sea finds every
  spot where the ground rises out of it steeper than 0.6 (`WaterBody.steep_waterline()`, off the
  shore field), and the waves crash there too, higher, within 60 m of the camera. The placeholder
  coast is all beach and has none; the terrain probe cuts a cliff into the heights to check it.
- **The wind** is three global shader uniforms (`wind_heading`, `wind_speed`, `wind_gusts`, in
  `project.godot`'s shader globals, read through `assets/shaders/wind.gdshaderinc`), so the water
  and the sand turn together. It blows in gusts: patches tens of metres long carried downwind at its
  speed, with lulls between them. It shows only in what it moves. On the water, gusts raise a short,
  uneven chop (three sizes of simplex noise stretched across the wind, `wind_slope()` — value noise
  shows its square cells and a few summed sine trains weave into a lattice), and the lulls lie
  like mirrors; the sea adds a long-crested swell. On the sand, the ripples creep slowly downwind
  and a faint shimmer of hopping grains runs over their crests where a gust passes.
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
  `FLOAT_DEPTH` under the surface at a swimmer's pace, its body laid along the water
  (`Avatar.set_swimming()`, which plays a `swim` clip once one is there and kicks with the walk
  until then), and stands again where the bottom rises. The river is deepest in its middle, head
  and shoulders deep, and can be waded across anywhere; the oasis's middle is swum. No pack stands
  in water, so the only fight at sea is the deep sea's own.
- **What stops a swimmer is shown, not a wall** (`DeepSeaGuard`, `world/deep_sea_guard.gd`, the
  fiction's Leviathan). While the leader swims over sea deeper than 17 m — well out past the
  drop-off, most of the way down the deep slope — a vast shadow circles
  them, nearer and plainer to see, stirring the water; turning back lets it sink away, twice as
  fast as it came. After four seconds out there it strikes: the fight is staged where they are, on
  the water itself, which a floor on the Ground layer holds up for as long as it lasts, against a
  placeholder Nightmare built to be all but unbeatable (`world/library/leviathan.tres`). A loss
  sends the party home as any loss does; fleeing or winning brings them round in the shallows
  toward the middle of the island, and it comes again whenever they swim back out.
- **What it costs**, measured at 1080p with vsync off: the clear, reflecting water about 1.4 ms a
  frame wherever a large pool fills the view (a fixed cost of the transparent pass and its screen
  read, measured part by part: the reflection trace, the caustics and the blur each cost nothing
  that shows), the sand's prints and ripple creep under a millisecond everywhere. Long frames of
  25–40 ms appear with vsync off, but the previous commit shows the same on this machine: they are
  its frame pacing, not the water.

**Physics runs on Jolt** (`physics/3d/physics_engine`), switched from Godot's own engine when the
island grew: 40% less physics time a tick, measured, with the heightfield and the shore walls, and
the whole suite passing unchanged.

**The Ground layer.** The terrain is kept off the World layer on purpose: the camera's veil (§15)
fades every mesh of a World body between the eye and the leader, which would fade the whole ground,
and the arena's blocker query would find the dunes themselves. Walkers mask World and Ground
(`Walker.FLOOR_MASK`); the veil and the stage search mask World only.

**Props are markers.** The world sets every child of `Actors` — packs (and each of their figures),
relics, the tower,
its gate, the home marker — down on the ground under its authored x and z (`Overworld._stand()`),
and a saved `world_position` comes back at the ground's height, so the save format did not change.
Nothing in `overworld.tscn` has to know a height.

**It runs in the editor.** `Terrain` and `WaterBody` are `@tool`s, so the relief and the water show under
the props while they are placed, the patches following the editor's own camera. Their pieces are
internal children, never saved into the scene, and the terrain rebuilds when the heightmap is
reimported.

**Battlefields follow the ground.** Nothing is levelled for a fight, and nothing about the world
changes while one stands. The world stands the stage at the mean height of the ground under its
court, on the pack's spot at a bearing it chose to be dry and gentle (§15), and then everything on
the stage finds
the ground under itself through `GroundRay`: each area's border is a sheet draped over the ground in
0.5 m cells (only the band along its line is built), a hazard's ground pass drapes over its whole
area in 1 m cells, a unit walking from spot to spot keeps its feet on the ground under its path
(`Entity.stand_at()` steps along it every frame, so the walk-on crosses a dune rather than cutting
through it), its ring tilts to lie on the slope, and the battle camera never sits less than a metre
over the ground (a shoulder shot on a dune can put its seat inside the rise behind). What the areas
mean — reach, adjacency, capacity — does not change: a court on a slope plays exactly as one on the
flat. It is the ground floor of ROADMAP §4's battlefields that differ.

**A see-through hole.** At the Hades angle a mesa hides whoever stands close behind it, and the veil
cannot fade the ground. `Terrain.see_through()` samples the heights along the line from the eye to
the leader's chest, 32 steps; when the ground rises above that line it eases open a dithered hole
around it in the sand shader — only ground between the two, and only above the leader's feet, so the
sand they stand on stays. A fight shuts it (`close_view()`). At 42° it takes something over about
3 m right in front of the party to trigger it.

**Flat, for a battle alone.** With no heightmap the terrain is one sheet of the same sand to the
horizon over a `WorldBoundaryShape3D`; that is what `battle.tscn` stands on when it runs alone.

---

## 16. The tower — `world/tower/`

A 40 × 20 m hall on two floors, with four `TowerStation`s and the roster milling about as `Resident`s (hovering one shows
its sheet in the `Tooltip` card). The far walls (north and west) stand 6 m tall; the near two are low
curbs so the camera sees in, the Hades way, while all four still collide. A dark interior
`Environment` and one warm directional light replace the night. The same `PlayerBody`, `FollowerGroup` and
`WorldCamera` walk it — the Eye closer (33 m) and held inside the hall by `bounds`. Residents are `Avatar`s
tinted by class, picked by the mouse through `Viewport.physics_object_picking`, which the tower turns
on while it is loaded and off when it leaves.

**Talking.** Each `Resident` has a 2 m `Near` sphere; walking into it offers "E    Talk to *name*"
(a station, when both are in reach, wins). Interact freezes the PlayerBody, holds the resident facing
him, and opens the `Conversation` with the leader and that Character's `talk()` (§17a); closing it
lets both go.

| Station | Opens | Does |
| --- | --- | --- |
| **PartyPanel** | `PartyPanel` panel | Choose who marches: leader + 3, the leader locked in |
| **TowerPanel** | `TowerPanel` panel | Spend Sora to raise the tower; lists the floors it has opened |
| **RestPanel** | `RestPanel` panel | Rest until morning — advances the day, mends, rolls an omen, and saves the run by itself (there is no Save button here; saving lives on the System page) |
| **Gate** | — | Back to the desert |

**Days move only here.** `SaveData.advance_day()` rests everyone and draws a weighted `DailyEvent`;
`GameState.advance_day()` applies it and returns the line the RestPanel prints. Authored omens: *A quiet
night* (weight 2), *A stranger arrives* (weight 1, brings one of the thirteen recruitables the run does not have yet), *Wind-bared
shard* (weight 1, +8 Sora).

**The floor above is a scene, not a climb.** Walking the party up a ramp inside one room fought the
camera, the walls and the mouse picking at every turn, so the **stair is a door**: a fifth `TowerStation`
(`Sort.STAIR`) on the hall's grid that travels to `world/tower/loft.tscn` (`SceneManager.LOFT`), and an
identical plinth up there that brings you back. `GameState.doorway` remembers which door you came
through, so arriving in the hall puts the party beside the stair rather than at the entrance. The
plinth's own words are the gate: below `Tower.UPPER_LEVEL` (2) it reads "Raise the tower to open the
floor above" and refuses, and `_open_floors()` re-letters it the moment the TowerPanel lifts a level.
`TowerLoft` (`world/tower/loft.gd`) is a small scene of its own — the same `PlayerBody`, `FollowerGroup`, `WorldCamera` and
`WorldHud`, one station, bare stone and a sign — so furnishing it later is scene work, not geometry
surgery.

**The hall is on a grid, and the grid is invisible.** `TowerGrid` (`world/tower/tower_grid.gd`) is the one place the
tower's `CELL` (2 m) lives: `snap()`, `cell_of()`, `cell_to_world()`, `within()` and `posts()`. A cell is
**centred** on a multiple of the cell size, so every station, the stair, the gate and the commander's
start land exactly on one (the tower probe asserts it), and `TowerGrid.posts()` lays out the residents'
places two cells in from the walls, skipping anything within `KEEP_CLEAR` of a plinth. Nothing draws
it — it is a placing rule, not decoration. This is the bed for the decorating feature later: objects
will land on the same cells.

**Residents keep a post and a habit.** Each one is handed a grid post of its own (`Resident.setup`),
and the day decides whether it **stays** there or **walks about** near it (`ROAM_ODDS 0.4`, seeded
from `save_data.day`, so the tower looks different from one morning to the next and the same on a
reload). A resident that stays faces the middle of the hall; one that roams wanders within
`ROAM_REACH` and never leaves the grid.

**Facilities** (`TowerFloor`) are floors the tower opens at a level: Second (2), Third (3), Fourth (4) —
placeholders waiting for what goes in them.

---

## 17. Interface — `interface/`

| Piece | Where | Shows |
| --- | --- | --- |
| `BattleHud` | Battle | The party cards, the command menu (below), the option strip, the exact preview, the reaction prompt, and the right-hand column — Round, the battle log and the `BattleMinimap` mini-map, one width, one padding. Plus the turn queue across the top |
| Turn queue | Battle (`BattleHud._chip`) | One entry per unit in initiative order: a boxed square portrait with that unit's Life bar under it, and its Condition markers **below the box**, so a unit carrying nothing leaves no empty strip. Rebuilt after every action, not only when the queue changes, so the bars follow the fight |
| Battle log | Battle (`BattleHud.tell`) | The last four things that happened, above the mini-map and exactly as wide, scrollable back through the last sixty. **Every entry is one row** — a long one is trimmed with an ellipsis rather than wrapped, so the box never reflows while it is being read. The centred `Banner` keeps only the turn announcement, which is the one line that wants to be transient |
| `WorldHud` | World, tower | Day, Sora, inventory count, and the interact prompt |
| `Tooltip` | Tower | Hover card for a Character; the battle dropped it, the target list and the plates say it all |
| `ResultScreen` | Battle | Victory or Defeat, rounds, foes down, Sora won, fallen, who returns, goals |
| `PartyPanel` / `TowerPanel` / `RestPanel` | Tower | Party, upgrades, rest |
| `NewGamePanel` | Title | Name, vocation, archetype, portrait, difficulty (Dawn, Twilight, Dusk with its line), and the resulting sheet |
| `Conversation` | Tower | The Hades-style dialogue (§17a) |
| Command menu | Battle (`BattleHud`) | A list down the left, **as wide as a party card**: **Move · Attack · Action · Spell · Item**, each opening that group's deeds with their cost, then **Back**. A group holding one deed (Move) aims it at once; entries grey out when the runner is busy or nothing can be targeted. W/S and the arrows walk a cursor, `select` (E or click) takes it and `cancel` (Q) steps back. **End Turn stands beside the menu**, separate from it, and **Escape sits beside the turn order** at the top, with the acting character's **name** on the other side of it. `Entity.GROUPS` names the groups and `Entity.group_of()` sorts the deeds |
| `PartyCards` | Battle (`interface/battle/party_cards.gd`) | The party along the bottom left: portrait, name, Life bar and pools (energy, power, essence, guard) for **every** marcher. The one the camera watches always **leads the row at full size** with a gold edge; the rest follow smaller and dimmed, sliding into their new places when the watch moves. Whoever is acting keeps a white edge wherever they sit |
| `TargetList` | Battle (`interface/battle/target_list.gd`) | The target list, top right: **only** what the deed can reach — units with their Life and where they stand, or areas. It takes focus the moment a deed is picked, on the **nearest** target, preferring the way the character faces (`_nearest()` scores distance × how far off the facing it is). Hovering an entry aims at it — lighting the stage and leaning the camera — and clicking or `select` commits; W/S walk it while aiming |
| `BattleMinimap` | Battle (`interface/battle/minimap.gd`) | The mini-map, bottom right, standing **upright with the party at the bottom** and tinted by camp, the other target picker: the eight areas seen from above, each unit a dot in its tint (sized by `stature`) at its real place, a ring around it reading its Life, white for the acting one, gold for the one watched, and a wider ring for whatever the mouse is over; hazards tint their area |
| Option strip | Battle (`BattleHud._build_options`) | Under the command menu when the picked deed has options: None plus each feat or Element; picking one re-previews |
| Reaction prompt | Battle (`BattleHud.ask`) | "Gwendolyn: Valor?  2 energy" with React / Let it pass, during an enemy's turn |
| `WorldMap` | World HUD, Map page (`interface/world/map.gd`) | The aerial sheet with marks and pins |
| `PauseMenu` | Everywhere | Five pages over a paused game |
| `SettingsWindow` | Title only | The same settings pages in one panel, for a game that has not begun |
| `TabStrip` | System, Inventory, the settings window (`interface/pause/tab_strip.gd`) | The strip of pocket buttons over a stack of pages: `gather()` reads the `MenuTab` children of its `pages` node, `turn_to()` / `cycle()` shows one and emits `turned` |

**The pause menu.** Escape opens and closes it; the button at the top right does the same with the
mouse; it refuses to open on the title or mid-fade. **It always opens on System**, whatever page was
last read. Page Up and Page Down turn the pages, and Z and C
turn the pockets **inside** a page, so settings never move the page under them.

| Page | Shows |
| --- | --- |
| **Party** | The roster as a grid of portraits — the Dreamer above, then two across, marchers first and in colour while those left at the tower are greyed — with the party's level beneath it. Beside it, the chosen Character: portrait, name, cognomen, calling, level, colour-coded attributes, fundamentals, the sixteen skills by attribute, archetypes, passives, deeds, traits, scars, **what they wear** (read-only: equipment is changed on the Inventory page), and **the level-up** when one is owed: what it gives and the two traits to choose from, taken right there. This one page replaced the old Sheet, Party and Levels pages |
| **Inventory** (`stores`) | **TabStrip** across the top — All, Armaments, Armor, Amulets, Potions, Goods — turned with `focus_left` / `focus_right` (Z and C, or the shoulder buttons) or clicked. **Every piece of gear is listed, worn or not**: the loose ones first with Equip, Use or Drink, then what the marchers wear, tinted and saying **who wears it**, with Take off when it is the one you are dressing and Equip to pull it onto them from whoever holds it. On the right stands the **marcher you are dressing**: their portrait row, their body rendered live in a `DialogueBust` (the seam where equipment will change how they look), and what they wear, each piece a button that takes it off |
| **Journal** | The quest log — empty until quests exist, with the day, the difficulty and what has been beaten and found beneath it |
| **Map** (`atlas`) | The whole aerial sheet, the Tower and the party marked on it, and the player's own **pins**: click the sands to set one, click a pin to lift it, one button lifts them all. They are kept on the run and saved |
| **System** | **Five pockets of its own** (`TabStrip`, turned with Z and C like the inventory): **Saves** — the three save slots, each reading who leads, the day and the difficulty, with Save and Load (both refused while a battle is underway, `GameState.battle_request`); **Sound** — the three bus volumes; **Graphics** — fullscreen, window size, screen shake and the four night-effect toggles; **Controls** — the key mapping, every bindable action, clashes in red, and a restore; **Leave** — back to the title, or out of the game. The Sound, Graphics and Controls pages are the shared `SettingsPage` scenes under `interface/settings/`, the same three the title's `SettingsWindow` panel holds |

**The title.** `TitleBackdrop` draws a gradient sand plane under a `ColorRect` running
`assets/shaders/night.gdshader`. "Black Skies" sits in white on the sky and "White Sands" in black on the
sand, Cinzel Black at `0.115` of screen height. **Everything is laid out from the vertical centre** —
the horizon is the centre line — **and the lettering is placed by its ink, not its label box**:
`_cap_height()` reads the real capital height of "H" from the `TextServer`, and the upper baseline and
lower cap-top sit the same small gap either side of the horizon. Starting pans the camera down to the
sand, fades the lettering and crosses into the world.

---

## 17a. Dialogue — `dialogue/`, `interface/dialogue/`

The logic follows `vanquish-all-evil` (a speaker per beat, lines in order) and keeps it as data a
designer can edit; choices, flags and quests are the next step (roadmap §2).

- **`Line`** (`dialogue/line.gd`): a `voice` (`DREAMER` or `GUEST`), the `text`, and a `mood`
  (`&"calm"`, `&"glad"`, `&"grim"` today) the speaker's body reacts with.
- **`Dialogue`** (`dialogue/dialogue.gd`): the ordered `lines`; `spoken()` fills `{name}`,
  `{calling}` and `{dreamer}`.
- **`Character.greeting`** is a Character's own dialogue; `talk()` falls back to
  `dialogue/library/greeting.tres`, a **placeholder** three-line greeting every companion shares
  until Roberto writes theirs. `epithet()` is the cognomen, or the calling when there is none.

**The look is Hades'.** `Conversation` (a `CanvasLayer`) draws the words in a box along the bottom,
the speaker's name and epithet (with the portrait) on a plate just above it — on the left for the
Dreamer, on the right for the guest — and two **`DialogueBust`s**: `SubViewport`s with their own 3D world,
a camera, a light and a `Avatar`, the Dreamer on the left turned toward the guest on the right. The
one speaking is lit, the other dimmed, and each line makes the speaker's figure react to its mood
(`Avatar.react()`: a hop, a shudder or a nod — placeholders for the models' reaction animations).
Interact, the left mouse button or Enter advance; `cancel` leaves; the last line closes it.

---

## 18. Art, sound and feel

- **`assets/shaders/night_sky.gdshader`** is the 3D sky: a `sky` shader over the whole dome, a gradient
  from a purple rim at the horizon to near-black at the zenith, two fields of stars built on 3D cells
  of the view direction (so they are even in every direction, with no pole pinching), and an fbm
  milky band along a great circle. Below the horizon it fades to a sand tint. `world/night.tscn`
  holds the one `WorldEnvironment` that uses it, shared by the world and a battle run alone; fog
  does not touch the sky, so the stars stay sharp.
- **`assets/shaders/night.gdshader`** is the older 2D starfield the title screen still draws through
  `interface/screens/backdrop.gd`.
- **`assets/shaders/sand.gdshader`** is every ground in the game (§15a), with its look authored in
  `world/terrain/sand.tres`, every value a placeholder: a near-white tone swinging slightly over
  40 m; **wind ripples** (0.36 m, skewed like real ones, their heading wandering, gathered in patches
  and calmed on steep faces and wet sand) over a broad 2.8 m swell, all as normal detail; a
  **grain** in three sizes, from a pixel's worth up to a hand's breadth, in both the facing and the
  tone, so the sand reads granular rather than combed; **rock** wherever the slope passes about 48°
  or the ground map says so, with a crisp, broken edge where it gives way to sand; **soil** as
  the ground map's life says: dark, violet, clumpy earth where it is lush, dry violet-grey dirt
  strewn with gravel where it is less so, the dirt's edge ragged where the sand swallows it; a
  few **glinting grains** that catch the moon up close; ripples that creep downwind with a shimmer
  of hopping grains in the gusts (§15a); and **prints**. Every
  detail fades by the size of a pixel, so none of it shimmers at the Hades distance. The slow fields
  (tone, patches, the wind's wander) are worked out once a vertex on the terrain, which is what
  keeps the sand at about 1.5 ms over a plain material at 1080p (measured). It writes its own
  `light()` — soft wrapped diffuse and a faint sheen — because only `light()` knows whether a spot
  is in shadow, and glints must not shine there. Its vertices carry the ground's true facing,
  though the shading never uses it: the shadows' bias pushes along it, and with every vertex
  facing up a cliff shadowed itself in dark blotches.
- **The rock** is one stone wherever it shows — the ground's rock and the boulders —
  from `assets/shaders/rock.gdshaderinc`: dark, violet-grey stone in patches of a redder and a
  paler one, laid on all three planes blended by the facing (triplanar), so a cliff never streaks.
  It is split into **blocks** by joints running up and down on a sheer face, as rock cracks into
  columns, each block tilted its own way so a face catches the light in planes; **only one joint in
  eight opens into a dark crack** (`rock_open_joints`), its width wandering. A paler cap sits where
  it faces the sky with a little lichen on it, darker varnish streaks down the sheer faces, and
  knuckles, chips and a fine **grit** (`rock_grit_detail()`, two sizes in facing and tone) cover it
  all. Every detail fades out where it would be finer than a pixel. **Nothing runs level across a
  face**: strata and bedding steps read as stripes at this distance, and drawing every joint as a
  crack read as paving, the way a Voronoi net of foam read as ice. The meshes (`rock.gdshader`)
  carry less of the joints' tilt (`facet_share`), their own faces being the planes. Roberto's
  mountain meshes may bring their own textures or wear this stone laid on in the world.
- **Prints in the sand** (`SandMarks`, `world/terrain/sand_marks.gd`, after Journey's detail map).
  A `ScrollingField` 48 m across in 1024² cells follows the leader, or a fight's middle while one
  is staged, and every figure's feet press it: `Avatar.feet()` reads the heel and toe bones of the
  humanoid skeleton, and a foot that lifts and comes down again on dry sand presses an oval dent
  the shape of a foot, pointing the way the foot does, with the sand it pushed aside heaped in a low
  rim, and kicks up sand fanned forward the way the foot pointed, by manual particle emission: a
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
  a dark shape being laid over it. In the gusts, streamers of loose sand run downwind along the
  ground (`driven_sand()`), in patches.
- **The light is not flat any more.** The moon (`light_energy` 1.5) stands 35° up on the screen's
  upper left, so shadows fall toward the lower right, dune slip faces go dark and the windward backs
  bright; before, it shone from behind the camera and everything read as paper. A faint violet
  **Fill** (0.3, no shadows) comes from the opposite side, the ambient dropped to 0.55, and the fog
  is **depth fog** from 48 to 360 m with a touch of aerial perspective and moon scatter, so it greys
  the far dunes and the horizon without touching anything the exploration camera looks at.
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
- **The painted rim.** Every body wears `characters/rim.tres` (`assets/shaders/rim.gdshader`) as its
  `material_overlay`: an additive band along part of the silhouette with a hard edge, only where the
  key light falls strongly and only out of shadow — a bright line painted on the edge opposite the
  shadow. **Only a directional light bright enough to be the key casts it** (`key_from`), in the
  light's colour but not its strength: cast by every light, the faint fill from the far side drew a
  second rim and the pair wrapped the whole silhouette, and scaled by the moon's energy it bloomed
  into a glassy outline.
  `Avatar.set_alpha()` fades it with its body through an instance uniform, so the shared material
  is never written to.
- **What a frame costs.** At the default window on a Retina Mac (2560 × 1440, the 3D drawn at
  1920 × 1080 and upscaled), medians with every look on, the party on mannequins and vsync off:
  about 9.9 ms a frame on open dunes, 10.4 on the riverbank and at a formation, 10.9 by the
  oasis, 11.0 at home among the Tower's grass (0.7 ms of it the grass), 14.1 on the coast with
  the surf and the seagrass. A full meadow cost 1.1–2.3 ms where it filled the view, once the
  clump noise was two noises rather than a Voronoi of nine cells a vertex. With vsync on a 60 Hz
  screen that is a steady 16.7 ms; a 120 Hz screen allows 8.3 ms, which the game does not yet make. SSR and SSIL are off: at this
  angle, on matte sand, they cost more than they showed.
- **Atmosphere.** `world/dust.tscn`: 160 faint motes on the hazards' spark shader drift with the
  wind in a 60 m box around the leader, hidden while a fight is staged. The vignette is the
  environment's (§4). Glow is now crossed on purpose by relics (emission 2.5), every body's hit
  flash (`Avatar.flash()` lights the emission too) and the tower's plinths (0.4).
- **Palette.** Deep sky `(0.02, 0.01, 0.04)`, near-white sand `(0.92, 0.91, 0.92)` shading to
  `(0.84, 0.83, 0.85)`, a cool moon `(0.94, 0.95, 1.0)` and a violet fill `(0.62, 0.56, 0.86)` over a
  pale ambient `(0.70, 0.70, 0.76)`, grey-violet rock `(0.50, 0.47, 0.52)`, the tower hall a warm
  interior, target glow `(1.0, 0.84, 0.40)`.
- **Models.** Every body — battle units, the PlayerBody, followers, a pack's figures, residents, the
  dialogue sitters — is an `Avatar` (`characters/avatar.tscn`), **the one seam Roberto's rigged
  models plug into**. `dress(character)` wears the Character's own `model` once they have one,
  otherwise a Mixamo mannequin by `gender`: **X Bot** for women, **Y Bot** for men, X Bot standing in
  until `ybot.fbx` is downloaded (`assets/models/mixamo/SOURCE.md`). Nightmares keep the 1.8 m
  capsule with its nose until they have models. A mannequin is made matte and tinted its
  Character's class colour; a Character's own model keeps its colours.
  **Every model shares one skeleton and one set of clips.** Models import through
  `mixamo_bones.tres` onto Godot's humanoid profile (`retarget/bone_map`), which renames the
  skeleton GeneralSkeleton and its bones to the profile's names, so a clip addresses
  `%GeneralSkeleton:Hips` and plays on any humanoid. The shared library is X Bot's own clips plus
  one from every file in `assets/models/mixamo/moves/`, under the file's name, overriding X Bot's;
  every model asks it first. The avatar measures how fast its body is drawn moving and blends
  `idle`, `walk` and `run` to match (the step matched to the pace), so nothing that moves a body has
  to know; conversations use `agree` and `headShake`; `strike`, `cast`, `fall` and `cheer` replace
  their placeholder motions the moment a clip by that name exists. `set_tint()`, `set_alpha()`,
  `flash()` and `topple()` carry onto the model.
- **Battle units** stand on the sand and carry no numbers until asked: the name and the Life bar
  over a unit show only while the mouse rests on its body (`Entity.peek()`), pools live on the party
  cards, and Conditions stay as chips. **Every Life bar in the game carries its numbers** ("31 / 31"),
  on the plates and on the party cards alike.
  Plates stack by `Entity.tier` (their place in their area's line) so two in one area never write over
  each other. A ring on the sand marks the acting unit
  (white), targets (gold) and whoever a foe means to strike next (red). Above each head, a 2D plate
  projected from the 3D position carries the energy/power/guard line, the Condition chips, the
  Life bar, the damage forecast and the declared intent, each stacked on whatever of the one below
  is showing. A felled Nightmare fades; an Unconscious ally lies down, dimmed.
- **Feel.** `BattleCamera.jolt()` shakes gently (respecting the setting), `BattleCamera.punch()` leans the camera
  into a body that just went down, a hit-stop drops time scale on crits and deaths, and
  `Entity.flash/pop/sink/collapse/cheer` handle hits, numbers, deaths and the victory hop through the
  unit's `Avatar`.
- **Staging.** A fight opens on a walk-on (`Formation.march_in()`) under a wide shot and closes on a
  held beat (`Battle.hail()`) before the debrief — both timed by exported beats on `TurnCycle`, both
  skipped wholesale by `TurnCycle.rush()`.
- **Sound.** Music and ambience crossfade rather than cut, a bed runs under each place, and every
  walker lays down footfalls matched to the ground it rays under itself. All of it is placeholder
  audio behind a finished plumbing; see the AudioManager above and `assets/audio/SOURCE.md`.

---

## 19. Input

| Action | Keyboard | Controller | Used by |
| --- | --- | --- | --- |
| `move_up/down/left/right` | W A S D, arrows | Left stick, D-pad | Walking; the menu cursor |
| `interact` | E | A | Doors, stations, residents, dialogue |
| `select` | Left mouse, E | A | Taking a menu entry, a target, a button |
| `cancel` | Right mouse, Backspace, Q | B | Back out of a group, an aim, a panel |
| `end_turn` | Enter, KP Enter | Y | End the turn |
| `pause` | Escape | Start | The pause menu |
| `tab_left` / `tab_right` | Page Up / Page Down | L2 / R2 | Turn the pause pages |
| `focus_left` / `focus_right` | Z / C | L1 / R1 | Watch the previous or next ally; turn the pockets of the Inventory, the System page and the settings panel |
| `ui_accept` / `ui_cancel` | **E** and Enter / Space · **Q** and Escape | A / B | Godot's own focus actions, extended so E takes and Q backs out everywhere, battle included |

The built-in `ui_*` actions keep Godot's own defaults (the D-pad and the left stick move focus, A
accepts, B cancels), so **every menu is walkable with a controller**: buttons take focus
(`focus_mode`), each list grabs focus when it opens — the command menu on a turn, the target list the
moment a deed is picked, a pause page when it is shown, a tower panel when it opens.

Every one of them is rebindable in Settings; nothing reads a keycode directly. The exploration
camera takes no input at all.

---

## 20. Placeholder tuning

Every number here exists to be overwritten.

| Value | Placeholder |
| --- | --- |
| Action costs | Attacks 2 / 3 / 4 by weight, Unarmed 2, Move 1; archetype Actions 2 Energy, Spells 2 Power |
| Damage | Firebolt 8, Claw 16, Hex 12 |
| Crit chance / multiplier / Mark | `5%` / `×1.5` / `+25%` |
| Hazards | Burning 8 harm, Miasma 1 sap, Veil 8 ward — all 2 rounds |
| Armaments | Light Blade, Light Bow, Light Focus base 2; Medium Blade, Bow, Focus base 4; Heavy Blade, Bow base 8 |
| Armors | Light and Medium base 2, Heavy base 4 |
| Values | Light 16, Medium 32, Heavy 48 Sora; potions 16; elixir 32; tonic 64 |
| Starting kit | Wanderer: Light Focus, Light Armor. Trevelyan: Light Bow, Light Blade, Light Armor. Gwendolyn: Light Focus, Light Armor. Evan: Heavy Blade. Recruits by vocation. The starting run: 2 Life Potions |
| Nightmares | Husk: 32 Life, 3 Energy, 2 Guard, initiative 2, Claw 6. Wraith: 26 Life, 3 Energy, initiative 4, Hex 6, Veil wards 3. 20 xp each |
| Deeper sands | A grade every 28 m from the tower, capped at 4: +25% Life and +1 damage a grade for nightmares, +30% experience and Sora a grade |
| Placeholder traits | +1 to one attribute, two per level, 2 → 10 |
| AI kill / cost weight / stir edge | 24 / 1.5 per energy / 4.0 |
| Intents | Declared when worth over 0; a step toward costs 2 in the weighing |
| Positioning | A Long Attack at half when Engaged, half again at a screened Rearguard; the pincer's follow-up at half |
| Break | Poise Husk 2, Wraith 3, Colossus 5, Leviathan 8; 1 each for weakness, a Flank, a crit; Broken for 1 turn at × 1.5 damage taken |
| Reserve | The Hourglass Charm carries 2 Energy over |
| The Leviathan's wave | From round 1, every 2 rounds: marks the thickest area, then 10 damage past Guard and a Flood for 2 rounds |
| Battle timings | Blow 0.25 s, mourn 0.5 s, shift 0.25 s, hit-stop 0.1 s at 0.2 speed |
| Action animations | Lunge 0.75 s, cast 1.0 s, other deeds 0.5 s, a step 0.25 s — the placeholder `Avatar.play_mood()` clips |
| Turn pacing | An enemy thinks 0.75 s, 0.75 s between two deeds in a turn, 2.0 s after the last one before the turn passes |
| PlayerBody speed / sight / farsight | 6 m/s / 24 m / 36 m, fading over 8 m |
| Follower spacing / catch-up | 2 m each / 1.25 × leader speed, a dozen headings weighed, caught up at its slot past 28 m |
| Wading and swimming | Slower the deeper, to 0.55 × at chest deep; swims past 1.45 m (stands again under 1.3 m) at 0.55 × pace, 0.4 m under the surface |
| The deep sea's guard | Hunts over sea deeper than 17 m; strikes after 4 s; circles from 10 m in to 5 m; sinks away twice as fast |
| A pack's reach / notice / re-arm | 10 m / 16 m / 2 m past its reach; figures 2 m apart, rows 3 m apart |
| The island / tower hall | About 440 m across, in a 600 m heightmap / 40 × 20 m |
| Exploration camera | 36° down, 45° around, 30 m back, FOV 26°, aimed 1 m above the feet — everywhere (`world/framing.tres`) |
| The night | Sand 0.92 shading to 0.84, ambient (0.70, 0.70, 0.76) at 0.55, the moon (0.94, 0.95, 1.0) at 1.5 from 35° up on the screen's upper left, a violet fill (0.62, 0.56, 0.86) at 0.3 from the other side, depth fog from 48 to 360 m, exposure 0.45, saturation 1.12 — white sand and a black sky, the life between them in colour |
| The placeholder island | 1201 × 1201 samples at 0.5 m, down to −22 m; the coast 200 m from the tower (stretched 10% east–west), wandering ±26 m with ±10 m bays, a 7 m low beach rising 0.6 m and a 12 m high beach; the sand running on under the sea as a shelf 3 to 30 m wide, easing down to 0.9 m deep, a 12 to 40 m drop-off to 8 m deep, and the seabed at −22 m 45 m further; a flat plaza 16 m round the tower easing into the dunes over 20 m; sharp-crested dunes 28 m apart (a 17 m cross-set at a third), ±0.35 m near the tower rising to ±1 m toward the coast; dunes growing up to 80% taller toward the right of the map; three fields of big dunes up to 7 m, all toward the right; two dry lakes at −0.5 m; a river from a spring down to the sea's level at the south coast, 12 m wide, 1.3 m deep in its middle and shallowing toward its mouth, its water falling from −0.6 m; three clusters of rock formations, mains 14–24 m in radius and 12–20 m tall, stretched up to 2 ×, 3–5 siblings each: a talus 7 m out rising to a fifth of the height, cliffs rising over 2 m, a bench at half height 40% of the way in on anything over 10 m across, gullies, scree 4 m out; five pools, 6–14 m across their main lobe, each shaped from two to four seeded lobes, in clearings levelled 6 m round them |
| The sea | Level −3 m; waves 0.4 m tall offshore every 7 s, breaking past 0.78 of the depth, their timing wandering along the shore over about 50 m; run-up 0.12 m |
| The water's look | Clear, dimming 0.3 / 0.14 / 0.09 a metre (red, green, blue) along the moonlight's path down (0.6 of the depth) and the eye's back up; reflects at least 60% of what the trace finds; the sky at 0.6, its stars at 1.2 out to 90 m and fading by 320 m; caustics at 0.12 down to 1.5 m; foam blotches from 30 cm across down to a few centimetres, bubbles 12 cm; foam dragged 1.6 m up and back; a cross-train of waves at 0.45 rad, 1.31 × as often and half as high; the sand glistens for 1.5 s after a wave drains, stays soaked over about 9 s and keeps a line of foam over about 3.5 s |
| The surf | A crash on anyone 5 cm to 1.6 m deep as a crest arrives: up to 64 drops at up to 3.2 m/s, a 0.7 m ring; heard from a quarter force; on rock rising steeper than 0.6, 1.4 times higher |
| The water's rings | Limbs press at 0.0006 per m/s within 0.3 m of the surface, a plunge at 0.003 per m/s, the hips' wake 0.0002; foam raised 2.5 a press, keeping 0.99 a step |
| The sand's prints | 0.38 × 0.2 m, 5 cm deep with a narrow rim to 1.5 times out, filling in over 12 s, in a 48 m square of 4.7 cm cells; 1 to 3 puffs and 7 to 14 grains kicked up a step, flung up to 1.6 m/s forward and 1.4 m/s up |
| The ground's kinds | Soil in the river's bed and 2.5 m up its banks, give or take 1 m; none by the pools; stones within about 11 m of rock (its mip 4.5), 14 cm and 45 cm cells, at most 30% of cells holding one, gathered in patches about 4 m across; gravel on any dirt, at most 15% |
| The Tower's grass | Blue, from (0.03, 0.07, 0.2) at the root to (0.32, 0.62, 1.0) at the tip; 96 blades a square metre where the mask is full, 0.38 m tall (±45% by drift) and 4.5 cm wide, growing from 0.12 of the mask to all of it at 0.75; 2 m tiles, 2 segments to 42 m and a quarter as many, 1.8 × wider, of 1 segment from 36 to 100 m; roots in 40% of the light |
| Plants | River weed 0.7 patches a square metre, 8 blades; seagrass 1.1 patches, 10 blades, from 0.45 to 4 m deep; blades of 3 segments to 42 m and of 1 from 36 to 110 m, in 32 m chunks |
| The Tower's growth | 9 channels 35–70 m long, 1.7 m wide at the root, full at the root and half at the tip, forking one step in five up to 4 deep, curling 0.028 rad a metre; sand drifted over about 40% of it in 7 m patches, the rest thinned to 55–100% in 1.6 m ones |
| The grass's bend | A 32 m square of 12.5 cm cells round the leader; feet and knees push within 0.45 m, hips within 0.6 m; springing back over 0.8 s |
| The rock | Blocks 1.1 m (2.5 × taller than wide on the sheer faces), one joint in eight open; grit 4 and 12 cm; boulders 0.18 to 2.4 m, six shapes of three to six cuts, solid from 0.9 m, sunk 30% into the ground, about 2 to a 3 m cell where rock is near |
| The ground's detail | Patches of 32 × 32 cells; 0.5 m cells within about 64 m of the eye, doubling with every doubling of distance over 7 levels; the last 30% of each level's reach folding into the next; chosen again every 0.5 m of travel; drawn out to 256 m past the heightmap, with a 24 m margin outside the view |
| The sand's look | Ripples 0.36 m at 0.055 slope, swell 2.8 m at 0.06, grain 5 cm at 0.24 slope, specks 2.5 cm in three sizes swinging the tone 16%, rock from 48° of slope, 12% of 5 cm grains able to glint |
| The brushwork (off) | Sweeps 9 × 2.6 m, bristles 5–11 cm apart, grooves 3.5 mm deep swinging the tone 8%; ripples at 35% under it; light in three values at 0, 0.42 and 1, mixed 20% over the smooth light; the ground map warped 0.9 m |
| A stage on the dunes | Gentle is the court within 1.5 m of its mean level and nothing steeper than 35° under the 60 × 32 m stage, all of it 0.3 m above the water; borders draped in 0.5 m cells with the line 0.1 m over the ground, hazards in 1 m cells; the camera at least 1 m up |
| The see-through hole | 3.5 m around the line from the eye to the leader's chest (1.2 m up), from 0.5 m above their feet; opens and shuts at 4 a second |
| Dust | 160 motes, 8 s each, 12 cm, in a 60 × 5 × 60 m box around the leader, drifting 0.4–1.2 m/s with the wind |
| Vignette | 0.3 toward the corners, from 55% of the way out |
| Battle camera | Wide shot 40° toward the party, 24° down, 50 m back, FOV 55°; shoulder shot 6 m back, 2 m up, 2.2 m aside, aimed 55% of the way to the enemies; an enemy seen from 12 m beyond the party (16 m least) and 7 m up, aimed 30% back toward them; easing 5 per second |
| Battle court | Middle areas 8 × 16 m, flanks 16 × 8 m, the whole court 32 × 32 m |
| Party spacing | Yield inside 1.6 m, stepping aside at 0.75 × the leader's speed |
| Tower stair | Emerges at z 6, climbs 8 m over 16 (26.6°), the deck 28 × 20 m, the bar lifts at tower level 2 |
| The map sheet | 1024² pixels over a 512 m square turned 45° to the camera; the corner map shows 160 m round the party; marks 4–6 px, pins grabbed within 14 px |
| The rim | A band 0.18 of the way in from the silhouette, 0.02 soft, 1.4 times the key light's colour, near-white, from a 0.3 facing toward it; only from directional lights over 2.5 |
| Mannequins | Walk from 0.3 m/s, run from 3.2, the walk carrying 1.4 m/s and the run 4.2 at normal speed, clips blended over 0.2 s; matte at 0.9 roughness, no metal, specular 0.3 |
| Render scale | The 3D at 1080 lines, never under half the window, FSR 1 below 0.95 |
| A Colossus | Stature 2, fills its area, 96 Life, 8 Guard, 60 experience |
| After a fight | 2 s respite (6 s after an escape); a wet pack's spot searched in 4 m steps out to 48 m; a court turned up to 45° off the approach in 11.25° steps |
| Encounters | Husk Pack and Wraith Coven: 40 xp, 8 Sora; Warband: 80 xp, 16 Sora |
| Tower raise cost | `level × 32` Sora |
| Experience per level | `100 × level`, capped at level 10; the second archetype at level 5 |
| Gear value | 24 each |
| Party / area capacity / save slots | 4 / 3 per side / 3 |
| Title lettering | Cinzel Black at 0.115 of screen height, 0.014 gap each side of the horizon |

---

## 21. How to add things

**An action.** Write a `.tres` in `actions/library/` on `OffensiveAction`, `SupportAction` or `Move` — most
ideas are a `OffensiveAction` with different flags; tick `spell` to make it cost Power. Hang it on a vocation's
`actions`, a race's or an archetype's `action` / `spell` slot, a `Trait.grants`, an
`Article.grants`, or a Nightmare's `actions`. Nothing else changes: targeting, preview, AI scoring and the command bar all read the
base contract. A genuinely new verb means a new `Action` subclass overriding `targets()` and
`resolve()`, and returning something sensible from `power()`.

**A hazard or Condition.** A `.tres` in `battle/hazards/` or `characters/conditions/`, then hang it on the action
that applies it. Ticking, ageing, display and AI valuation are automatic.

**An archetype.** A `.tres` in `characters/archetypes/` naming its vocation, then its key in
`GameState.ARCHETYPES` so the New Game panel offers it. Saves find it by path.

**A recruitable Character.** A `.tres` in `characters/roster/` whose `id` matches the file name, with race,
vocation, archetype and trait tree; add it to the stranger omen's `arrivals` (or, later, to whatever
recruits it). Saves relink it by `id`.

**A foe.** A `Nightmare` in `characters/nightmares/` with a `Tactics` brain, an `Encounter` in `world/library/` listing it, then a
`EnemyGroup` (`world/enemy_group.tscn`) in `overworld.tscn` with a unique `key` and that encounter,
standing where a court fits from every side (the terrain probe checks).

**A relic.** A `.tres` in `items/library/` with what it `grants`, then a `Pickup` node in
`overworld.tscn` with a unique `key` pointing at it.

**An omen or a floor.** A `.tres` in `world/tower/omens/` or `world/tower/library/`, then its key in
`GameState.OMENS` or `GameState.ROOMS`.

**A tower station.** An instance of `world/tower/tower_station.tscn` under `Actors`, a new `TowerStation.Kind`, and a branch
in `Tower._on_interacted()`; a panel is a `PanelContainer` scene with `open(save_data)` and a `closed`
signal.

**A pause page.** A scene whose root extends `MenuTab` with a `key`, a `title` and a
`refresh(save_data)` override, instanced under `Root/Frame/Pages` in `pause.tscn`. The strip and cycling
pick it up.

**An area.** Add an `BattleArea` node under `Formation` in `battle.tscn` with its camp, row, capacity,
spread and size, inside `Battle.FOOTPRINT` (the world probe checks). Reach rules read rows, not
names.

---

## 22. Verification

```bash
GODOT="/Users/grupotaak/Downloads/Jogos/Godot.app/Contents/MacOS/Godot"
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --fixed-fps 60 --quit-after 600
bash .claude/skills/godot-developer/scripts/audit.sh
```

**The audit runs six checks**, all of them mechanical: no inferred assignment (`:=`), no line past
column 99, banners exactly 99 characters, every `-> void` ending on `pass` with no name over five
underscore-separated words, **a brief comment line directly above every `func`**, and **every
`parent="…"` in a `.tscn` naming a node that scene declares**. The last two were added in the
renaming pass: the comment check once every function had one, and the parent check after a rename
left three state nodes under a parent that no longer existed — Godot rebuilt the missing branch in
silence, and only a probe caught it.

**The suite is committed**: fourteen probes in `tests/probes/`, run with `tests/run.sh` (all of
them, or the ones named). The runner registers each probe as the last autoload, runs it headless with
`--fixed-fps 60`, restores `project.godot` even when a run fails, and reports each probe's checks
and any script errors. It passes 862 checks today. The older **core**, **kit** and **face** probes
described the battle before the RPG rules and were replaced by field, checks and kits.

- **core** — the reach truth table from every row, turn order with deterministic ties, energy
  refills, Move refused into a full area, `resolve()` leaving state
  untouched across every order, hover preview and click, an autoplayed battle to a result.
- **kit** — hazards ticking once a round and expiring on time, a newer hazard replacing an older,
  Miasma sapping, Veil warding, area strikes hitting a whole area, Mark lifting crit to 30%,
  seeded crits reproducing, the AI not shuffling for nothing.
- **face** — the queue, the command bar and its disabled entries, keys 1–6, lit and hovered targets,
  forecasts over every foe an area attack would hit, cancel clearing the lights.
- **terrain** — the heightmap reading 1201 samples a side half a metre apart, a seabed well under
  the sea and rock well above the tower's floor, built in a blink; the heights the game reads
  matching the ground walkers stand on, a flat plaza, and a rim deep under the sea; the knee-deep
  line ringing the island in every direction, well away from the tower, with no wall on it; the
  tower on dry land and the open sea deep; the shore field measuring from the waterline and handed
  to the sea; five pools, none round, every pool's water closing inside its edge and none beyond it,
  the oasis waded into and swum across; the river running downhill inside its banks, wadeable
  everywhere and head and shoulders deep in its middle, and no fight staged across it; walkers
  pressing the water with their limbs, far more walking than standing, and nothing on land; wading
  sounding like water, the waves running through their cycle, and a wave crashing on the leader in
  the surf about once a wave but never on dry sand; no rock found on a beach, rock found at a cliff
  cut into the heights at the waterline and the waves crashing on it; weed on the river's bed
  under its water and seagrass on the shelf between its depths, thousands of each, every patch
  standing on the ground; the Tower's grass the only grass on the island, on bare sand and never on
  rock or in the water, drawn round the camera; the grass along the Tower's channels, half buried
  by sand; soil only in the river's bed and on its banks; a painted dab raising its layer round
  its spot and nowhere else and erasing lowering it, a ray from the eye meeting the ground where
  it should, and the meadow bare until life is painted on thick, then growing there alone; the
  grass's bend stamped by the leader's
  limbs; boulders round the formations, big ones solid on the World layer, none standing far from
  rock, and wearing the rock the ground's material was tuned to; the ground map reaching the
  sand's shader; the ground drawn in a few dozen
  patches of shrinking detail; a physics-interpolated camera set high over the island the moment it
  takes over finding all four quarters of it drawn; every prop, pack and marker standing on the
  sand, and every foe of every pack; the leader crossing the hilliest stretch of dunes
  on their feet and hearing sand, a rock formation refusing them at its foot, the followers on the
  dunes too; every pack's spot taking a dry, gentle court from each of eight directions within an
  eighth of a turn of the approach; the search finding gentler ground near rough ground, and dry
  sand near the water's edge (timed); the see-through hole opening
  when rock hides the party, shutting when the view is clear and at once for a fight; the flat sand
  a battle stands on alone.
- **world** — the Eye following at its bearing and keeping the leader centred, movement along the
  screen's right and up with the body turning to face it, the party mustering on the ground behind
  the leader on the first frame and staying there, the party never standing inside itself,
  a marcher pressed against the leader feeling the push and stepping out of them, everyone facing
  the way they walk, the camera on the shared framing, the leader wearing a mannequin that runs
  while going and idles once stopped while a pack of Nightmares keeps its capsules, a man wearing Y
  Bot or X Bot until Y Bot is here, the corner map marking the tower, the party and the packs, the
  leader at the middle of the corner map and the map sliding under them as they walk, the sheet
  turned to the camera (right is right, down is down) and a spot reading back as the same sands,
  the tower fading while it stands between the eye and the leader, staying faded for a moment
  after the way clears and then coming back, the tower holding, the leader wading into the sea slower than on sand, swimming afloat past
  chest deep and standing again on land, a spot with no dry ground in reach keeping its own spot
  and the tower in a fight's way named to hide, the run tracking the leader's spot,
  relics gathered once; a pack standing every foe of its encounter in the sands, turning to face
  the party inside its notice but holding its ground and starting nothing outside its reach, then
  the fight staged the moment the party steps inside it — hosted, its camera current, the walkers
  and the pack hidden and the sands still, the court on the pack's own spot, turned so the party's
  side faces the way it came, covering all eight areas inside its footprint with nothing solid on
  it, everyone still walking on from where they stood, the ground
  under it left exactly as the heightmap has it, the stage at the mean height of the ground its court
  covers, the court's lines lying over the dunes a hand's breadth up, every unit standing on the
  ground under it once the march is done, a camera seat sunk in a rise lifted clear, the party
  on the screen's left, every area pickable, the opening frame showing every area whole from the
  party's side, and a vanguard line across the turned stage — won, and
  walked away from: the stage struck, the pack gone, the Eye back, the PlayerBody where he fought
  and on the sand, the parade re-formed, a respite before the next pack, and a defeat sending him home scarred —
  then meeting that pack again and taking **Escape** from the menu: the fight ends, the party stays
  out in the sands, the pack is not counted as beaten, and walking resumes with a longer respite;
  the pack holds back while the party stands in its reach, and re-arms once they have left it.
  Then prints pressed where the feet land on sand and none in water; the followers keeping their
  places circling a rock formation's cliff without walking into one another; and a swimmer out over
  the deep sea drawing its guard, which strikes, stages the fight on the water, and afterwards
  leaves the party in the shallows.
- **tower** — door and station prompts, the thirteen who do not march waiting in the hall, the
  whole roster in the PartyPanel, the party cap and the locked leader, residents re-settling
  in their Characters' colours, walking up to one offering a talk, the conversation opening with
  the Dreamer on the left and the guest on the right, the guest speaking first and the Dreamer
  answering with the plate and the lit sitter following the speaker, the last line freeing the
  PlayerBody, the Eye following indoors and held inside the hall, hovering a
  resident bringing up its card through physics picking (and picking off again outside), raising
  the tower for Sora, the bar lifting off the stair with it and the party (and the marchers behind
  them) walking up to the second floor and down again, resting advancing the day and healing fully
  with no save button of its own, strangers filling exactly the two places left open and windfalls
  over 40 days, the autosave, leaving by the gate.
- **save** — every save field round-tripping, scars and party standing surviving, an older version
  refused, the title listing slots, Continue restoring the world exactly.
- **folk** — the origin panel's offers (four vocations, then four archetypes, three difficulties
  with Twilight first and Dusk explaining its cost), refusing a nameless start, the leader and the
  whole roster, the chosen difficulty sticking, the slot claimed at once, name and portrait round-tripping.
- **menus** — the command menu opening on an ally's turn with the groups, Escape and End turn; the
  camera riding their shoulder with them whole, clear of the menu and the foes ahead; Move aiming at
  once because it is alone in its group and the camera widening for it; dropping the aim returning
  to the shoulder; a group opening its own list with a way back; an entry aiming its attack; an
  enemy watched from the party's side; the little court standing upright with the party at its foot;
  Life bars staying off the field until the mouse rests on someone; the acting character turning to
  face the middle of the enemies; A and D swapping which ally the camera watches while the turn stays
  with the one acting and every order is refused; the watched one leading the card row at full size
  while the rest shrink; the mini-map aiming at whoever it is pointed at and the camera leaning that
  way; nothing foretold over anyone until a deed is aimed, and the aimed deed explaining itself and
  the area it lands on; the menu cursor walking; End Turn standing beside the menu and Escape beside the turn order,
  which names whoever is acting; an enemy watched from behind the party with the marchers in frame;
  the two seconds a turn takes before it passes — then the Sheet
  listing everyone and showing the cognomen, coloured attributes and
  all sixteen skills, four equipment lines with no picker on the page, a plate equipped from the
  inventory and then moved from one marcher to another by the row that says who wears it, the
  inventory grouped by kind, a potion mending Trevelyan outside battle, the Levels page, the five
  System pockets saving into a slot and switching ambient occlusion off in the world environment and
  on again, nothing painted over the world (the picture is the renderer's own), the
  pause menu opening on System, the Map page marking the tower and the party and
  taking, finding, lifting and saving pins, the command menu running Move, Attacks, Actions, Spells, Items with no hotkeys left, a
  Condition chip on a plate.
- **levels** (phase 8) — experience turning into levels and the cap holding, owed levels, the two
  traits a level offers, Life growing, the second archetype at level 5 bringing its kit, the Tonic of
  Rebirth unmaking a build, three falls making three scars, the fourth taking a companion for good
  (and taking nobody on Dawn), on Dusk a companion dying at the first fall, a broken mind only
  scarring, the Dreamer's fourth fall ending the run and the broken save refusing to load,
  and the Dreamer's fourth fall ending the battle,
  carrying home, and leaving him unscarred and unlost.
- **items** (phase 7) — Use offering only what the stores hold (never tonics), a potion healing by
  tier and leaving the stores, Research brewing a tier higher, an elixir raising an attribute while it
  lasts, a grenade catching everyone in an area, a thrown potion diluted to half and undiluted for the
  Alchemist, a Heavy blade refused to a weak arm and thrown by a strong one, resistances halving and
  weaknesses doubling, a Husk that cannot be Poisoned, and a fallen Wraith leaving loot and its purse.
- **kits** (phase 6) — every archetype wired (passive, Action at 2 Energy, Spell at 2 Power) and in
  its Character's deeds and passives; every race likewise; then each ability exercised: Mount's free
  Move, Impetus striking along a charge, Stance, Roar's tests, Tenacity's heal and single spared fall,
  Valor answering only for an ally beside the Paladin and taking the blow at +5 Guard with Oath
  firing, Judgement's echo, Opportunity striking a mover, Readiness, Vigilance, Mark holding at three,
  the Companion's beast, Rubric's doses and riders, Pilfer's purse reaching the stores, Fortune's
  charges, Barrier deflecting a Long Attack only while Power remains, Rift, Spark and its free ending,
  Elixir's potion, Alteration, Contract's drain and burst, Malice's Darkness, Horror's two branches,
  Divergence's two rays, Mend, Sanctuary, Dominion, Mutation's wild Life, Palm, Balance, Karma's
  ledger, the foes' declared intents, Presage's miss, Reversal's branches, and every race ability —
  finishing with an autoplayed battle that answers its own reaction prompts.
- **classes** (phase 6) — a Warrior's six feats on an Attack and none on Move, a feat adding one
  Instinct-vs-Reflex gate, Bolster +2, Repel forced, Block rooting and Impair disarming a husk,
  Dismount doing nothing to the unmounted, ten Elements for a Wizard, fire burning, air pushing, blood
  leeching, bolt arcing, a Cleric shrugging off Poison but not a Curse, a foe out of Essence losing a
  third of its Life and Unnerved, an autoplayed battle finishing.
- **checks** (phase 5) — Test odds of 50/75/25% with no edge, Advantage and Disadvantage, a natural
  20 always passing, 20 000 seeded rolls of each within 1.5% of the printed chance, a Contest
  likewise, ties to the defender, gate odds multiplying, Burning ticking past Guard and burning out,
  lasting Conditions not ageing, Stunned losing a turn, Essence at 0 making the Mage Shaken, Hide's
  watchers and gate, Hidden refusing single targets but not area strikes and breaking on attack, a
  Character falling Unconscious and freeing its place, a lethal drain counting as a kill, a husk
  driven back and a steadfast one holding, a burning area setting its occupants Burning.
- **field** (phase 4) — a Colossus mustering alone in its area, standing in the middle of it and
  letting nobody walk in; the 8 × 8 adjacency table and its symmetry, capacity 3 in every area, melee
  reaching own area plus neighbours from each of the eight, Long reaching all eight, no far-side area
  touching a Rearguard, deployment by vocation and Nightmare row, Move offering only neighbours with
  room at 1 Energy, a full area refusing a fourth, melee reaching a foe in the same area, every
  unit planning its turn inside a frame, an autoplayed fight reaching a result.
- **combat** — Positioning, Break, intents, teamwork, events and Reserve. The rogue deploying in the
  rearguard. A Long Attack at half when a foe shares the archer's area, both wearing Engaged as a tag
  until it walks off, melee untouched, and a free Attack on walking out but not on walking in;
  both rearguards wearing Screened and the vanguards not, the Flanked tag on a pincered husk;
  a screened Rearguard taking half unless shot from a Flank, no screen with the Vanguard empty,
  spells ignoring it; a pincer bringing the ally on the far side in once, and one side not being
  enough. Then Break: plain shots from behind wearing no poise, shots from a Flank breaking a Husk,
  the lost turn and half again the damage, poise whole again and the Husk first next round. Then
  intents: every foe declaring (inside a frame), the words, the ring and the "(n)" only with
  foresight, the party declaring nothing, the foe holding to it, chasing a target that stepped
  back, an area strike marking its area and landing on an empty one. A Wraith striking from afar
  with Chill, a Veil already promised to an area scoring lower, and the second Wraith declaring
  something else. Then a wave marking the
  thickest area, breaking past Guard on whoever stayed and leaving a Flood, and sparing whoever
  stepped out; the Hourglass carrying 2 Energy over and nobody else carrying any. It ends with an
  autoplayed fight, checking that foes mostly do what they declared, and a fight at sea where the
  Leviathan's wave marks the court and breaks over it.
- **sheet** — every file loading, all seventeen roster sheets derived by hand (every attribute at least
  1), skills reading their attribute, level and scars scaling Life, templates left untouched, deeds
  gathered, two traits a level, four archetypes per vocation, the Dreamer's immortality and cognomen,
  initiative order in battle, spells spending Power, the round-trip with the Dreamer in full (their
  gender included) and companions relinked by id, older saves carried up the ladder (a v5 Dreamer
  taking the gender of their face), v1 and later versions refused, and the stranger omen adding
  each recruitable once.
- **gear** (phase 3) — attack damage, cost and reach for every weight and span, tier and level
  scaling, armor Guard for each weight and the heavy Finesse penalty, unarmed, potions stacking and
  splitting, gear never stacking, two armament slots with the displaced piece returning, equip and
  unequip, Guard cutting a hit (and a crit) and never healing, stable unit deeds, the v3 round-trip of
  Sora, stacks, tiers and slots, a relic reaching the inventory, the inventory page equipping and
  unequipping, saving refused mid-battle, a victory paying 8 Sora, raising the tower at 32.
- **party** (earlier) — the party falling in behind and keeping order, volumes and shake persisting,
  rebinding and restoring keys.

Traps this project has already hit are listed in the `godot-developer` skill's
`.claude/skills/godot-developer/references/godot-traps.md`; the ones that bit here were nested enums shadowed by global classes
(`ActionJob.Beat`, `BattleArea.Team`), `%Name` without `unique_name_in_owner`, a node painted in `_ready()` before
it had its data, and the headless display server refusing physical keycode lookups.

---

## 23. Where things live

The tree is grouped **by layer**, and a folder's general script sits at its root
(`characters/entity.gd`, `items/article.gd`) with subfolders holding families of peers.

```
core/        game_state.gd  save_manager.gd  save_data.gd  scene_manager.gd/.tscn
             settings.gd  audio_manager.gd  state.gd  state_machine.gd
             physics_layers.gd  ground_ray.gd
             library/     start.tres (the starting run)
actions/     action.gd  order.gd  outcome.gd
             records/     hit  step  pool_change  condition_change  check_gate  reward
                          delayed_action  hazard_change (.gd)
             types/       attack  move  use  throw  offensive  support (.gd)
             kits/        impetus  valor  judgement  roar  mark  rift  spark  elixir  alteration
                          horror  palm  balance  reversal  mend  dominion  divergence  convergence
                          pilfer  fortune  dawn  radiance  adapt  improvise  flit  siphon (.gd)
             library/     every archetype and race ability, plus firebolt  mark  move  claw  hex  veil
battle/      battle.gd/.tscn  formation.gd  battle_area.gd  turn_cycle.gd  action_runner.gd
             action_job.gd  battle_camera.gd  hazard.gd  hazard_reaction.gd
             hazard_reactions.gd/.tres  hazard_vfx.gd  reaction_offer.gd  encounter.gd
             battle_request.gd  battle_result.gd  intent.gd  battle_event.gd
             controller/  player_controller.gd + states/ idle  chosen  aiming  busy
             phases/      opening  round  turn  player  enemy  close  finish
             objectives/  objective.gd  eliminate.gd  wipe.gd
             elements/    element.gd + earth water fire air bolt poison bramble blood dark light
             hazards/     burning  flood  miasma  thicket  darkness  glare  steam  veil
                          sanctuary (.tres)
             tactics/     tactics.gd  brute  stalker  caster  warden  skirmisher  mender (.tres)
characters/  entity.gd/.tscn  avatar.gd/.tscn  rim.tres  character.gd  nightmare.gd  skill_check.gd
             attributes.gd  skills.gd  stats.gd  vitals.gd  scar.gd
             rules/       rule.gd (the shared passive interface), positioning.gd/.tres (the
                          one every unit fights under)
             races/       race.gd  dreamer  human  faerie  daemon  leshen (.tres)
             vocations/   vocation.gd  warrior  rogue  wizard  cleric (.tres)
             archetypes/  archetype.gd  <sixteen archetypes>.tres
             traits/      trait.gd  trait_tree.gd  dreamer.tres  companion.tres
             roster/      dreamer  trevelyan  gwendolyn  evan  <thirteen recruitables> (.tres)
             nightmares/  husk.tres  wraith.tres  colossus.tres  leviathan.tres
             conditions/  condition.gd + the authored Conditions (burning  poisoned  cursed  stunned
                          shaken  unnerved  marked  hidden  staggered  soaked  shrouded  blinded
                          rooted  impaired  dismounted) and the kit states (fury  frenzy  arena
                          stance  sworn  forsworn  ready  vigilant  territory  envenomed  invisible
                          fortune  rift  altered  possessed  malice  dominion  thorned  wild_form
                          balanced  unbroken  presaged  reversed  taking_root), Broken (Break),
                          six of them with their own script
             passives/    passive.gd + the class passives (feats  stealth  attunement  grace) and one
                          per archetype (fortress  tenacity  mount  oath  silence  lethality
                          opportunity  companion  cognition  barrier  research  contract  communion
                          bond  karma  design), and reserve, an amulet's
items/       article.gd  armament.gd  armor.gd  amulet.gd  consumable.gd  general.gd  item.gd
             inventory.gd
             library/     light/medium/heavy _blade  _bow, light/medium _focus,
                          light/medium/heavy _armor, charm  glass  hourglass (amulets),
                          life/power/essence _potion, strength_elixir, rebirth_tonic, grenade (.tres)
world/       overworld.gd/.tscn  night.tscn  game_environment.gd
             camera_framing.gd  framing.tres (every exploration camera's framing)
             world_camera.gd  walker.gd
             player_body.gd/.tscn  follower.gd/.tscn  follower_group.gd
             enemy_group.gd/.tscn  pickup.gd/.tscn  dust.tscn
             deep_sea_guard.gd/.tscn (the Leviathan's lurking shape and strike)
             terrain/     terrain.gd/.tscn  sand.tres  water_body.gd  sea.tscn  pool.tscn
                          river.gd/.tscn  river.tres (its course)  water.tres
                          scrolling_field.gd  water_ripples.gd  sand_marks.gd/.tscn
                          surf.gd/.tscn  shader_noise.gd  vegetation.gd  grass_bend.gd
                          flora.gd  flora/ (grass, tower_grass, river_weed, seagrass .tres)
                          ground_brush.gd (the painter's brush)
                          boulders.gd  grass_field.gd  branch_pattern.gd  branching_growth.gd
                          ground.png (the ground map)
                          height.exr (the placeholder island)
                          placeholder_desert.gd (the script that writes it)
             library/     husks.tres  wraiths.tres  warband.tres  leviathan.tres
             tower/       tower.gd/.tscn  loft.gd/.tscn  tower_station.gd/.tscn
                          resident.gd/.tscn  tower_floor.gd  tower_grid.gd  daily_event.gd
                          omens/    quiet.tres  stranger.tres  windfall.tres
                          library/  second.tres  third.tres  fourth.tres
interface/   skin.tres  palette.gd  widgets.gd
             battle/      hud.gd/.tscn  party_cards.gd  minimap.gd  target_list.gd
                          tooltip.gd/.tscn
             world/       hud.gd/.tscn  map.gd  map_mark.gd
             screens/     title.gd/.tscn  result.gd/.tscn  backdrop.gd
             panels/      party  tower  rest  new_game (.gd/.tscn)
             pause/       pause.gd/.tscn  menu_tab.gd  tab_strip.gd  settings_window.gd/.tscn
                          tabs/  sheet (the Party page)  inventory  journal  map  system (.gd/.tscn)
             settings/    page.gd  sound  looks  keys (.gd/.tscn) — shared by System and the
                          title's settings window
             dialogue/    conversation.gd/.tscn  bust.gd/.tscn
dialogue/    line.gd  dialogue.gd
             library/     greeting.tres (placeholder)
addons/      ground_painter/  plugin.cfg  ground_painter.gd (the editor's ground painter)
assets/      fonts/       Spectral-Regular.ttf  Cinzel-Black.otf
             audio/       the CC0 placeholder stings, tracks and beds + SOURCE.md
             shaders/     area_edge  hazard_ground  flame  spark  pillar  hall_grid  night
                          night_sky  sand  water  water_stars  rim  vignette  grass  meadow
                          rock
                          (.gdshader)
                          noise  wind  swash  water  night_sky  rock  blade  paint (.gdshaderinc,
                          shared)
                          ripples  sand_marks  grass_bend (.glsl, the scrolling fields)
             models/      mixamo/  xbot.glb  mixamo_bones.tres  SOURCE.md  moves/ (shared clips)
             textures/    portraits/    trevelyan  gwendolyn  evan  player_male
                                        player_female (_portrait.png)
                          placeholder/  face_ally.png  face_husk.png  face_wraith.png
                                        world_map.png (the aerial sheet, re-rendered from
                                        overworld.tscn)
documents/   ARCHITECTURE.md  ROADMAP.md  RPG.md  TERRAIN.md (the heightmap guide)
             references/  Cartas de Classe.pdf (the original class cards)
tests/       run.sh  probes/  (the committed probe suite, §22)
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
