# Scenes, resources, autoloads and project settings

## Node naming

**Every node has a one-word name**: `Body`, `Sprite`, `Machine`, `Grid`, `Strip`, `Rule`. Duplicates
take a number: `Pip1`, `Pip2`. A one-word name forces the node to have one job.

**`unique_name_in_owner` for anything a script reaches**, then `%Name` rather than a long path:

```gdscript
@onready var body: ColorRect = %Body
```

`%Name` resolves to **null** when the flag is not set on the node, and the failure only shows up when
something touches the member — set the flag in the scene at the same time you write the `@onready`.

Uniqueness is **per scene owner**. Two instanced sub-scenes may each use `%Rows` safely; two nodes in
the *same* scene may not.

## Scene composition

- A scene owns its own children and exposes behaviour through methods and signals, not by having
  other scenes reach into its tree.
- Prefer a small scene instanced many times over one scene with many near-identical branches.
- Give a scene a script only when it has behaviour. Pure layout needs no script.
- Keep the visual tree shallow; nest only for Y-sorting, transforms or containers that matter.
- **A scene gets its context handed to it** — a signal connected, a method called, a `Callable` or a
  node reference set by the parent — rather than finding it with `get_parent()` or an absolute path.
  Siblings never know each other; their common ancestor wires them. What cannot run without
  something the editor should say so: a `@tool` script's `_get_configuration_warnings()`.
- **Parent and child only when the child belongs to the parent** (would removing the parent remove
  it?). A spawner emits what it spawned and the level adds it; a node that must not inherit its
  parent's transform takes `top_level` or a plain `Node` between.
- **Set a node's properties before `add_child()`**: setters are cheaper outside the tree, and
  `_ready()` then sees them. Building a tree in script is slower than instancing a saved scene.

## Hand-written `.tscn`

Writing scene files as text is fine and often faster than describing editor steps, but:

- The root node needs its `script = ExtResource(...)` line; children need `parent="."` or the path.
- **Exported node references need `node_paths=PackedStringArray("field", ...)` on the node header**,
  or the `NodePath` is stored as a literal and silently never resolves:

```
[node name="Chosen" type="Node" parent="Command" node_paths=PackedStringArray("after_order")]
script = ExtResource("17_chosen")
after_order = NodePath("../Busy")
```

- Godot rewrites scenes it saves (adding `uid` attributes and reordering), so **re-read a file before
  editing it** if the editor has been open.
- After writing scenes or resources by hand, run `--import` before booting.

## Resources are data; nodes are behaviour

- Authored constants — archetypes, abilities, items, encounter tables — belong in `.tres` files with
  a small `Resource` script and `@export`ed fields, so a designer can edit them without code.
- **A custom `Resource`'s `_init()` parameters all need defaults** — the inspector constructs it with
  none — and a resource declared as an inner class never serializes; give it its own file.
- **A resource shared by several nodes must never be written to at runtime.** Two units pointing at
  the same profile share it; per-unit state belongs on the node. This bug is silent and confusing.
- **A scene's sub-resource is shared by every instance of that scene, and across scene changes
  while the scene stays cached.** A node that switches a flag on one (an `Environment`'s fog for a
  quality tier) and "remembers what was authored" in `_ready()` reads, in the next instance, what
  the last one left. Keep the authored value on the resource itself the first time it is seen
  (`set_meta`), or mark the sub-resource local to scene.
- `duplicate(true)` when a run needs its own mutable copy of authored data (a starting save, a
  template character), or the file on disk will accumulate play state.
- A `Resource` with a `class_name` can be created in the editor's inspector; keep the export list
  small and obvious.

## Autoloads

- **An autoload's root script never declares a `class_name`.** The autoload name is already a global
  identifier; a `class_name` of the same name shadows it and every reference fails with "cannot call
  non-static function on the class directly".
- Order matters: autoloads that others depend on come first in `project.godot`.
- An autoload scene (rather than a script) is the right shape when the service owns nodes — a fade
  layer, a pause menu, an audio pool.
- Keep autoloads few: global state is the thing that makes a project hard to reason about. A service
  qualifies when it genuinely outlives scenes (save state, scene travel, audio, settings) and keeps
  its own data. A helper with no state is a `class_name` with `static func`s (and `static var` for a
  cache), not an autoload.
- Anything that must run while the tree is paused needs `process_mode = PROCESS_MODE_ALWAYS`.
- **One autoload can wire every control in the game** by listening to `SceneTree.node_added` —
  from `_enter_tree()`, not `_ready()`: the autoloads after it and the first scene enter the tree
  before any `_ready()` runs, and their nodes would be missed. That is how every button gets a
  sound (or a tooltip, or analytics) without any screen remembering to. Let a control name its
  own behaviour in metadata, and play the common one deferred to the frame's end, dropped when
  the press's handler has already sounded for itself, so a unique button is never heard twice.
  A screen that disconnects everything from a signal it re-wires
  (`for linked in pressed.get_connections()`) strips the hook: disconnect only your own.

## Folder layout

- **A folder's general script sits at its root**, never in a subfolder: `entity.gd` in `entities/`,
  `skill.gd` in `skills/`.
- A subfolder holds a *family of peers* (`skills/forms/`, `units/library/`). A folder with no root
  script is a folder of peers, which is fine.
- No `tools/` that actually holds runtime nodes, and no `sundry/`-style junk drawer.
- Keep authored data under a `library/` (or similar) beside the script that reads it.

## Project settings

- Decide the stretch mode deliberately: `canvas_items` + `expand` for 2D games that lay out in a
  reference resolution; `disabled` when a 3D viewport and the UI must agree on size.
- Input actions are the only way input should be read — never hard-code keycodes in gameplay code.
  Name actions for intent (`interact`, `end_turn`), not for keys.
- Set the default clear colour to the game's own background so a missing backdrop reads as intended
  rather than as engine grey.
- Keep `project.godot` edits minimal and legible; they are reviewed as code. An editor open on the
  project keeps its settings in memory and writes them back when it changes one, so an edit made
  beside a running editor can be undone by it: say so, and have it reloaded.
- Settings worth turning on in any project: the `untyped_declaration` and `inferred_declaration`
  warnings (style), `input_devices/joypads/ignore_joypad_on_unfocused_application` (a pad drives
  only the focused window), and physics interpolation for anything moving on the physics tick.

## Text a player reads

- **Translate the template, then fill it**: `tr("%s joins you") % name`, never
  `tr("%s joins you" % name)`, which is a different string for every name. `tr_n()` for counts;
  `TranslationServer.translate()` where there is no object (a `static func`); it returns a
  `StringName`, which still takes `%`.
- **A control translates its own text** (auto-translation), so a data string set straight on a
  Label or Button needs no `tr()`, and the control's `text` stays the source string: never find a
  control by its text. **A control whose text is built from translated parts turns that off**
  (`auto_translate_mode` Disabled), or it translates the whole again and reads BBCode as words; so
  does a name that is not to be translated (the game's title).
- **Godot's template generator reads `tr()` calls and scene text only**, not constants of display
  text or a custom resource's string fields; a project with either needs its own extractor, or its
  text never reaches the translator.
- **Check a wording rule where all the text already is.** The tool that writes the string table
  holds every line a player reads, so it can also print the short ones that break a house rule
  on case (names in title case, sentences not), with a list of the lines that are sentences
  after all. A rule on wording kept only in a guide drifts with the next heading written.
- **Check with pseudolocalization**
  (`internationalization/pseudolocalization/use_pseudolocalization`): every string that passes
  through a translation shows accented and bracketed, so a screenshot shows at a glance what
  bypasses it, and where a label cannot fit longer text. A probe can lay in a `Translation` at
  runtime (`add_message`, `TranslationServer.add_translation`, `set_locale`) and read a line back.

## The interface's look

- **The look lives in the project's `Theme` and its type variations, never on a node.** A
  `theme_override_*` in a scene, an `add_theme_*_override()` or a `StyleBoxFlat.new()` in a script,
  and a StyleBox sub-resource in a scene are each a look no single change can reach; a theme that
  only names a font means every screen restates the rest and the game reads as the engine's
  default. A script may override what is data (a bar in its element's colour), not what is style.
- **Measure before proposing an overhaul**, and again as screens are moved over; the counts falling
  to zero is what "migrated" means:

  ```bash
  grep -rc --include='*.tscn' 'theme_override_' . | grep -v ':0$'
  grep -rc --include='*.gd' -E 'add_theme_[a-z_]+_override' . | grep -v ':0$'
  grep -rn -E 'StyleBox[A-Za-z]*\.new|sub_resource type="StyleBox' --include='*.gd' --include='*.tscn' .
  grep -rhoE --include='*.gd' --include='*.tscn' 'font_size[a-z_/"]* ?[=,] ?[0-9]+' . | grep -oE '[0-9]+$' | sort -n | uniq -c
  ```
- **Count what an accent colour already means before using it as decoration.** A game that authors
  colours on its data (teams, elements, attributes) needs a frame with none, or one gold ends up
  marking the selection, a keyword, a currency and a status at once. Colour that must read on both
  a dark and a light surface goes in a mark beside the word, not in the word's ink.
- **Generate the theme from the palette in code, and check it in a probe.** A script that builds
  the Theme (fonts, colours, style boxes, variations) and saves it as `.tres` keeps one source for
  every look; a second theme built by the same code for the other ground (a light plate) lets a
  part of the interface turn over by setting `theme` on its node. A probe that builds it again and
  compares it item by item with the saved file catches a palette changed without the theme being
  rebuilt, and a probe that greps scenes and scripts for `theme_override_` and
  `add_theme_*_override` keeps hand styling from creeping back.
- **A surface can be a generated nine-patch picture** (an SVG with cut corners or a gradient,
  written by the theme generator, loaded as a `StyleBoxTexture` whose texture margins cover the
  corners) when the look wants more than a colour; but try the flat version beside it first, since
  a designer may well prefer flat colour and a slant (`StyleBoxFlat.skew`) to gradients and cuts.
- **Fix a menu's size and shrink its words to fit**, rather than letting a card grow with its
  text: a list whose cards grow jumps whenever its text changes (a form toggled, a page turned).
  Set the words at the largest of a few sizes whose content height fits (`[font_size=n]` in
  BBCode keeps it out of theme overrides), refitting when the width changes.
- **A `custom_minimum_size` is a floor, never a ceiling**: a PanelContainer or a box of labels
  still grows with what is put in it, so a card "of a fixed size" is deformed the day its content
  is longer (more icons, a larger pool). To make the size hold, stand the content in a plain
  `Control` child, which asks its parent for nothing, with `clip_contents` on; and give every row
  that can run long a container of its own that reports a capped minimum width
  (`_get_minimum_size()` returning the lesser of what it holds and its room), lays its children
  out on `NOTIFICATION_SORT_CHILDREN`, and hides what does not fit behind a count. Hiding a child
  inside the sort is stable so long as the fit is worked out from every child, shown or hidden.
  Fit in steps before hiding anything: smaller icons, then a shorter form, then the count. Pin
  it with a probe that loads the worst case and checks the size did not change.
- **A `Label` is never lower than its face's line**, so a row that must stay a few pixels high
  (a pool's line of pips with its figure, sixteen pixels, four of them in a fixed card) cannot
  hold one. Draw the figure with `draw_string()` from `_draw()` and report the row's own height
  from `_get_minimum_size()`; the font and its size still come from the theme.
- **Set a name to a width, not a size.** A second line under a name (a cognomen, the name of an
  item beside its picture) reads as one block with it when it is drawn at whatever size makes it
  as wide as asked, between a least and a most size: work the size out from the string's width
  at the largest size, draw it, and keep the height of the largest size so nothing around it
  moves. Refit it when its room is laid out, since the first paint comes before any size.
- **A widget that draws itself takes its inks from the Theme too.** `Theme.set_color()` (and
  the other setters) accept any type name, so the theme generator can declare
  `Hairline.line` or `SkyChart.star` beside the built-in types, and the widget asks for them
  with `get_theme_color(&"line", &"Hairline")`: it then turns over with a sub-theme exactly as
  the built-in controls do, and no colour lives in the widget.
- **Depth without a gradient: a hard offset copy.** A `StyleBoxFlat` with `shadow_size = 1` and
  a `shadow_offset` of a few pixels draws a second, flat plate behind the first (in
  `shadow_color`), with a hard edge, and it follows `skew`. On the focus plate it lifts the one
  thing selected off its ground. A model gets the same from a `TextureRect` showing its
  SubViewport's texture a second time, a little to one side, through a `canvas_item` shader that
  writes one flat colour wherever the picture's alpha is.
- **One script, several drawn layers.** A plain `Control` can be drawn on through its `draw`
  signal (`layer.draw.connect(_draw_layer)`, then `layer.draw_arc(...)` inside it), so a widget
  can keep what turns or slides on a child it moves by `rotation` and `pivot_offset` and never
  redraws, and redraw only the small part that changes.
- **A turned label has to say how large it is turned.** A `Label` with `rotation` set still
  reports its level size, so a container lays it out wrong. Draw the text in a small Control
  with `draw_set_transform(origin, -PI / 2)` and return the string's size with x and y swapped
  from `_get_minimum_size()`.
- **Give anything that draws itself a share from 0 to 1 and one switch to skip it.** A rule
  that draws from its start, a figure that draws stroke by stroke and a list that arrives row by
  row all read one float inside `_draw()` (or one tween on `modulate`), set by a tween that a
  single static flag turns into "whole at once". That flag is the Reduce Motion setting and the
  probes' instant mode at the same time, and nothing ever waits on a reveal.
- **Measure what the camera or layout can afford before raising text sizes.** Text drawn on a
  panel the camera fits into a fixed share of the screen gets no larger on screen when its font
  grows; the panel grows and is drawn smaller. Find the panel's limit (the probe that frames it)
  and size the text to fit under it.
- **Take the look from what the designer has already made** (a mock-up, a card, the title screen in
  the repository) before a named reference game: it is their taste on the page, where a reference
  is described in words.

## Shaders

- Keep shader parameters uniform-driven and set them from a script that owns the visual, so the same
  shader serves several scenes.
- Anti-alias procedural detail with the pixel footprint (`fwidth`) instead of tuning constants per
  resolution, or it will shimmer at some window size.
- A `canvas_item` shader on a `ColorRect` is the cheap way to fill a 2D backdrop; give it explicit
  size and reference-height uniforms rather than assuming the viewport.
