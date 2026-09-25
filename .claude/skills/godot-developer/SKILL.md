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
   local conventions; matching them beats any general best practice.
2. **Check the architecture document first.** If `documents/ARCHITECTURE.md` (or equivalent) exists,
   read it before adding a system, and update it in the same session as the work. A stale
   architecture document is worse than none, because it is trusted.
3. **One coherent slice at a time.** Finish it, verify it, say what changed. Don't chain three
   systems together before the first one runs.
4. **Verify by running it, never by reading it.** See `references/verification.md`. Nothing is
   "done" until the engine has executed it.
5. **Run the style audit before reporting.** `scripts/audit.sh` catches the mechanical rules.
6. **Report faithfully.** If a probe measured something surprising, say so. If a diagnosis was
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
- **Seeded randomness.** Randomness lives in a `RandomNumberGenerator` owned by the system that uses
  it and seeded from saved data, so a run replays identically and tests are deterministic.
- **Signals up, calls down.** A child emits; the parent wires. Don't reach across the tree.
- **Save only what cannot be derived**, and version the format. Refuse a version you don't know
  rather than half-reading it.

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
```

For anything you cannot see, write a temporary `*_probe.gd` autoload that drives the game and prints
measurements, run it, read the numbers, then **delete the script, its `.uid` and its autoload line**.
A stale probe autoload breaks startup.

## Before saying it is done

- The engine imported and booted with no script errors.
- The new behaviour was exercised and measured, not assumed.
- `scripts/audit.sh` is clean.
- Probes and their autoload lines are deleted.
- The architecture document matches the code.
- The report says what changed, what was verified, and what is still placeholder.
