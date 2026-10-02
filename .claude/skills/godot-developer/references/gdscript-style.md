# GDScript style

## Types are always explicit

Never use inferred assignment. The type is part of the documentation.

```gdscript
var index: int = 0                          # yes
var index := 0                              # no
var target: Entity = node as Entity         # yes
for entry: DropEntry in drops:              # loop variables too, where the engine allows it
var found: Array[Unit] = []                 # typed collections
var tallies: Dictionary[StringName, int] = {}
```

Two warnings keep this true without anyone remembering: turn on
`debug/gdscript/warnings/untyped_declaration` and `inferred_declaration` in `project.godot`.

**States, modes and reasons are enums, never `StringName`s.** `set_motion(&"slied")` compiles and
does nothing; `set_motion(Motion.SLIED)` does not compile. Keep `StringName` for keys that are
data (an audio cue, an item id), not for a closed set a `match` switches on.

**Integer division that means to drop the remainder says so**, or the warning stands:
`@warning_ignore("integer_division")` on the line above the statement, or `floori(count * 0.5)` for
a half. A division that should keep it takes a float operand.

Function signatures are fully typed, including the return:

```gdscript
func reachable(actor: Unit, reach: Action.Reach, from: Area = null) -> Array[Area]:
static func ordered(roll: Array[Unit]) -> Array[Unit]:
```

## Banners and sections

Banners are **exactly 99 characters**: `# ` followed by 97 `=` or `-`. Sections use `=`,
subdivisions inside a section use `-`.

```gdscript
# =================================================================================================
# ELEMENTS
# =================================================================================================

# -------------------------------------------------------------------------------------------------
```

The usual order is `ELEMENTS` → `METHODS` → `HOOKS` → `OPERATIONS`:

- **ELEMENTS** — signals, enums, constants, exports, then plain members. Separate the groups with
  `-` rules.
- **METHODS** — the public API other scripts call.
- **HOOKS** — engine callbacks (`_ready`, `_process`, `_draw`, `_unhandled_input`) and the virtual
  methods a subclass overrides.
- **OPERATIONS** — private helpers, prefixed `_`.

Not every file needs all four, and the order bends when a file genuinely reads better another way.

## Line width

**No line exceeds 99 columns**, including comments and strings. Wrap with `\` or inside brackets:

```gdscript
	var reach: Vector2 = spread.abs() * float(capacity - 1) * 0.5 + Vector2(split, 0.0) \
			+ PLATE_MARGIN

	lines.append("%s  %d damage%s%s" % [blow.target.title(), blow.amount, crit, tail])
```

Continuations indent by two tabs so they cannot be mistaken for a new statement.

## Comments

**Every function carries one brief comment line directly above it**, saying what it does — public
API and private helpers alike. One line, ending in a full stop, describing the *what* and, where it
is not obvious, the *why*. It sits between the blank line and the `func`, so the signature and its
description read as one block.

```gdscript
# Every entity standing in that area, whichever side it is on.
func get_units_in_area(area: BattleArea) -> Array[Entity]:

# Re-slots the bodies in one area so two of them never stand in the same spot.
func _arrange(area: BattleArea, snap: bool) -> void:
```

Beyond that line and the banners, comments are still rare: no explanatory comments inside a body, no
commented-out code. If a *line* needs a comment to be understood, rename things until it doesn't.
The one exception is a genuinely non-obvious engine workaround, which earns a single line — and
usually belongs in the architecture document instead.

## Names

**Names read clearly in at most 5 underscore-separated words**, and use as few as say the thing.

| Kind | Case | Example |
| --- | --- | --- |
| Variables, functions | `snake_case` | `guard_left`, `open_round()` |
| `class_name` | `PascalCase` | `UnitRecord`, `PhaseTurn` |
| Constants | `SCREAMING_SNAKE_CASE` | `BLOW_TIME`, `PARTY_SIZE` |
| Private members and helpers | leading `_` | `_worn`, `_arrange()` |
| Signals | past tense or noun | `turn_opened`, `felled`, `settled` |

**Prefer the conventional term for a standard system.** Saving, loading, audio, cameras and input
all have names the rest of the world already uses; use those rather than inventing a word for them.
A compound is better than a short word that loses the meaning — `get_units_in_area()` over `crew()`
— and a word is only worth inventing for something the domain has no word for. Public API first in
the file, private helpers after a separator.

## Every `-> void` ends on `pass`

Including functions with a body. Early `return`s are fine; the *final statement* is `pass`.

```gdscript
func settle_body(frames: int = SETTLE_FRAMES) -> void:
	_settle_frames = maxi(_settle_frames, frames)
	pass
```

Functions that return a value do not get a trailing `pass`.

## Collections

Typed `Array[T]` and `Dictionary[K, V]` are optimisation and documentation tools. Use them to replace
long `match` ladders, repeated branching and per-frame lookups — but only where they genuinely help.
A three-branch `match` is clearer as a `match`.

Building a typed array: declare the local typed, then append. Never rely on a literal.

```gdscript
func party() -> Array[UnitRecord]:
	var found: Array[UnitRecord] = []
	for one: UnitRecord in roster:
		if one.in_party:
			found.append(one)
	return found
```

## Tuning numbers

Every exported value a designer reads or edits lands on a **clean** number rather than whatever a
tuning session converged on. Odd values (`37.0`, `0.63`, `142.5`) are never committed, even when they
measured well.

| Quantity | Grid |
| --- | --- |
| Distances, speeds, damage, health | multiples of `8`, or `4` where `8` is too coarse |
| Durations in seconds | quarters: `0.25`, `0.5`, `1.25`, `2.0` |
| Ratios, multipliers, biases | quarters or clean tenths: `0.5`, `1.25`, `0.4` |
| Counts | whole numbers |

Round **toward the intent**, not toward the grid: if a probe says `312.4` is right, ship `320`, not
`256`. When a value genuinely needs to sit between two steps to feel right, the value wins.

This applies to `.tres` and `.tscn` exports exactly as to script defaults. It does not apply to
generated data — baked positions, navigation vertices, anything a tool emits.

## Error handling

- **No `push_warning` / `push_error` for asset validation.** Missing exports are caught in one
  dedicated pass over the finished game, not by scattering runtime warnings.
- Guard against the states that actually happen (`null` after a scene change, an empty roster) and
  let genuinely impossible states crash loudly.
- Never swallow an error to make a log quiet.
