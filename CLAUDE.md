# Black Skies White Sands — project instructions

**Use the `robertinho-developer:godot` skill for all work here.** It holds the house style, the
scene and resource rules, the engine traps and the verification loop. This file only adds what is
specific to this project. `documents/ARCHITECTURE.md` is the map of the game — read it before
adding a system and update it in the same session as the work.

## Who does what

**A two-man team, and the split is not negotiable without being told so.**

Roberto designs the game: art, animation, level layout, the feel and balance of the RPG, and the
ideas that decide what gets built at all. I am the lead developer: systems, architecture, state
machines, AI, persistence, performance, and the plumbing that makes an idea happen in the engine.

In practice:

- **Build final behaviour, never final looks.** Systems ship functionally complete on placeholder
  rectangles and plates.
- **Do not author what is his**: level geometry beyond bounds and connections, art, animation,
  final numbers, and the names of Characters, abilities, items or places. Placeholders are labelled
  as placeholders and are trivial to replace.
- **Be the lead on engineering calls.** Name the trade-off, say when an idea costs more than it
  gives, then build the agreed thing.
- An explicit instruction from Roberto overrides all of the above.

## The engine

```bash
GODOT="/Users/grupotaak/Downloads/Jogos/Godot.app/Contents/MacOS/Godot"                    # the Mac
GODOT="C:/Users/rseaz/Downloads/Games/Godot/Godot_v4.8-beta1_win64_console.exe"         # the PC
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --fixed-fps 60 --quit-after 600
```

Godot 4.8, GDScript only: dev 7 on the Mac, **beta 1 on the Windows PC** (an RTX 5060 Laptop,
8 GB, drawn through D3D12), which is where the game is worked on since November 2026.
`tests/machine.sh` holds what differs between the two (the engine, the scratch folder, where
the player's files are), and both runners read it; a caller's own `GODOT` wins. The player's
files are under `~/Library/Application Support/Godot/app_userdata/Black Skies White Sands/` on
the Mac and `%APPDATA%\Godot\app_userdata\Black Skies White Sands\` on the PC.

**On the PC, in Git Bash**: Python is `python`, not `python3` (3.12, installed for the user;
the `python3` on the path is the Store's stub, so a script that calls `python3` needs a
launcher of that name put first on `PATH`). The skill's `lint.py` does not run there as it is:
it reads the server's file addresses the Unix way and copies the project past Windows's 260
characters a path, so a run needs a short `--scratch` and the fix proposed to the skill.

Reference project by the same developer, for house patterns:
`/Users/grupotaak/Downloads/Jogos/vanquish-all-evil`.

## House style: three amendments

Roberto asked for conventional, readable naming (September 2026). The `robertinho-developer:godot`
mode carries these amendments as its default `house` style profile; the pre-amendment rules are its
`legacy-2026-09` profile, which this project does not declare.

1. **Prefer the conventional term for a standard system.** Saving, loading, audio, cameras and input
   have names the rest of the world already uses. A compound beats a short word that loses the
   meaning: `get_units_in_area()` over `crew()`. Invent a word only for something the domain has no
   word for. The skill's old advice said the opposite; it is what produced `Journey`, `Jukebox`,
   `Court` and `stir()`.
2. **Names may run to 5 underscore-separated words**, not 3. Use as few as say the thing.
3. **Every function carries one brief comment line directly above it** — public API and private
   helpers alike, one sentence, above the `func`. This replaces the old "no docstrings" rule.

**Player-facing fiction is not code naming.** Nightmare, Dreamer, Sora, Tower and Omen stay as the
words the player reads; where one names a *system*, the code takes the technical name and keeps the
fiction as display text.

## Project conventions worth repeating

- **`documents/SOURCE.md` is the single source of truth for gameplay, and it is Roberto's.** In
  October 2026 GAME.md, KITS.md, CHARACTERS.md and the other drafts were merged into it and deleted,
  and the code is to be rebuilt to it (ARCHITECTURE.md says where the code is still behind). Change
  it only when he asks, and implement nothing from it until he says so. Balancing findings and
  recommendations go in a file of our own beside it, quoting it.

- **Git identity is split on purpose.** This notebook's **global** git config is Roberto's work
  account (`roberto.azevedo@taak.com.br`), because he uses it mostly for work. This repository
  carries a **local override** to the personal account the Godot projects belong to
  (`szeora <rseaze@gmail.com>`), which is what `main` is authored with. Do not "fix" the global one.
  Other Godot repos on this machine need the same local override, or an
  `includeIf "gitdir:~/Downloads/Jogos/"` block in the global config.
- **The command line cannot reach the remote.** `git fetch` returns *"Repository not found"* for
  `github.com/szeora/black-skies-white-sands`: GitHub Desktop is authenticated as the right account
  and the CLI is not. Pushing, pulling and PRs happen in GitHub Desktop until that is sorted, so
  never report a push as landed from the CLI — you cannot see it.
- **Commits read `[Tag] Title Case Words`** — a bracketed tag naming the batch, then a short title
  with every word capitalised but the connectors: `[Version 0.0.1] Functional Gameplay`,
  `[Renaming] API Methods and Variables`. A whole branch shares one tag; detail goes in the body.
- **Placeholder names are mine to invent and his to replace.** Characters, abilities, items, floors
  and omens all carry obvious placeholder names today.
- **Saves live in journeys, after Baldur's Gate 3**: any number of them, one folder a journey
  (`user://saves/<journey>/<kind>-<unix ms>.json`, a picture beside each), versioned; settings
  live in `user://settings.json`. **They are Roberto's, and no test run touches them**: never
  move, delete or rewrite anything under his user data folder, a leftover test journey
  included; tell him and let him remove it (Load Game deletes a journey).
- **The game is an action RPG; the fight of turns is deleted** (Roberto, November 2026; the
  `[Movement]` and `[Action]` branches; architecture §15). Packs are fought in the world with
  the sword and spells. What was the battle (`battle/`, `actions/`, the Conditions, the rules)
  is gone from the tree and kept on the local branch `turn-based`. A party is three. A
  walker's movement is its state machine (`world/walker.tscn`, `world/motion/states/`): a new
  way of moving is a new state node with its numbers as exports and the swing it opens, never
  a flag on `Walker`; presses go through `MotionState`'s tables. A rider's mount has bursts of
  its own as nodes (`RideDash`, `RideAirJump`, `RideAirDash`, `RideDashJump`): it dashes the way
  it faces and jumps twice, and never slides, climbs, flies or glides. **Its rider fights from
  the saddle**: an attack riding is the mount's sweep down the side a foe is on
  (`MotionRide.sweep()`, the swing's box set aside by `AttackMove.aside`), and a spell takes
  longer to cast (`MotionState.cast_share`). **A held spell roots its caster** (the beam,
  `SpellShape.held`): until all of it is out (`SpellCasting.holding()`) `ActionCast` keeps the
  legs still, holds the casting pose and turns the walker toward where the camera looks at the
  shape's `turn`, and the walker turns no other way (`ActionState.steers()`). What a walker
  does on the move is its other machine's (`Actions`, `world/motion/actions/`): an
  ActionState never writes velocity, and its clip plays on the upper body alone. The walker's
  one hit box is closed only by the state that opened it (`HitBox.open(..., by_whom)`,
  `close(by_whom)`).
  **Only the leader has equipment, spells and skills.** Energy is the walker's stamina, drawn
  as a `ChargeBar`; Life is drawn as a `LifeBar` everywhere (what a blow took in white).
- **The tree of skills is the leader's, and a skill is one of four mechanisms that already
  exist** (`characters/skills/`; architecture §13): an Attribute on a node; a movement, which
  is a `MotionState` node with its `skill` named, skipped by the press tables until
  `Walker.knows()` it; a sword skill, a `SwordSkill` merged into `Walker.sword` and read by
  `ActionAttack`; a spell skill, a `SpellModifier`. Never a branch on a skill's key in someone
  else's code. A node's key is its place, never its skill's. Levels are nodes bought with
  Sora (`SaveData.buy_node()`); there is no experience. Every name, text and number of the
  thirty skills and ten bridges is a placeholder of mine for Roberto to rewrite.
- **The HUD is there when it is needed, and stands on nothing** (architecture §17): the party,
  the spells and the Sora show in a fight (`AggroWatch`, which also sets the battle's music),
  or for a while after one of them changes, or always for `Settings.hud_always`. No gradient
  and no shade lies under any of it: every word is outlined (the skin's World styles) and
  every bar sits on a dark well of its own. The menus probe refuses a gradient or a rectangle
  of a raw colour in any interface scene. Faces are drawn from the models
  (`PortraitStudio.face_of()`, shown by `Face`), never from a picture.
- **A journey begins with three, and the rest are met in the world** (`GameState.new_run()`;
  `new_run(true)` is everyone, for what must be tried with all of them): the eighteen stand
  round the city's plaza as `Npc`s with `Role.RECRUIT`, nodes of `world/overworld.tscn` at
  placeholder spots for Roberto to move. With room in the party a recruit joins it; with
  three marching `RecruitPanel` asks whose place they take, or the Tower. Whoever goes to the
  Tower, and every foe that falls, leaves in mist (`Avatar.vanish()`).
- **A rest brings the world back, after Elden Ring's Sites of Grace** (the `[Effects]` branch,
  November 2026; architecture §15): a `RestSite` (`world/rest_site.gd`; the Tower is one,
  `SaveData.TOWER_SITE`, rested at in its Berth) is found as the leader reaches it; resting
  there (`SaveData.rest_at()`) mends everyone and forgets every band beaten but the bosses
  (`bosses_beaten`), and the world is loaded anew; a fall wakes the party at the last site
  rested at; the Map travels to a site found, never in a fight. **Whatever loads the world anew
  goes through `Overworld._reload()`**: the world writes the party's spot into the save every
  tick, and would write over the spot just set while the fade runs.
- **A quest is data, never a branch on its key** (the `[Effects]` branch, November 2026;
  architecture §15): a `Quest` in `quests/library/`, listed in `quests/set.tres`, its stages
  ending on a band's key, a relic's key or a word with its giver (`QuestStage`), moved on by the
  `QuestWatch` from what the save already announces; its giver is an `Npc` of `Role.QUEST`.
- **Magic is gold, and an effect has three tones, never a colour** (the `[Effects]` branch,
  November 2026; architecture §13a and §18, the reasoning in `documents/EFFECTS.md`). A
  spell's look is its plan's `SpellElement`: pure Rún, which is gold, unless the spell was
  given one of the ten elements at its base or, being pure Rún, a modifier names one
  (`SpellModifier.element`, as `arcing.tres` names lightning). **An element does what it
  does through a modifier of its own** (`SpellElement.effect`), by the fields a ring uses,
  never by a branch on its key; what it leaves on a foe is borne in `Foe.status`
  (`FoeStatus`). The spell's body draws nothing:
  a shape names a look by key (`SpellBody.take_form()`, `display()`), `SpellLook` finds its
  scene in `world/magic/looks/set.tres` and draws it in the element's colours. **A new look is
  a scene and a line of the set, never a branch.** Every effect is an `Effect`
  (`world/effects/`) of layers drawn by the three effect shaders from the generated sheets
  and meshes (`texture_maker.gd`, `mesh_maker.gd`, run with `--script`, then import). It is
  **laid over, never added** (light added to white sand cannot be seen), carried by a
  saturated body against a darker rim with white kept for small hot spots, and runs on its
  layers' `age`, never `TIME`. A new effect is listed for `EffectWarmup`, or it hitches the
  first time it shows. **`tests/look.sh effects`** shoots an effect (`SHOT_EFFECTS`) or a real
  cast (`SHOT_SPELLS`, `SHOT_RING`) through its life on one sheet: judge an effect there, over
  the sand, before calling it done. Every look and colour is a placeholder for Roberto.
  **Gold is the core of every spell, and Rún is never drawn as fire**: a look's heart, glint
  and motes stand in the group `heart` and keep Rún's gold under any element
  (`Effect.heart()`); Rún is shells with a rim, clean rings, rays, glints and twinkling
  motes (the shaders' `grain`, `rim`, `glint`, `twinkle`), not smoke with embers, and a large
  surface is kept thin or it goes pale. **A spell's picture is drawn from the spell**
  (`SpellStudio.picture_of(plan)`, shown by `SpellIcon`): the studio stages the plan with the
  cast's own looks, held still at a moment of their lives (`Effect.hold_at()`), so a new
  shape that says how several of it stand and how large its look is (`arrange()`,
  `form_size()`) is drawn rightly without touching the studio; the lens holds what is drawn.
  `tests/look.sh effects` with `SHOT_ICONS` shoots them.
- **The Grimoire and the tree of skills are opened at a site to rest at** (Roberto, November
  2026; architecture §17): on no list of the pause menu (`MenuTab.on_overlay` off), a rest page's
  Grimoire and Level Up and the Tower's lectern open them by themselves
  (`PauseMenu.open_station_page()`), back returning to the rest page. **A spell is a draft until
  it is written for its price** (`Spell.price()`: its shape's, element's and steps' `price` in
  their files; `SaveData.buy_spell()`, over its own page or a new one), and only a written spell
  is set in a slot.
- **The Grimoire makes a spell from its base up** (architecture §17): a name (the player's;
  until then made from its element and shape), a shape and an element as rows of marked
  cells (`MarkCell`), the ten Principia as cells in his order, and steps that are taken in
  hand and moved earlier or later. Its cells are made once and repainted, never rebuilt, so
  the keys stay put. **The four slots are the D-pad's, and on a keyboard 1 Left, 2 Up,
  3 Right, 4 Down**; slot numbers in a save are Down, Up, Right, Left and do not move.
- **A spell is a recipe, and what it does is compiled, never stored** (the `[Action]` branch;
  architecture §13a): `SpellCompiler.compile()` is the one place its behaviour is decided, and
  the Grimoire's words and the cast both come from that plan. **A spell is a base the player
  sets (a name, a Shape, an element) and Principia that each change the spell as it stands**
  (the `[Effects]` branch, November 2026): the shape gives the plan its first part
  (`SpellShape`, `SpellPart`), and each step's rule changes the part it is handed and hands
  on the part the next step changes (`StepRule.apply()`), so a circle with Divergence is three
  circles, never a circle and a shot, and order is meaning. **A step never adds a thing of its
  own beside what was there, and every later step builds on all of what is there** (Roberto,
  November 2026): Creation makes again the spell as it ends up (`SpellPart.again`), and
  Convergence joins the several of the part in hand into one, larger (`joins`,
  `SpellGathering`: three beams bend back and rejoin as a larger beam), which the steps after
  it change; what a step means to a shape is the shape's hook (where several meet, where one
  ends, how it stays, how it comes back), never a branch on its key. What a Principium does is
  its rule's file
  (`magic/library/<nature>/<principium>.tres`, its script in `magic/rules/`), written against
  any shape; how a spell is cast is its shape's file and script (`magic/shapes/`,
  `world/magic/shapes/`: how several of it stand, what one does, how it comes back); a ring's
  or a skill's effect is a `SpellModifier`: never a branch in the compiler or the body. The rules, their lines and numbers are
  placeholders of mine for Roberto to rewrite; only Offensive is written. The ten Principia are
  listed in `Principium.order`, his order, wherever they are listed. A spell takes up to ten
  steps, as many as the journey has open (`SaveData.steps_open`, two at first; `open_step()`
  opens one for a grant, once: a band whose `Encounter.opens_step`, a `Pickup` that does).
  SOURCE.md still describes turns and a party of four, and stays his to rewrite.
- **The world is a flat placeholder plane** (the `[Effects]` branch, November 2026; architecture
  §15a): 1 km by 2 km at height 0 with the sea round it, its biomes laid out as rectangles in
  `world/layout.tres` and written into the terrain's maps by `world/terrain/plain_maker.gd`
  (then import and bake the moon's shade). **What grows where follows from the biomes' region
  and life**, never from code. **Mountains and buildings are `Block`s** (`world/blocks/`) in
  scenes of places (`world/places/`), and the city's are sized to what the walker reaches
  (architecture §15a's table, measured: measure again when a movement's number changes; the
  motion probe climbs the city's ledges). A probe that needs a slope or
  a cliff builds its own rather than leaning on the level, which is Roberto's to change.
- **The world runs standalone** from the editor, starting a fresh journey when none exists; the
  Tower stands in the world and a fresh journey starts inside it, so running the world runs
  the Tower. Keep it that way — it is how everything gets tested.
- **`documents/ARCHITECTURE.md` is checked, not trusted.** `python3 tests/doccheck.py` reads every
  code span in the design documents and reports the paths, classes, members and calls the codebase
  no longer backs. Run it after any rename and before saying the document is current. It
  over-reports (node names, enum members, the roadmap's proposed classes), so read the output
  rather than gating on it.
- **GDScript warnings stay at zero.**
  `python3 ~/Downloads/Skills/robertinho-developer/skills/godot/scripts/lint.py --godot "$GODOT"`
  lints every script headless through the editor's language server, on a scratch
  copy so the open editor's cache is never touched. The project turns on `untyped_declaration` and
  `inferred_declaration`, so the editor flags a missing type as it is typed.
- **The interface's look is generated, never hand-set.** Colours live in `interface/palette.gd`,
  every style in `interface/skin_maker.gd`, which writes `skin.tres` and `sand.tres`; run it with
  `"$GODOT" --headless --path . --script res://interface/skin_maker.gd` after changing either
  (twice, with an import between, when it says it drew a mark anew). A screen picks a type
  variation and never overrides a colour, font, size or style box; the menus probe checks both.
- **Over sky and sand the interface draws with what the world has, and nothing else** (the
  `[Visual]` pass, October 2026; architecture §17, "The drawn layer"): the twin crescent moons, the
  horizon, the Tower's axis and the four-pointed star, in line and flat tone — `SkyChart` behind a
  page, `Hairline` where a box would stand, a hard slab under the one thing in focus. A mark that
  draws itself reads its ink from the theme (`get_theme_color(&"line", &"Hairline")`, declared in
  `SkinMaker._drawings()`), never from a constant of its own. **A moon is its crescent and
  nothing else**, in the sky and in the interface: no dark part of a disc behind it (the moons
  are the story's Gods), its shape two numbers shared by both (`crescent` and `hollow` in the sky
  and the water, `Widgets.MOON_BITE` and `MOON_HOLLOW`). Not in the vocabulary: gradients on
  surfaces and cut corners (Roberto refused both in-engine), corner brackets, rotated squares,
  gold, glows (but for the two Roberto asked for: the moons' while the game loads, and
  `WordGlow`, the soft light behind words that stand on the world itself), texture over
  surfaces, and scales of ticks round a circle (they read as a compass). One large word or figure a page; everything that names something else is a
  `Kicker`. A rule is exactly as wide as what stands under it, and a star of a constellation
  never stands behind a model or on the chart's line.
- **`tests/look.sh menus` shoots the interface** (`SHOT_SIZE=1920x1080`, `SHOT_LIST` to choose the
  views, split by `;`: the HUD, a fight with its bars, a foe going in mist, the boss, every
  pause page, the Tower's panels, the roster with those not met, the recruit's page;
  `SHOT_PSEUDO=1` pseudolocalised, to find a word that skips `tr()` or has no room);
  **`tests/look.sh screens`** shoots what stands outside the pause menu (the title,
  its menu, the new-game page as it opens and with every answer changed, and the saves; the
  System page's settings pockets; and, asked for `flow`, six frames of the
  title half a second apart, or for `fall`, nine a quarter second apart from the press that
  opens its menu, to judge what moves); **`tests/look.sh sky`** shoots the night sky alone,
  views by yaw and pitch or toward the moons (`SHOT_DRIFT` for frames apart in time; judge it at
  Low, `SHOT_TIER=0`, his default, as well as Ultra); and plain **`tests/look.sh`** shoots the
  world from an eye to a point, or toward the moons (`SHOT_FOV` narrows the lens for them).
  Shoot before and after any change to a look and judge the pictures; a layout check that passes
  is not one. `SHOT_LIST=stars` walks every portrait and says which stars a model hides, with a
  map of the sky the models leave open: run it when a model or a lingering pose changes, and set
  the Party chart's `sign_field` and `sign_cover` from it.
- **Player text goes through `tr()`** (the template, before it is filled) and the string table is
  regenerated with `python3 tests/strings.py` when text changes; architecture §17b has the rules.
- **What names something is in title case, as a commit's title is** ("Motion and Control",
  "Keep Running after a Dash", "Put On"): headings, settings, buttons, actions, prompts'
  commands, names of things. What says something (a note, a status, a description) is a
  sentence. `tests/strings.py` lists the short lines that break it. A section's heading is a
  `SectionHead`, which keeps its own room over and under it.
- **The probe suite lives in `tests/probes/`** and runs with `tests/run.sh` (every probe, or the
  ones named), headless. Run it after every change that matters, and add or extend a probe for
  every new system. One-off investigation probes stay temporary: write, run, then delete the
  script and its `.uid`.
- **A test run touches nothing of Roberto's and nothing of the project.** `tests/run.sh` and
  `tests/look.sh` name the script to run in the environment (`BSWS_TEST_SCRIPT`), and the
  `TestHook` autoload (`tests/hook.gd`, the last one, inert otherwise) adds it beside the game:
  `project.godot` is never edited, so he can press Play in the editor while a run goes. Each run
  keeps its saves and settings in a scratch folder of its own (`BSWS_USER_ROOT`, read by
  `core/user_data.gd`), empty as a first launch finds it, so a probe or look that needs a save
  writes one first; `SHOT_PLAYER=1` begins a look from a copy of his, and `SHOT_SIZE` (as
  1600x900) is the run's window, which the hook sets (a size this screen cannot hold comes out
  as large as it can: his 2550 by 1438 cannot be shot here). A look's window is deaf to the
  keyboard and to controllers (the hook swallows every input that reaches it): it takes the
  focus as it opens, while he may be typing or playing. If the `TestHook` line is
  ever missing from `project.godot` (the editor can drop it when it saves settings it loaded
  before the line was there), the runners refuse to run: put the line back as the last autoload.
