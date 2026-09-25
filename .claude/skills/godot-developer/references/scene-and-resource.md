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
- **A resource shared by several nodes must never be written to at runtime.** Two units pointing at
  the same profile share it; per-unit state belongs on the node. This bug is silent and confusing.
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
  qualifies when it genuinely outlives scenes (save state, scene travel, audio, settings).
- Anything that must run while the tree is paused needs `process_mode = PROCESS_MODE_ALWAYS`.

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
- Keep `project.godot` edits minimal and legible; they are reviewed as code.

## Shaders

- Keep shader parameters uniform-driven and set them from a script that owns the visual, so the same
  shader serves several scenes.
- Anti-alias procedural detail with the pixel footprint (`fwidth`) instead of tuning constants per
  resolution, or it will shimmer at some window size.
- A `canvas_item` shader on a `ColorRect` is the cheap way to fill a 2D backdrop; give it explicit
  size and reference-height uniforms rather than assuming the viewport.
