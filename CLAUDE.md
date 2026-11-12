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
GODOT="/Users/grupotaak/Downloads/Jogos/Godot.app/Contents/MacOS/Godot"
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --fixed-fps 60 --quit-after 600
```

Godot 4.8 (a dev snapshot: dev 7, which `--version` names), GDScript only. Screenshots from a
windowed run land in `~/Library/Application Support/Godot/app_userdata/Black Skies White Sands/`.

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
- **The game is becoming an action RPG, and the fight of turns is switched off, not removed**
  (Roberto, November 2026; the `[Movement]` branch; architecture §15). Packs are fought in the
  world with the Base Attack; `Overworld.turn_based` (off) stages the old battle when on, which
  is how `battle/` is still run and probed, so keep it passing until he says to scrap it. A
  party is three. A walker's movement is its state machine (`world/walker.tscn`,
  `world/motion/states/`): a new way of moving is a new state node with its numbers as exports
  and the swing it opens, never a flag on `Walker`; presses go through `MotionState`'s tables.
  What a walker does on the move is its other machine's (`Actions`, `world/motion/actions/`): an
  ActionState never writes velocity, and its clip plays on the upper body alone.
  **Only the leader has equipment and spells.** Power and Essence are gone from what the player
  reads (they live on inside the switched-off battle, as Guard does); Energy is the walker's
  stamina, drawn as a `ChargeBar`.
- **A spell is a recipe, and what it does is compiled, never stored** (the `[Action]` branch;
  architecture §13a): `SpellCompiler.compile()` is the one place its behaviour is decided, and
  the Grimoire's words and the cast both come from that plan. What a Principium does is its
  rule's file (`magic/library/<nature>/<principium>.tres`, first and later), a new behaviour is
  a new phase script (`world/magic/phases/`), a ring's or a Trait's effect a `SpellModifier`:
  never a branch in the compiler or the body. The rules, their lines and numbers are
  placeholders of mine for Roberto to rewrite; only Offensive is written. The ten Principia are
  listed in `Principium.order`, his order, wherever they are listed.
  SOURCE.md still describes turns and a party of four, and stays his to rewrite.
- **The battle and the world each run standalone** from the editor, starting a fresh journey when
  none exists; the Tower stands in the world and a fresh journey starts inside it, so running the
  world runs the Tower. Keep it that way — it is how everything gets tested.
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
  views, split by `;`: every pause page, other Characters' profiles, and the battle plain, loaded
  and aiming); **`tests/look.sh screens`** shoots what stands outside the pause menu (the title,
  its menu, the new-game page as it opens and with every answer changed, and the saves; the
  System page's settings pockets; a fight's result; and, asked for `flow`, six frames of the
  title half a second apart, or for `fall`, nine a quarter second apart from the press that
  opens its menu, to judge what moves); **`tests/look.sh sky`** shoots the night sky alone,
  views by yaw and pitch or toward the moons (`SHOT_DRIFT` for frames apart in time; judge it at
  Low, `SHOT_TIER=0`, his default, as well as Ultra); and plain **`tests/look.sh`** shoots the
  world from an eye to a point, or toward the moons (`SHOT_FOV` narrows the lens for them).
  Shoot before and after any change to a look and judge the pictures; a layout check that passes
  is not one. `SHOT_LIST=stars` walks every portrait and says which stars a model hides, with a
  map of the sky the models leave open: run it when a model or a lingering pose changes, and set
  the Party chart's `sign_field` and `sign_cover` from it.
- **A blow is written into an outcome with `Outcome.strike()`, never appended to `blows`**: that
  is where it meets its target's Guard (barriers, each taking three quarters off one blow and
  spent by it), in the order the blows land. A probe may append a raw `Hit` to count a blow no
  barrier touches.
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
  as large as it can: his 2550 by 1438 cannot be shot here). If the `TestHook` line is
  ever missing from `project.godot` (the editor can drop it when it saves settings it loaded
  before the line was there), the runners refuse to run: put the line back as the last autoload.
