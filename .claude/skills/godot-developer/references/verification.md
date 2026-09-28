# Verifying a Godot project

Nothing is done until the engine has run it. This is the loop.

## The two commands

```bash
GODOT="/path/to/Godot"                       # the project's engine binary

# 1. Import first, always. The global class cache must rebuild or every class_name fails.
"$GODOT" --headless --path . --import

# 2. Boot. Fixed fps so delta is sane; quit-after counts frames, not seconds.
"$GODOT" --headless --path . --fixed-fps 60 --quit-after 600
```

Read the output for `SCRIPT ERROR`, `Parse Error` and `Invalid access`. A clean boot prints the
engine banner and nothing else.

## Probe autoloads

For anything that cannot be seen from a boot log, write a temporary probe:

```gdscript
extends Node

var _fails: int = 0

func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)      # headless defaults to 64x64
	await _frames(2)
	# ... drive the game, assert, print ...
	print("PROBE done fails=%d" % _fails)
	get_tree().quit()
	pass

func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().physics_frame
	pass

func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
```

Register it **last** in `[autoload]`, run, read the numbers, then **delete the script, its `.uid` and
the autoload line**. A stale probe autoload breaks startup — and it will be the last thing you
suspect.

Rules that make probes trustworthy:

- **One probe at a time.** Two probes both building scenes fight over the tree.
- **Assert on observable state**, not on internals you just set.
- **Check a transition after a frame, not before.** Ending a turn sets a flag; the machine moves on
  the next `_process`.
- **Do not hold a node across a scene change.** Re-fetch `get_tree().current_scene`.
- **Use a scratch save slot and wipe it**, so a test never leaves a save where a player's would be.
- **`PROCESS_MODE_ALWAYS` on the probe** if it must keep running while the game is paused.
- Print a compact line of measurements (`"gaps %.0f %.0f %.0f"`), not a wall of text: the numbers are
  the point.

Keep the probe file outside the repository (a scratch directory) between phases, so it can be
re-run as a regression suite without ever being committed.

## Seeing the game

Screenshots are the only honest check on layout and feel:

```gdscript
get_viewport().get_texture().get_image().save_png("user://shot.png")
```

Run windowed (`--resolution 1280x720`, no `--headless`), let a few frames pass so tweens and
shaders settle, then save. On macOS the file lands in
`~/Library/Application Support/Godot/app_userdata/<project>/`.

Check anything anchored or font-measured at **two different window sizes**.

## The style audit

Run before reporting. `scripts/audit.sh` in this skill does all of it:

- inferred assignment (`:=`)
- lines past column 99
- banners that are not exactly 99 characters
- `-> void` functions that do not end on `pass`
- names longer than five underscore-separated words
- functions with no brief comment line directly above them
- scene `parent=` paths that name no declared node

## What "done" means

- Imported and booted with no script errors.
- The new behaviour exercised and measured by a probe or a screenshot.
- Style audit clean.
- Probes and autoload lines deleted.
- Architecture document updated in the same session.
- Report states what was verified and what is still placeholder.
