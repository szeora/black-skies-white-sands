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

## Lint: the warnings only the editor shows

**GDScript warnings never reach a headless run's output.** Shadowed names, integer division,
unused parameters and the typing warnings live in the editor's script panel and its language
server, and nowhere else — a clean boot log says nothing about them. `scripts/lint.py` gets them:

```bash
python3 scripts/lint.py --godot "$GODOT"          # from the project root
```

It rsyncs the project to a scratch copy (so a headless editor never touches the `.godot/` cache
of an editor the designer has open), starts `--headless --editor --lsp-port`, opens every script
through the language server and prints each diagnostic with its warning code. About 45 s on a
175-script project, nearly all of it the editor starting; it exits 1 when anything is reported.
The project's own warning settings apply, so turning on `debug/gdscript/warnings/
untyped_declaration` and `inferred_declaration` makes the engine enforce "types are always
explicit" — free when the code already complies. The `unsafe_*` warnings are loud on any code that
reads JSON or `Dictionary.get()`, so they earn their place only on typed-through code.

## Probe autoloads

For anything that cannot be seen from a boot log, write a temporary probe. **A probe runs
against the player's saved settings and saves unless it sets what it depends on**: a check that
passes for months can fail the day the designer changes a toggle, and when it does, look first for
a real bug it has uncovered (state kept between scenes), then pin the setting in the probe.
**The headless audio driver never finishes a sound**: `AudioStreamPlayer.playing` stays true, so
assert what was asked to play (a last-played field), never that something stopped.
**A test run shares neither the player's files nor the project file.** A harness that set the
player's saves aside and put them back failed twice over: two runs that overlapped put back each
other's leftovers (a probe's journey turned up as the newest save on the designer's title), and
anything the player saved while a run went was undone by the restore. And a probe registered by
editing `project.godot` runs inside the game the designer starts from the open editor meanwhile.
Give the game one place that says where the player's files are (a static `path()` every save and
settings path goes through), have it take a scratch folder from an environment variable in
debug builds, and add test scripts through a small permanent autoload that reads their path
from another variable, does nothing without it and refuses to run one with no scratch folder
named. The runner then only makes a `mktemp` folder and sets two variables: nothing to put
back, runs may overlap, and a run cut short leaves nothing behind. Never clean a designer's
user data folder yourself, a test's leftovers included: say what is there and let them.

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
- **Engine signals can be emitted from a probe** to stage what hardware does:
  `Input.joy_connection_changed.emit(0, false)` pulls a controller; `Input.parse_input_event()` with
  an `InputEventAction` presses a button.
- **Break things on purpose to test recovery.** Truncate a save file by hand and check the loader
  reads the backup; plant a save from a future version and check it is refused.
- **Pin what must never change**: the numbers of an enum a save stores, so a reorder fails a check
  rather than a player's save.
- **A runner that swaps `project.godot` to register probes must not run while the game is being
  played from the editor**, which reads the file as it launches; keep full-suite runs to one per
  change when someone is testing.
- **Put the scene at rest before measuring where things are.** A probe that builds a scene and
  measures two frames later measures its opening: both sides were still walking on, so "the blow
  landed 12 m from its target" was the probe's own mistake. Call the scene's instant placement, or
  wait its intro out, first.
- **A check keyed on who acts first, or on the first entry of a list, breaks when the data
  changes.** Pick what the check needs by what it is (the first card that deals damage), and read
  the expectation off the thing picked (the pose its own data names), not off a literal.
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

**Wait out time as well as frames before a shot.** On a fast display forty-five frames pass
before a half-second tween ends, and a line that draws itself was shot half drawn; await a timer
as long as the longest reveal after the frames.

**Where a 3D figure leaves room on a page can be measured.** A SubViewport's texture
(`get_image()`) carries the figure's alpha: sample it on a grid in the window's coordinates,
through every pose and model the page can show, and print the union as text (a digit a cell for
how many cover it). A constellation's sky was set from that map in one go, after a strip beside
the figure, chosen from one pose, failed: the other poses reached 60 to 304 px further in.

**Shooting a scene through a temporary look probe**: register it as the last autoload in a copy
step that restores `project.godot` on exit (a shell `trap`), run windowed with `--resolution`,
have the probe drive the scene (change it, open a page, inject an `InputEventKey` to pass a
"press any button"), save PNGs to a scratch folder named by an environment variable, then quit.
An autoload that changes the scene straight from its `_ready()` logs "Parent node is busy
adding/removing children": await one `process_frame` first. Shoot every view of an interface
before changing its look, with one script kept in the repository, so "before" exists and
"after" is the same frame.
macOS has no `timeout`; `perl -e 'alarm shift; exec @ARGV' 240 "$GODOT" ...` is the watchdog.

On macOS, `sips -Z 1600 shot.png --out small.png` shrinks a screenshot of several megabytes
before it is read, and `qlmanage -t -s 1600 -o <dir> file.pdf` renders a PDF's first page to a
PNG when no PDF tool is installed (a designer's reference sheet, say); it rasterises a generated
SVG mark the same way, with no window, which is the quick check on a shape a tool has drawn.

**Reference games can be looked at, not only read about.** A search returns words, but stills
can be fetched: `curl` with a browser's User-Agent from interface libraries (Interface In Game),
a game's own update pages and wikis, then opened with the image reader and measured (where
things sit as shares of the screen, how large the largest word is beside the smallest). Keep the
files in a scratch folder so a second pass need not fetch again, cap the collecting (a pass that
only gathers returns nothing), and say of every claim whether it was seen in a still, read in
an article or remembered. Motion cannot be seen in a still: say so.

**Motion is judged from a strip of frames.** Have a look script save a frame every few frames
through a transition (a page arriving, a line drawing itself), then tile the strip into one
picture and read that: a page of `<img>` tags rendered off screen by a headless browser shell
(`chrome-headless-shell --screenshot=sheet.png --window-size=1920,720 file://…/sheet.html`,
installed into a scratch folder with `npx @puppeteer/browsers install chrome-headless-shell`)
shows a dozen frames in one read, with no window opened.

**Paint a shader term flat to see whether it reaches the screen.** A volcano's ash looked
unapplied in every shot; setting its albedo to pure red times its share for one shot showed it
was there all along, a 0.05 albedo under a bright moon tone-mapping to mid-grey. One flat-colour
shot settles "is this term on" faster than any reading of the code.

**Make sure two pictures show the same data before calling one of them wrong, and when a
designer reports the same mismatch twice, remove its cause.** A designer's "this constellation
is flipped from the one on the Party page" came from two different characters: shapes cast by
one procedure from different keys share a structure, and so read as mirror images of each
other. Shooting both views for the same character showed the code agreed with itself, and the
report came back all the same, because the shots and the saves they looked at kept showing
different characters. The cure was to make the thing one (a sign that no longer depends on the
name), not to explain why two pictures differed.

**A line too faint to be sure of is settled by numbers.** Print a column of pixels across the
suspect row, then for each row the mean, along the row, of a pixel less the average of the two
rows above and below it: a row that stands out alone is a line, a run of small values is the
picture's own curve. That found a hairline's cause in one pass (a fade over three rows that
brightened them) after several shots had only shown that something was there.

**A layout that measures even can still look uneven.** The eye weighs a word by the bulk of its
letters (its small capitals, its x-height), not by its tallest: two words set the same distance
from a line, one standing on it and one hanging from it by its capitals, read with the standing
one nearer. When a designer says so, balance the bulk, and measure gaps from the shot with every
known mark on the line (a star, a rule) left out of the scan, or the mark is what gets measured.

**A layout check that passes is not a picture.** "The leader stands at the edge and nobody covers
them" passed while the screenshot showed the whole party down a slope behind a rock. Take the
screenshot before trusting a check about what the player sees, then write what it showed to be
wrong into the probe as a check of its own (a line of sight sampled over the heightfield, the
ground level under every body).

## Measuring

- **Time code with `Time.get_ticks_usec()` over many runs**, averaged: one run measures the cache,
  not the code. Profile, fix the largest cost, profile again; a frame costs the slower of CPU and
  GPU, so a CPU saving under a GPU-bound frame buys nothing.
- **Custom monitors** (`Performance.add_custom_monitor("game/planner_ms", callable)`) graph in the
  editor's Debugger > Monitors while the game runs from the editor, and read back in game with
  `Performance.get_custom_monitor()`. The callable must return a number of zero or more.
- **The ObjectDB profiler** (Debugger, 4.6+) snapshots every live object; diff two snapshots to find
  a leak or an orphaned node.
- **Physics-interpolation mistakes show at 10 ticks a second**: drop
  `physics/common/physics_ticks_per_second` for one look and every missed
  `reset_physics_interpolation()` or per-frame move streaks visibly.
- **A key a probe presses lands on the next frame**: `Input.parse_input_event()` queues the event,
  so a probe that presses and at once waits `while runner.busy()` sees nothing pending, moves on,
  and then fails a check against a deed that is only now starting. Await a frame or two after a
  press before waiting on what it sets off.
- **A scene a probe adds to the root plays beside the scene already running**: in a windowed
  screenshot the title (or whatever the main scene is) draws through it. `change_scene_to_packed()`
  to see it alone.
- **A windowed measurement that comes back suspiciously fast may have been paused**: the game's
  own pause (a lost controller, a key reaching the window while the user works on the machine)
  stops the world, so nothing moved and nothing streamed. Look at a screenshot from the run, and
  have the measuring probe close the pause menu every frame.
- **A timing check failing may be the user's open editor**: with the editor showing the world
  scene, one probe's shore field took 0.5 s in one run and 2 s in the next. `pgrep -fl Godot`
  shows an editor (`-e`) before a timing failure is called a regression; say which it was.
- **A windowed A/B on a shared machine drifts by a few percent between runs** (26.7 to 28.5 ms for
  the same build). Take two samples of each side and interleave them before calling a difference.
- **Time graphics options against each other in one run, interleaved over rounds**: each trial
  set, ninety frames to settle, then 150 timed, the whole list two or three times over, and the
  least or the median of each reported. Single runs a minute apart differed by more than most
  of the options being compared.
- **What a HiDPI screen costs is lines drawn, not the screen**: with the 3D at a fixed number
  of lines and scaled up, each further hundred lines over 1080 cost about 1.7 ms on an M4 with
  the heavy lighting on. Make the render resolution its own option before tuning anything else.
- **An experiment with a renderer project setting can take the machine down.** One run with
  `rendering/driver/depth_prepass/enable=false` on Forward+ and Metal ended with the Mac
  restarting. Try such a setting last and alone, with nothing unsaved and nothing of the
  player's set aside in a temporary folder, and take the line back out before anything else.
- **The pipeline-compilation monitors** show shaders compiled mid-game; a rise outside a loading
  screen is a first-play stutter the developer's warm driver cache hides.
- **A setting's effect apart from motion: shoot both sides in one run, a few frames apart.**
  Shots from separate runs differ by every animation, the wind and the poses, and a difference
  map of them shows only that. Set the option, let it settle, hold `Engine.time_scale` at 0, shoot,
  switch, wait three frames, shoot again, and diff the pair (shaders on `TIME` still move a
  little). Contact shadows changed 12% of a forest's pixels that way and under 1% of open sand.
- **Diff pictures without Python's imaging libraries** with a headless `SceneTree` script run
  against a folder holding nothing but an empty `project.godot` (`--path` to it, `--script
  res://diff.gd -- a.png b.png map.png`): the mean difference, the share changed, and a map.
- **What a new engine version added, all of it**: the release posts list highlights only.
  Sparse-clone `doc/classes` and `modules` at both versions (a dev snapshot is not tagged in the
  main repository: fetch its commit by the full hash, which the GitHub API gives for the short one
  `--version` prints) and diff the XML by class, method, member, constant and theme item; then read
  a feature's pull request as a diff
  (`https://patch-diff.githubusercontent.com/raw/godotengine/godot/pull/N.diff`) for how it really
  behaves: whether a setting is read once or every frame, what it costs when off, what it skips.
- **A Mac on battery with the editor open times high**: Medium read 14.5 ms that measured 8.2 on
  the same scene before. Compare options within one run and report the differences, and say
  under what power the run was.

## Timing a shader

A windowed frame time on a laptop is not a measure of one shader: the same sky timed twice swung by
a factor of two (the compositor, the machine's other work, its heat), a vsync or frame cap left on
pins every reading at 16.4 ms, and `viewport_get_measured_render_time_gpu()` read 0 on Metal in 4.7
(in 4.8 dev 7 it reads, and is the cleaner of the two clocks). Turn vsync and the cap off through
the game's own settings (a tier set afterwards puts them back), measure a few hundred frames per
view, compare old and new in the same run more than once, and when the numbers still wander, reason
from counted work instead (noise samples per pixel inside and outside the costly region) and say
which it was.

## The style audit

Run before reporting. `scripts/audit.sh` in this skill does all of it:

- inferred assignment (`:=`)
- lines past column 99
- banners that are not exactly 99 characters
- `-> void` functions that do not end on `pass`
- names longer than five underscore-separated words
- functions with no brief comment line directly above them
- scene `parent=` paths that name no declared node, following a scene's inherited base and the
  scenes it instances (a panel inheriting a page frame places its nodes under the frame's)

**Commit only on its exit status 0.** Twice in one session a commit went in while it reported a
long comment line, because the report was read after the commit and not before.

**Read its exit status, or the whole report, never the tail.** The sections run top to bottom and
the last ones are usually clean, so `audit.sh | tail` showed "clean" while a line of 113 columns
and sixteen scene paths were being reported above it.

**Its columns are bytes on macOS**, whose awk is not UTF-8 aware: an em dash counts three, so a
comment wrapped at 99 characters by an editor or `textwrap` is reported at 101. Wrap a line that
holds one two columns shorter.

## What "done" means

- Imported and booted with no script errors; `scripts/lint.py` clean.
- The new behaviour exercised and measured by a probe or a screenshot.
- Style audit clean.
- Probes and autoload lines deleted.
- Architecture document updated in the same session.
- Report states what was verified and what is still placeholder.
