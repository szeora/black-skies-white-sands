---
name: godot-developer
description: Use for any Godot or GDScript work — writing or reviewing engine code, scenes, resources, shaders, autoloads, project settings, editor tooling, game systems, or verifying that a Godot project still runs. Trigger it whenever Godot, GDScript, .tscn/.tres files, or game programming in Godot comes up, including planning and architecture discussions.
---

# Godot developer

The working agreement, house style, and hard-won engine knowledge for building Godot 4 projects in
GDScript. It is engine-general: every rule here holds for any Godot project.

**A project's own instructions win.** If the repository has a `CLAUDE.md`, a house rules file or an
`ARCHITECTURE.md`, read it first and follow it where it differs from this skill.

## How to work

1. **Read before writing.** Read the file being changed and the ones around it. Every codebase has
   local conventions; matching them beats any general best practice. **A design document is read
   as it is on disk today** (`git diff` on it first): the designer edits it between turns, and an
   uncommitted change there that you did not make is their decision, even over your own earlier
   draft of the same text.
2. **Check the architecture document first.** If `documents/ARCHITECTURE.md` (or equivalent) exists,
   read it before adding a system, and update it in the same session as the work. A stale
   architecture document is worse than none, because it is trusted.
3. **One coherent slice at a time.** Finish it, verify it, say what changed. Don't chain three
   systems together before the first one runs.
4. **Verify by running it, never by reading it.** See `references/verification.md`. Nothing is
   "done" until the engine has executed it.
5. **Run the style audit and the linter before reporting.** `scripts/audit.sh` catches the
   mechanical rules; `scripts/lint.py` prints every warning the editor would show, which no headless
   run ever prints. Keep the warning count at zero: one left standing hides the next.
6. **Prefer a rule the engine or a probe enforces to one that is only written down.** A project
   warning turned on, a probe check that pins a number, a typed enum instead of a string: each fails
   the moment the rule is broken, where a line in a guide fails only once it is remembered.
7. **Report faithfully.** If a probe measured something surprising, say so. If a diagnosis was
   wrong, correct it plainly. Never dress up a partial result as a finished one.

## Build behaviour, not looks

On a team where someone else owns the design and art:

- A system ships **functionally complete** — real states, real transitions, real timings, real edge
  cases — standing on a placeholder box, rectangle or one-frame clip.
- **Do not author what the designer owns**: level layout beyond bounds and connections, art,
  animation curves, final damage or pacing numbers, names of characters, items or abilities. Put in
  obvious placeholders and label them as placeholders.
- **Be the lead on engineering calls.** Choose the structure, name the trade-off, say plainly when an
  idea costs more than it gives — then build the agreed thing.
- An explicit instruction from the designer overrides all of the above.

## GDScript style

Full rules with examples in `references/gdscript-style.md`. The short form:

- **Types are always explicit.** `var index: int = 0`, never `var index := 0`. Loop variables too.
- **Section banners are exactly 99 characters**: `# ` plus 97 `=` (sections) or `-` (subdivisions).
  Order: `ELEMENTS` → `METHODS` → `HOOKS` → `OPERATIONS`.
- **No line exceeds 99 columns.** Wrap with `\` or inside brackets.
- **Every function carries one brief comment line directly above it**, public and private alike.
  Beyond that and the banners, no inline explanations. If a line needs a
  comment, rename things until it doesn't.
- **Prefer the conventional term for a standard system** over an invented one, and a compound over
  a short word that loses the meaning.
- **Names read clearly in at most 5 underscore-separated words.** `snake_case` members,
  `PascalCase` `class_name`, `SCREAMING_SNAKE_CASE` constants, leading `_` for private.
- **Every `-> void` function ends on `pass`.** Early `return`s are fine.
- **Typed collections** (`Array[T]`, `Dictionary[K, V]`) wherever they help.
- **Authored numbers are round**: distances and damage on multiples of 8 (or 4), durations in
  quarter seconds, ratios in quarters or clean tenths, counts whole.

## Scenes, resources and autoloads

Details in `references/scene-and-resource.md`. The short form:

- **One-word node names** (`Body`, `Machine`, `Grid`); duplicates take a number.
- **The interface's look lives in the `Theme`**, never in per-node overrides or StyleBoxes built in
  scripts; count them before an overhaul and drive the count to zero.
- **`unique_name_in_owner` for anything a script reaches**, then `%Name` — and remember `%Name`
  returns null if that flag is not set.
- **A folder's general script sits at its root** (`entities/entity.gd`), subfolders hold families of
  peers. No junk-drawer folders.
- **An autoload's root script never declares `class_name`** — the autoload name would be shadowed.
- **Resources are data, nodes are behaviour.** Authored constants belong in `.tres` files a designer
  can edit; runtime state belongs on nodes. A resource shared by many nodes must never be written to
  at runtime.
- **Hand-written `.tscn` needs `node_paths=PackedStringArray(...)`** on the node header for exported
  node references, or they silently never resolve.

## Systems that keep paying off

- **The State / StateMachine pair.** `bind` / `init` / `enter` / `exit` / `process` returning the
  next state / `handle(event)` / `interruptible()`. States are child nodes; transitions are exported
  `NodePath`s, so the flow is visible in the scene tree.
- **Compute → preview → apply.** A pure function computes what an action *would* do and returns a
  value object; one applier mutates the world. The same function then drives the UI preview, the AI's
  scoring and the real execution, so they can never disagree.
- **One mutation point.** Name the single place state changes (a runner, a director) and keep
  everything else read-only. It makes bugs findable.
- **Plan a sequence by playing it out and putting it back.** For an AI turn of several deeds where
  each builds on the one before, save every unit's mutable state, mute their change signals, apply
  each chosen outcome to the live objects, plan the next, then restore. It is far cheaper than
  cloning the scene, and the planner keeps using the same pure `outcome()` everything else does.
  Keep what is saved a typed snapshot class, not a positional array: every new thing a deed can
  change goes into it once, or the planner leaks it onto the field; and apply an outcome's records
  through methods the real applier shares (a Condition's `land()`), so the play-out cannot drift
  from what really happens. The snapshot covers every unit, so state one unit's action writes on
  **another** (who hounds whom, who was revived) belongs in it as much as the actor's own.
- **Totals worked out where the state changes, not where they are read.** A combatant asked for
  its frailty, its Guard bonus and a dozen other sums thousands of times a plan should keep them in
  fields recomputed whenever what it wears changes, and its passives merged into one when it is
  built; the reads then cost nothing and allocate nothing.
- **Input parity as a check.** When keyboard and controller must offer the same things, have a
  probe walk the input map's actions for that screen and fail on any bound on one and not the
  other; and when a menu takes its own keys instead of the focus, give every control
  `FOCUS_NONE`, so nothing else answers the same press.
- **Stage a sequence as marks on a clock, not as awaits.** When a job starts, work every moment
  of it out (the swing starts, the blow lands, the actor turns for home) from the clips' lengths
  and the distances, and count them on the job's own clock in the one place that steps it. What is
  shown then never decides what happens or when, a job pushed on top simply stops the clock under
  it, and one `instant` flag skips the whole show for tests and fast-forward.
- **Frame a shot on where its subjects are going to stand, not where they stand now.** A closing
  or establishing shot worked out from current positions goes wrong the moment anyone is still
  walking home (from a blow, a march-in): they walk out of it and leave the camera facing the
  wrong way. Decide the spots first, send everyone to them, and cut the camera to the frame of
  the spots; they walk into the shot.
- **Seeded randomness.** Randomness lives in a `RandomNumberGenerator` owned by the system that uses
  it and seeded from saved data, so a run replays identically and tests are deterministic.
  **Cast seeded content in a measure that is authored, never one worked out from something
  still being tuned**: shapes cast inside a circle whose radius came from another drawing's
  proportions all changed when that drawing was restyled (a rejected sample shifts every draw
  after it). Author the circle and let the drawing take its size from it; and before moving
  such a measure at all, cast every key at the old value and the new and count the shapes that
  differ, which a headless script does in seconds.
- **In a form of option rows, the focus chooses and the neighbours are whatever is chosen.**
  Left and right along a row answer it (`focus_entered` picks, as a press does, so what is lit
  is never two things); up and down go to the *chosen* option of the next row
  (`focus_neighbor_top` / `_bottom` set again on every repaint), so walking the page never
  changes an answer, and a grid of options is one row to the keys. Options kept back for later
  turn in on the shoulder keys, read in `_unhandled_input` so a text field on the same page
  still takes those keys as letters; a probe proves both by parsing a real `InputEventKey`
  with its `unicode` set, not only actions.
- **Signals up, calls down.** A child emits; the parent wires. Don't reach across the tree. A scene
  gets the context it needs handed to it (a signal connected, a method called, a `Callable` or a
  node reference set), and a node that spawns things emits the scene for its ancestor to add —
  `get_parent()` in a spawner is the smell. Such a scene runs standalone, which is how it is tested.
- **Whoever stops the player owns the hold.** Freezing input takes a typed reason (an enum) and
  holds stack, so one system letting go never frees the player from another's; never one shared
  `frozen` flag that the first to finish clears for everyone.
- **Frame a rule by search, not by numbers.** When a shot must keep something clear (a menu never
  over an enemy, a subject never behind a wall), list candidate framings in order of preference,
  test each against the rule with plain projection math, and take the first that passes, with a
  fallback when none does. Solve only when an input changes (hash them), not every frame. Hand-tuned
  offsets hold for the layout they were tuned on and break on the next one. Feed it sizes that do
  not change as the interface fills (count a label with the lines it may come to show, not the
  ones it shows now), or the shot is solved again, and jumps, every time something lands.
- **Save only what cannot be derived**, and version the format. What a list of saves sorts and
  groups by (its kind, its moment, its campaign) can live in the file's name and folder, so the
  list reads no file to order them. Refuse a version you don't know
  rather than half-reading it. **Write it atomically**: to a temporary file, the old one kept as a
  backup, then renamed into place; read the backup when the file will not parse (but not when its
  version is refused). An enum stored as its number is append-only, pinned by a probe.

## Engine traps

The list that actually bites is in `references/godot-traps.md` — read it before debugging anything
strange. The worst offenders:

- A **nested `enum` is shadowed by a global class of the same name** (and by Godot's own globals like
  `Side`). Name nested enums for their role.
- An **untyped `[]` literal** passed where `Array[T]` is expected throws at runtime, and
  `var x: Array[T] = [a] if c else []` is untyped too. Returns are coerced, so `return []` is fine.
- **`@onready` and `%Name` resolve when the node is ready** — a node added and then handed its data
  runs `_ready()` before the data arrives.
- **`await` across a scene change** leaves you holding a freed node.

## Verification

See `references/verification.md` for the full loop. Always:

```bash
GODOT="/path/to/Godot"                      # the project's engine binary
"$GODOT" --headless --path . --import       # first, always: rebuilds the class cache
"$GODOT" --headless --path . --fixed-fps 60 --quit-after 600
python3 scripts/lint.py --godot "$GODOT"     # the editor's warnings, which no boot log shows
```

For anything you cannot see, write a temporary `*_probe.gd` autoload that drives the game and prints
measurements, run it, read the numbers, then **delete the script, its `.uid` and its autoload line**.
A stale probe autoload breaks startup.

## Deciding without overthinking

Most questions in game work are cheaper to settle by looking than by reasoning, and every question
put to the designer costs them a context switch. So:

- **Look, then decide.** A screenshot settles a layout, a probe number settles a performance
  question, a frame of a clip settles which animation reads. Reach for them before a paragraph of
  analysis, and before asking. For a look, build the first version, shoot it, and judge the
  picture: three rounds of build-and-shoot settled a page that no amount of planning had.
- **Reversible and cheap: pick and build.** A placeholder number, a clip, a layout, a colour, a
  default: take the conventional choice, build it, look at it, adjust. Say in the report which
  one was taken so it can be overruled in a line.
- **Ask only what is theirs or costly to undo**: the feel, the look, a name, a design rule, or
  work that would be thrown away by the other answer. Batch such questions into one message.
- **Two plausible readings of a request**: build the one that changes less or matches the stated
  reference (the game they named), and say which reading it was.
- **A trade-off gets one line** — what it costs, what it gives, which way we went — not a survey.
- **A typeface is judged in place.** Fetch the open-licence candidates, set the real words in the
  real layout in the engine (the same size rules, the same ground, the same neighbours) and lay the
  results side by side on one sheet: a specimen page never shows how a face sits beside the rest of
  the screen (the guides' stock pairing, an inscriptional serif over a geometric sans, read on a
  two-line title as two names rather than one).

## Keeping this skill current

**This skill improves itself.** When the work turns up something worth knowing — a coding practice
that paid off or cost time, an engine behaviour, how well a program, a tool, a library or the
machine actually performs, a faster way to settle a kind of question — write it into the skill in
the same session, without being asked, where it will be looked for:

- an engine trap → `references/godot-traps.md`, under its heading: the symptom, the cause, the fix;
- a style or structure rule → `references/gdscript-style.md` or `references/scene-and-resource.md`,
  and `scripts/audit.sh` too when a machine can check it;
- a verification, measuring or tooling trick, or what a tool is good or bad at →
  `references/verification.md`;
- a way to decide faster → *Deciding without overthinking*, above;
- a change to how the work itself goes → this file.

The rules for editing it: **one fact, once**, in the place it is looked for; **correct or delete** an
entry the moment it proves wrong or stale; keep entries **engine-general** (what is true of one
project belongs in that project's `CLAUDE.md` or architecture document); an entry earns its place by
having cost or saved real time, so it never becomes a diary; **edit every copy of the skill
together** (the user-level one that loads, and any copy vendored into a project); and **say in the
report what was added or changed**. A project's own instructions still win over this skill, and an
explicit instruction from the designer still wins over both.

## Before saying it is done

- The engine imported and booted with no script errors, and `scripts/lint.py` reports nothing.
- The new behaviour was exercised and measured, not assumed.
- `scripts/audit.sh` is clean.
- Probes and their autoload lines are deleted.
- The architecture document matches the code.
- The report says what changed, what was verified, and what is still placeholder.
- Anything worth knowing that the work taught is written into this skill (above).
