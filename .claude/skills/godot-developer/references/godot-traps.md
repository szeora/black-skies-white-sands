# Godot 4 traps worth knowing before you debug

Each of these has cost real hours. They fail silently or with a message that points at the wrong
place.

## Names and types

- **A nested `enum` is shadowed by a global class of the same name.** `Job.Stage` broke the moment a
  `Stage` class existed. Godot's own globals collide too: `Side`, `Key`, `Error`, `Time`. Name nested
  enums for their role (`Beat`, `Camp`, `Glow`) and avoid single generic words for `class_name`.
- **An untyped `[]` literal is an untyped `Array` everywhere except a `return`.** Passing it where
  `Array[T]` is expected throws at runtime, and so does
  `var x: Array[T] = [a] if cond else []` — the `else` branch decides the literal's type. Returns are
  coerced, so `return []` is fine. Declare a typed local and append.
- **`Dictionary.keys()` returns an untyped `Array`.** Build a typed array by iterating.
- **A typed constant of nested array literals iterates as empty.** `const FOLDERS:
  Array[PackedStringArray] = [["a", "b"]]` prints its inner arrays whole, yet a loop
  `for one: PackedStringArray in FOLDERS` sees each with size 0, silently: a registry built that
  way found nothing. Keep such a table one level deep, or write each inner one as
  `PackedStringArray([...])`.
- **Static functions in a script an autoload loads can pin the whole class graph at exit.** A pause
  page with `static func describe(one: Character, journey: Journey)` made the engine report dozens of
  "resources still in use" on every quit; the same functions as instance methods did not. Keep
  helpers that reach into the game's classes non-static in anything an autoload instances, and check
  a plain boot for exit leaks after adding one.
- **A typed-array member of the script's own class leaks the script.** `@export var neighbours:
  Array[Area]` inside `area.gd` makes the script hold a reference to itself, reported at exit as
  "resources still in use: area.gd". Type the member as the engine base (`Array[Node2D]`) and return
  a typed `Array[Area]` from an accessor instead. Locals and return types are fine.
- **A local variable may shadow a method name** and make the call unreachable. Rename the local. The
  same goes for a base class's property (`basis`, `owner`, `size`, `name`) and a built-in function
  (`ease`, `lerp`): legal, warned, and a trap the moment someone reaches for the real one.
- **`x as T` is null on a mismatch, without a word**, so the error surfaces far away. `var x: T =
  value` fails at the line; when the mismatch is expected, check `is T` (or `is not T`) first.
- **The untyped globals return `Variant`**: `abs`, `clamp`, `lerp`, `max`, `min`, `round`, `sign`,
  `snapped`. Their typed forms (`absf`, `clampi`, `lerpf`, `maxf`, `mini`, `roundi`, `signf`,
  `snappedf`) are checked and faster.
- **`class_name` scripts are global**: two classes with the same name anywhere in the project is a
  hard error, including in `addons/`.
- **`%` binds tighter than `+`**, so a format string wrapped over two lines formats only its last
  piece: `"gap %d, " + "took %d" % [gap, took]` hands both values to `"took %d"`, which then comes
  back with its placeholders still in it, and nothing counts as a script error. Break the line
  where every placeholder ends up in the last literal, or put the whole string in brackets before
  the `%`. `scripts/audit.sh` reports the ones it can see.

- **Two sibling nodes with the same name in a hand-written `.tscn` both load, without a word.**
  A switch added as `[node name="Motion" parent="Frame"]` beside a heading of the same name: the
  scene instanced both, `%Motion` found the switch, and the heading quietly stopped showing in
  the game. Name every node for its own role, and keep `scripts/audit.sh`, which reports a second
  node at a path already declared.
- **A helper named `_set`, `_get` or `_notification` is taken for `Object`'s own virtual** and
  fails to parse over its signature ("the function signature doesn't match the parent"). Name a
  private helper for what it does (`_wear`, `_try`), never after a verb the engine owns.
- **`get_meta(name, null)` still errors when the meta is missing**: a null default is taken for
  no default. A list of rows looked up by a meta some rows lack (headers) printed an error on
  every lookup for weeks. Ask `has_meta()` first.

## Lifecycle

- **A typed `Dictionary[Node, …]` cannot even be asked about a freed key**: `get()`, `has()` and
  `erase()` all fail on it, and indexing it stops the script. Anything that keys by a body that can
  be freed under it (a party member stood down) keys by `get_instance_id()` instead and checks
  `is_instance_id_valid()`. (A freed object also compares equal to `null`, so a check that it
  "was there and is gone" must note that it was there before.)
- **`@onready` and `%Name` resolve when the node becomes ready.** A node that is added and *then*
  handed its data runs `_ready()` before the data arrives — do the work in the setter method, not in
  `_ready()`.
- **`_ready()` runs children-first.** A parent may touch its children in `_ready()`; a child may not
  assume its parent is ready.
- **`queue_free()` is deferred.** The node is still in the tree for the rest of the frame, still in
  `get_children()`, still counted. To rebuild a list now, `remove_child()` first, then `queue_free()`.
- **`await` across a scene change leaves you holding a freed node.** Read what you need into a local
  before travelling, and re-fetch `get_tree().current_scene` afterwards.
- **`is_instance_valid()` before touching anything you kept a reference to across frames.** Even
  `kept is Button` on a freed instance is a script error ("Left operand of 'is' is a previously
  freed instance"), not false.
- **Exported values are not set yet in `_init()`**: it sees the declared defaults, and the scene's
  values arrive after. Read them in `_ready()` or in the property's setter.
- **`get_tree().quit()` sends no `NOTIFICATION_WM_CLOSE_REQUEST`.** Code that saves or confirms on
  close never runs; `get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)` first.
- **An autoload must never be freed at runtime**; the engine crashes.
- **An overridden `_ready()` does not run the parent's.** Godot 4 calls only the most derived one,
  so a subclass that sets itself up there must call `super()` first, or whatever the base class
  readies (floor snap, groups) silently never happens for it.
- **`await get_tree().process_frame` resumes before that frame's `_process()` calls**: the signal
  fires as the frame starts. A probe that moves something and then awaits one `process_frame`
  reads the other nodes before they have reacted. Await two frames (or a `physics_frame` and a
  `process_frame`) before reading what a `_process()` changes.

## Threads

- **A node's place cannot be read off the main thread**: `global_position` and the transforms are
  thread-guarded, and a `WorkerThreadPool` task reading them errors. Hand the worker a snapshot
  instead, a `RefCounted` of plain values and packed arrays, which the owner replaces and never
  writes once handed out. Sharing a packed array is safe that way: they are copy-on-write, so a
  later write on the main thread copies it and leaves the worker's untouched.
- **Every task handed to `WorkerThreadPool` must be waited on**, `wait_for_task_completion()` even
  after `is_task_completed()` says it is done, or its bookkeeping leaks; a node that hands tasks
  out waits for the rest in `_exit_tree()`. A `Callable` to a method holds only its object's ID,
  while bound arguments are held, so put a task's input and output in a `RefCounted` passed as a
  bound argument and read it only once the task is done. A group task's callable gets the index
  first, then the bound arguments.

## Input

- **Godot 4.8 switches fullscreen on Alt+Enter by itself**, in every project
  (`display/window/size/enable_toggle_fullscreen_shortcut`, on by default), behind any saved
  fullscreen setting: the settings page and the next settings change then disagree with the
  window. Turn it off and answer `ui_toggle_fullscreen` in the settings, which also have to listen
  under a pause (`PROCESS_MODE_ALWAYS`).
- **4.8 infers a missing focus neighbour another way** (`gui/common/auto_focus_strategy`, Balloon
  by default, Legacy the old): a menu that never set its neighbours may walk differently after an
  upgrade. A menu probe that walks every page is what tells.
- **`_unhandled_input` never sees events a Control consumed.** A full-screen `Control` with the
  default `MOUSE_FILTER_STOP` silently eats every click; set `MOUSE_FILTER_IGNORE` on decorative
  layers.
- **`InputEventAction` is the clean way to drive input from a test**; `Input.action_press()` works for
  held movement but leaves the action pressed until released.
- **The real mouse fights a windowed test.** Any cursor movement over the window sends motion events
  that overwrite whatever aim state a probe set; disable the input handler or hide the cursor while
  measuring.
- **`Input.get_vector()` gives a round dead zone; a `Vector2` built from two axes gives a square
  one**, so diagonals start late. Use `get_vector()` for any stick or WASD pair.
- **A controller reaches every window on the system**, the editor included, unless
  `input_devices/joypads/ignore_joypad_on_unfocused_application` is on. Joypad buttons also send
  no echo events: a held D-pad repeats only if a `Timer` feeds `Input.parse_input_event()`.
- **`event.is_action_pressed()` on a stick or a trigger is true for every value past the dead
  zone.** A pull of R2 reports a run of values on the way down and on the way back, each one
  "pressed", so an action bound to an axis and read per event fires five or six times: a toggle
  flickers, a page spins, an End Turn on R2 ends the next turn too. Keys and buttons do not do
  this. Read every action that may be bound to an axis through one helper that latches on a push
  past a threshold and lets go under a lower one, and caches its answer per event so every node
  the event reaches agrees; test it by sweeping a real `InputEventJoypadMotion` through its values,
  since an `InputEventAction` press never shows it.
- **`InputMap.action_erase_events()` erases the controller's bindings too.** A settings page that
  rebinds a key that way, or applies stored key bindings at startup that way, leaves the action
  answering to no button on a pad. Erase only the events of the kind being replaced
  (`action_erase_event()` on each key or mouse button) and keep the rest.
- **`Input.parse_input_event()` with an `InputEventAction` is not a device.** A global `_input` that
  tells keyboard from controller (for button prompts) sees neither from a probe's presses; to test
  the switch, inject a real `InputEventJoypadButton`, then an `InputEventKey`.
- **Two actions bound to the same key both fire.** If one system opens a menu on `Escape` and another
  cancels on `Escape`, both happen — separate the bindings deliberately, and check the pad's
  bindings as well as the keyboard's: a pad has few buttons, so two actions often share one there
  while the keys keep them apart.
- **A SubViewport outside a `SubViewportContainer` gets no input at all.** Offer it the events
  yourself from the main viewport's `_input`: `push_input(event, true)` with a mouse position mapped
  into its canvas (its `size_2d_override` space, not its render size), then
  `if board.is_input_handled(): get_viewport().set_input_as_handled()`, so a focused button in it
  swallows a key the way one in the main viewport would. Forward `InputEventAction` too, or a
  probe's presses never reach it; send a pointer that leaves it one last motion off its rect, or its
  hover sticks. `grab_focus()` and `gui_release_focus()` belong to its own viewport.
- **A menu that rebuilds its list when a button is pressed loses the focus**: the pressed button is
  freed, nothing is focused, and the next key does nothing (a controller player is stranded).
  Keep the focus alive per menu: note the focused control's path of child indices under the menu
  every frame, and when the focus is gone while the menu is up, grab whatever stands at that path
  now, or the first focusable control under the nearest node of it still there.
- **Down from the last row a ScrollContainer shows can jump past the rows it hides** to whatever
  stands below the scroll (a Restore button), since the focus goes to the nearest control on
  screen, not to the next in the list. Chain a list's rows with `focus_neighbor_top` /
  `focus_neighbor_bottom` (the last one pointing at what follows) and turn `follow_focus` on.
- **`set_input_as_handled()` in `_input` keeps an event from the GUI and `_unhandled_input`, never
  from `Input` polling**: `Input.is_physical_key_pressed()` and `get_joy_axis()` still see it. That
  splits one set of keys between a menu and the world under it (walking under a pause overlay):
  the menu's `_input` takes the walking keys away from the GUI, and the walker polls them binding
  by binding, leaving out the menu's own keys, since `get_vector()` would count the arrows too.
- **A list whose first row points `focus_neighbor_top` at itself swallows the press**: the GUI
  "moves" the focus onto the same control and marks the event handled, so nothing outside the
  list (a row of tabs above it) ever hears up. To step out of a page when up has nowhere to go
  inside it, ask `focused.find_valid_focus_neighbor(SIDE_TOP)` in the page's `_input`, before the
  GUI moves the focus, and take the step yourself when the answer is null, itself, or outside the
  page.
- **Hover and focus are two selections.** A button keeps its pointed-at look until the mouse
  moves, so a key moving the focus elsewhere leaves two buttons lit. For one selection, give the
  focus to whatever the pointer moves onto (`Viewport.gui_get_hovered_control()` after a motion
  event), and when the focus moves off the button the pointer rests on, send that button
  `NOTIFICATION_MOUSE_EXIT`: it drops its hover look (and emits `mouse_exited`) though the mouse
  has not moved; send `NOTIFICATION_MOUSE_ENTER` when the pointer moves over it again.
- **While `focus_exited` runs, `gui_get_focus_owner()` is null**: the old owner is told before the
  new one is set. To know where the focus came from, remember the last owner in
  `Viewport.gui_focus_changed`.
- **`_unhandled_input` reaches a node's descendants before the node itself** (the group is walked
  in reverse tree order), so a page inside a menu can take `cancel` for itself — back out of a
  sub-mode — before the menu that owns it closes the page. Mark it handled.
- **`Input.parse_input_event()` takes a mouse position in window pixels**, not in the stretched
  canvas: with `canvas_items` stretch on a Retina or 1440p window, a point from
  `unproject_position()` lands short. Map it with `get_tree().root.get_final_transform() * point`.

## Physics and 2D

- **Layers and masks are not symmetric.** A body detects another only if its *mask* includes the
  other's *layer*. Decide the layer table early and write it down.
- **`Area2D` mouse signals need `input_pickable`** and a shape; `monitoring` only governs physics
  overlap.
- **`move_and_slide()` uses `velocity`**, so set `velocity` and call it — assigning `position`
  bypasses collision.
- **`CharacterBody2D` for top-down movement wants `motion_mode = MOTION_MODE_FLOATING`**, or it will
  treat one axis as gravity.
- **Y-sorting only applies inside a node with `y_sort_enabled`**, and a nested container breaks it
  unless it is sorted too.
- **A body wholly inside a trimesh's shell touches nothing.** A `ConcavePolygonShape3D` is only
  surfaces, so a thick wall built from one is hollow: a body set down inside it (a teleport to a
  spot behind a wall) collides with no face, an overlap test says the spot is clear, and the body
  can never get out. Before setting a body down outright, also require a clear line from someone
  known to be outside the wall (the leader) to the spot.
- **With Jolt, a body moved during a frame answers queries at its old place until the next physics
  step**, while one just added answers at once where it was added. Anything that casts rays in the
  same `_ready()` that moved a static body (a party set on the floor of a building that was just
  stood on the terrain) meets the old collision. Cast after a physics frame, or set the body where
  it belongs before it enters the tree.
- **A ray straight down a seam between two triangles of a trimesh can slip through it** (Jolt).
  Generated rings and discs whose seams fall on the axes put that seam exactly where things are
  set down (x = 0); turn the pieces half a piece off the axes.
- **An `AnimatableBody3D` with `sync_to_physics` reads back its old position.** Setting its
  `position` hands the move to the physics server and puts the node's transform back until the
  step has moved it, so `position.y = x` followed by a test of `position.y` sees the old value, and
  a lift that checks "have I arrived?" that way never says so. Keep the height being driven in a
  variable of its own, set `position` from it, and test the variable.

- **Interpolate planar steering as yaw angles.** In Godot 4.8.dev7, repeated
  `Vector3.slerp()` between almost parallel normalized ground headings produced axis-angle
  errors (an internally derived Y axis reached 1.0005). For movement constrained to XZ, use
  `atan2()` and `lerp_angle()`, then rebuild the direction with sine and cosine. The result
  remains planar and avoids the unstable tiny cross product. Check the actual moving party on
  a real renderer: the headless riding run did not reproduce the visual run's errors.

## Physics interpolation and cameras

- **With physics interpolation on, anything moved every frame must opt out.** A camera eased in
  `_process`, a tweened body, a billboard: set `physics_interpolation_mode` to OFF on it or its
  root, or it is drawn a physics step behind where it was put, and judders. Bodies moved in
  `_physics_process` keep it — that is what it is for.
- **Interpolation works on local transforms**: a child with `physics_interpolation_mode` off still
  moves smoothly with an interpolated parent, and only its own offset is left raw. A tween, an
  `AnimationPlayer` or a path follow that moves an interpolated node must run on the physics tick.
- **A teleport needs `reset_physics_interpolation()`**, called after the move, or the body glides
  over one step from where it was.
- **An interpolated camera reports where it is drawn, not where it is.** `Camera3D.get_frustum()`
  and `get_camera_transform()` follow the interpolated transform, which reaches a new place a frame
  late when the camera is moved outside the physics step. Read everything about a camera from
  `get_camera_transform()` — position, gaze and frustum together — so a stale frame is followed by a
  move you notice. Mixing it with the node's `global_position` once culled half a terrain for good.
- **Parents run `_process` before their children** (then by `process_priority`, lower first). A
  scene root that reads its child camera's transform in `_process` reads last frame's seat, and
  anything fed from it (a see-through cut, a marker) trails the camera by a frame, badly while it
  turns. Give the camera a negative `process_priority` so it is placed before anyone reads it.
- **A probe only sees an interpolation bug if it moves things outside the physics step.** Code
  resumed after `await get_tree().physics_frame` runs inside the step, where the new transform is
  taken at once; resume after `process_frame` to move things the way a game frame does.

## Physics cost

- **Godot 4.8's space queries can write into a result kept for reuse** (`intersect_ray_into()`,
  `intersect_point_into()`, `intersect_shape_into()`, `cast_motion_into()`, with
  `PhysicsIntersectRayResult3D` and kin) instead of building a Dictionary a call, and answer
  typed getters. One shared query and result serve a whole game when every query runs on the main
  thread and each result is read before the next query; `cast_motion_into()` returns false on a
  clear sweep, so read that as all of it rather than trust a reused result's last fraction. A
  ray cast down from over a character body meets the body itself: pass its RID to leave it out.
- **One concave shape across the whole world costs every body a check on every tick.** Its box
  overlaps everything, so every body pairs with it: a shore wall round an island cost Godot's own
  physics 1.8 ms a tick. Cut such colliders into pieces a few dozen metres across, each its own
  `CollisionShape3D`, so the broadphase only pairs the pieces near a body.
- **Jolt's `cast_motion()` passes through what the shape already touches where it starts.**
  Godot's own engine answers `[0, 0]` for a sweep that begins overlapping; Jolt answers `[1, 1]`,
  as if the way were clear. A camera arm swept as a ball from a leader standing with their back
  to a wall went straight through the wall. Sweep a ray along the same line as well and take the
  shorter, or test the start with `intersect_shape()` first.
- **Jolt is the faster engine for heightfields and triangle meshes**: switching
  `physics/3d/physics_engine` to "Jolt Physics" took 40% off the physics time of a heightmap
  world, with character movement unchanged. Projects made before 4.6 still say `DEFAULT`, which
  is Godot's own engine.
- **Jolt builds only a square `HeightMapShape3D` quickly.** Any other shape falls back to being
  built as a triangle mesh: a 1025 × 700 heightfield took 518 ms against 31 ms for 1025², and a
  6657 × 3713 map took 138 s against under a second. Cut a rectangular heightmap into square tiles
  (a power of two plus one samples a side, each sharing its edge samples with the next, padded
  past the map's edge), each its own `CollisionShape3D` placed at its middle; `Image.blit_rect()`
  cuts them without a loop.

## Rendering and drawing

- **Godot 4.8's contact shadows switch at run time, though they are a project setting.** The
  renderer reads `rendering/lights_and_shadows/contact_shadow/enabled` and `shadow_length` through
  `GLOBAL_GET_CACHED`, which re-reads after any `ProjectSettings.set_setting()`, so a graphics
  option can set them live. While on, they force the normal-roughness prepass whether or not a
  light casts them (on an M4 on battery, about 2 ms over a tier where nothing else asked for it,
  1.7 over one with SSAO or SDFGI, which paid for it already); only a light with shadows casts
  them, and every light's `shadow_contact_shadows_allow` starts on. Their
  `shadow_contact_shadows_blur` (1 by default) is noise stepped every frame for a temporal pass to
  settle: with no TAA, set it to 0.
- **Multi-bounce occlusion (4.8) is read once, when the renderer starts**
  (`rendering/lights_and_shadows/multi_bounce_occlusion/enabled`, a shader define): it takes a
  restart, costs a few instructions, and changes only what SSAO or an occlusion map darkens.
- **A `Trail3D` (4.8) grows only where frames are drawn.** It steps on the rendering server's
  `frame_pre_draw`, which a headless run never emits, so a probe sees it at no length. Its
  `color` and `color_gradient` stop at 1, so a trail that must bloom needs
  `MATERIAL_MODE_CUSTOM` and a shader raising `COLOR`; copy the engine's own trail shaders, not
  the class reference's tip, which adds a `skip_vertex_transform` they do not have. Offset 0 of
  `width_curve` and `color_gradient` is the head. An additive trail all but vanishes over a
  near-white ground; a mixed one shows.
- **`particle_flag_preserve_color` (4.8) multiplies the material's colour by the emitted one**,
  and only for particles emitted with `EMIT_FLAG_COLOR`. The material's `color` is a
  `source_color` (sRGB, made linear) while the emitted colour arrives as it is, so a share of one
  authored colour by another handed over as an emission must be worked out in linear light.
- **`_draw()` paints below the node's children.** A child `Control` covers whatever the parent drew;
  `show_behind_parent` flips it, for that parent only: the child still draws over every sibling
  drawn before its parent. A glow that reaches past its button onto the button above showed over
  that button's plate; `z_index = -1` puts it under every node of its layer at the default level.
- **`draw_set_transform()` holds for the rest of `_draw()`.** A helper that turns and scales one
  mark leaves every later line and polygon in that mark's space unless it sets the transform back
  (`draw_set_transform(Vector2.ZERO)`) before it returns: a constellation's lines were drawn
  shrunk round its first star once that star began to turn in.
- **`draw_colored_polygon()` rejects a duplicated closing vertex.** Build the polygon without it and
  append the first point only for `draw_polyline`.
- **Procedural detail smaller than a pixel shimmers.** Anti-alias with `fwidth`, and check at more
  than one window size.
- **`ThemeDB.fallback_font`** is the font to use for `draw_string` when no theme is in play.
- **A compute shader is a `.glsl` file starting `#[compute]`**, imported as an `RDShaderFile`;
  preloading one before the project has been imported fails with "no resource loaders". A headless
  run has no rendering device (`RenderingServer.get_rendering_device()` is null), so a
  `CompositorEffect` checks for it and skips.
- **A shader function must be defined above its first use**, `fragment()` included: one written
  after the stage that calls it fails with "No matching function found for ...", which reads as a
  wrong signature.
- **A shader function's parameter or local may not share a uniform's name** ("Redefinition of
  ..."), even in an include: name an include's parameters for what they are in the include, not after the
  uniforms callers will pass in. And **`light()` may not `return`** early; fold the test into a
  factor instead.
- **Switching `fog_mode` to Depth sets `fog_density` to 1.0**, and a scene saved so stores no
  density, since it matches what the mode sets: the fog then covers everything wholly from
  `fog_depth_end`, a wall of its colour, while the scene file and the property's listed default
  (0.01) both suggest a faint haze. Print `fog_density` as loaded before reasoning about a haze,
  and write the density into the scene.
- **Front faces wind clockwise.** An `ArrayMesh` built counter-clockwise as seen from where it is
  meant to be looked at is culled whole and draws nothing, with no error.
- **A spatial shader that names no diffuse mode lights as Lambert**, whatever the manual says of
  Burley being the default (measured on 4.7: a bare shader with no `render_mode` and one naming
  `diffuse_lambert` gave the same pixels; `diffuse_burley` gave others). A shader written to
  replace a `StandardMaterial3D` (Burley by default) greys a matte surface lit at a low angle
  until it names `diffuse_burley`; a `light()` of its own replaces the mode altogether.
- **A line that must read on any ground can pick its ink from the screen behind it**: a canvas
  shader reading `hint_screen_texture` a little blurred (`textureLod` at a coarse level) and
  choosing white over the dark and black over the light, turning over a short span of
  brightness. It is one rule for every such line, where a shadow under a pale line was a grey.
- **A `FontVariation`'s axes are keyed by OpenType tag.** `variation_opentype = {"wght": 600}` is
  taken silently as nothing, the face drawing at its default weight; key it by
  `TextServerManager.get_primary_interface().name_to_tag("wght")` (or the long name, "weight").
  Measure a word at two weights to see that it took: a theme asked for 600 for months and drew 400.
- **An OpenType feature applies only to text of a script the face files it under.** Zilla Slab
  files `tnum` under Latin alone (its default script carries only `zero`), and a run of digits by
  itself is script Common, which the shaper looks up under the default: `"1111"` kept its
  proportional figures while `"1011 ab"` took tabular ones. Read the face's GSUB script list (its
  table header is small enough to parse in a few lines) or shape both before trusting a feature.
- **A `source_color` uniform is the colour as picked, in sRGB**, and the shader receives it in
  linear, as a material's albedo does. A tint written as if it were already linear is converted
  again and lands near black: a sky's deep purple, given its linear numbers, rendered as plain
  black until it was written as picked.
- **`ShaderMaterial.get_shader_parameter()` returns null for a parameter the material never
  set**, not the shader's default, and `float(null)` is 0: a script that reads a parameter to lay
  something out works from zero without a word. Set every parameter a script reads, or ask
  `RenderingServer.shader_get_parameter_default()`, which answers null on the headless renderer
  (it compiles no shader): where a probe must see the default too, read it from `Shader.code`.
- **Screen-texture reads with mipmaps inside a branch draw seams.** Derivatives break where the
  branch changes, the sampler picks a coarse mip there, and a curve of blur follows every
  boundary. Read `hint_screen_texture` with `textureLod(..., 0.0)` and blend the sides with
  `smoothstep` instead of choosing one with `if` or `step`.
- **A canvas overlay that meets a line the 3D draws must be given the row the mesh really
  draws.** A ground mesh's far edge stands just under the mathematical horizon (ground 60 km
  off, seen from 30 m up, sits 0.6 px low), and an edge at a constant distance bows lower still
  toward the screen's sides, so an overlay that lays one tone over the sky and another over the
  sand shows the difference as a hairline along the line. Make the far edge one level line (the
  last row at a constant depth, not a constant distance), report its projected row and compare
  against that. Patching the rows by the line instead only moved the hairline: reading the
  screen's brightness there painted over every bright thing when read too widely, and a fill
  faded in by mixing colour and alpha separately brightened the rows where it faded (blend such
  things premultiplied).
- **A smoky meld between two grounds is one continuous field, soft where it turns and full of
  fine grain: not a blur, and not strokes.** Three tries were refused before one stood. A melt
  made by mirroring and feathering the screen texture read as low resolution at any render
  resolution. Shapes cut hard out of noise of four octaves read as a torn coastline of islands.
  Strokes drawn as a noise's zero line, thickened, tapered and traced, read as strange lines: a
  tapering stroke ends in a hairline hundreds of pixels long. What stood: one field (how far a
  point lies past the line, in the meld's own depth there, plus noise warped twice through
  itself), passed through a `smoothstep` whose breadth follows a finer noise, seven octaves in
  the last layer for filaments, two flat tones picked off the screen, and nothing worked out
  where the field cannot reach.
- **A sky shader's half-resolution pass is not a cheap layer to read back** on 4.7: a main pass
  reading `HALF_RES_COLOR` got a near-white sky, whatever the `AT_HALF_RES_PASS` branch painted
  (the buffer it reads is not that pass's own output there). Paint everything at full resolution
  and make it cheaper instead: skip the costly noise where a cheap field says nothing will show,
  and use simplex noise (four corners, not eight). And **a sky shader may not `return`** from
  `sky()`; branch with `if`/`else`.
- **Simplex noise swings almost twice as wide as gradient noise** (a standard deviation of 0.34
  against 0.19, both measured): swapping one for the other under tuned thresholds turned soft
  washes into hard marbling. Scale it to the spread the thresholds were set for.
- **A sky that moves on `TIME` is baked into its radiance map anew every frame.** Drive a sky's
  drift from a global shader uniform the game advances once a frame (and holds for reduced
  motion), never `TIME`, which also wraps every hour.
- **The volumetric fog lies over the sky too** (`volumetric_fog_sky_affect` 1.0 by default): a
  moonlit pale haze at the high tiers turned a purple night blue while the low tiers, with no
  fog, showed it purple. Lower it so every tier shows one sky, and judge a sky at the tier the
  player is likeliest to run as well as the highest.
- **Brightness above white swallows any change.** On a ground lit past white (a bright sand), a
  wisp that darkens its light by a tenth shows nothing; hold the light to what shows as white
  first (which looks the same), then lay the change, and expect the ambient light alone to fill
  most of white, so a change must be large in the light to be a few levels on the screen.
- **A shader's `TIME` wraps** at `rendering/limits/time/time_rollover_secs` (3600 by default) and
  counts from the engine's start, so motion that is not periodic over that length jumps once an
  hour, mid-session. Drive slow, wandering motion from a uniform the script advances every
  frame: it never wraps, and it can stand still for a reduce-motion setting with the picture
  held as it was, where zeroing `TIME` would snap it back to the start.
- **A texture a compute shader writes reaches materials through a `Texture2DRD`**, stepped on the
  render thread (`RenderingServer.call_on_render_thread`), and a global shader uniform can carry it
  to every material at once. Before freeing the device texture, point the global at an ordinary
  texture, or every frame until exit logs "is not a valid texture".
- **A flat sheet at exactly the level of the ground it meets is pierced by the ground's
  triangles**, which draws a sawtooth waterline. Stand the sheet a few centimetres higher and let
  its shader discard where the water has no depth; the smooth edge the shader computes then shows.
- **Waves summed from sines at wide angles interfere into a lattice**, very visible under a broad
  highlight, and eight trains are no better than four. Value noise's slopes show its square cells.
  For a rippled surface, use simplex noise with its gradient: it has no grid to show.
- **A spatial shader that reads `hint_screen_texture` is drawn in the transparent pass**: it sees
  the opaque image after any `PRE_TRANSPARENT` compositor effect has run on it, and is never run
  through that effect itself. Its `hint_depth_texture` holds only the opaque scene, which is what
  makes clear water and screen-space reflections from inside one shader possible.
- **`CAMERA_POSITION_WORLD` in a shadow pass is the light's camera**, so a fade or a cut worked out
  from the camera's distance also carves up the shadows (or wipes them). Measure from a global
  uniform the game sets each frame (the camera's position, the player's) so both passes agree.
- **Streamed dressing pops in when a cell is made as it enters the draw distance**: a whole
  MultiMesh square appears at once. Lay cells a lead beyond what is drawn (on a worker thread),
  keep them hidden until they come within reach, and dither every kind away over the last part of
  its reach round the player, so instances fade in as the player nears them.
- **A per-pixel dither shows as a grid once the 3D is drawn below the screen's resolution** (FSR,
  a render scale): each threshold cell is scaled up into a visible screen of squares, and an
  ordered 4 x 4 Bayer pattern shows its sixteen cells even at full size. For geometry that thins
  away (foliage opening round the player), cut against a noise laid in the world instead, a few
  clumps to the metre: it dissolves leaf by leaf and never shows the pixel grid. Keep a per-pixel
  threshold (interleaved gradient noise beats Bayer) for far fades nobody looks at closely.
- **A see-through cut worked out over the map misses what stands overhead**: a canopy over the
  player is level with them on the map, so a test of "nearer the camera than the player" there
  never cuts it. Measure along the 3D line from the camera to the player (a cone round it), which
  also reads on screen as a circle.
- **An interface put in the 3D scene on a mesh (a `ViewportTexture` on a quad) is drawn at the 3D's
  resolution**, so `scaling_3d_scale` under 1 (FSR) blurs its text, and it is fogged, tone-mapped
  and bloomed with the scene. To stand a panel in the world with crisp text, keep it in 2D: render
  the controls to a SubViewport and draw its texture through the camera each frame as a grid of
  small cells (`unproject_position()` per vertex, `RenderingServer.canvas_item_add_triangle_array`
  with the texture's RID); 8 × 8 cells follow the perspective with no visible bend. Map the pointer
  back through the panel's plane with `project_ray_origin()` / `project_ray_normal()`.
- **A transparent SubViewport's texture holds premultiplied colour**: drawn with the ordinary mix
  blend, every translucent panel in it comes out darker. Draw it with a `CanvasItemMaterial` at
  `BLEND_MODE_PREMULT_ALPHA`.
- **An autowrapped `Label` measured before layout reports the height of one word a line**: its
  width is still 0. Set `size.x` as well as `custom_minimum_size.x` before asking for
  `get_combined_minimum_size()`, and read a container's size from its minimum size in the frame its
  children are rebuilt, since `size` is only laid out later.
- **A `CompositorEffect` at `EFFECT_CALLBACK_TYPE_PRE_TRANSPARENT` filters the opaque scene only**:
  lines, particles and additive rims drawn after it stay crisp. The sky is where the depth buffer
  reads 0 (Godot's depth is reversed), which is how to leave it alone.

- **Anything that works over time puts out one-pixel lights.** TAA, FSR 2 and MetalFX temporal
  rebuild a pixel from earlier frames clamped to its neighbours' colours, and a star a pixel
  wide has no neighbour of its colour: the sky empties while the camera turns and creeps back
  when it stops. `use_taa` is the only setting there is, and nothing can be drawn after the
  resolve, so a starry game offers FXAA, SMAA and MSAA and the spatial upscalers (FSR 1,
  MetalFX spatial) and no others.
- **A point of light narrower than a pixel blinks as it crosses the grid**, antialiasing or not
  (MSAA does nothing inside a sky shader). Floor its width at about 0.8 of a pixel and dim it by
  as much as it is widened (`share = sigma² / wide²`), so it gives the same light at every
  resolution; `max(length(dFdx(dir)), length(dFdy(dir)))` on `EYEDIR` gives a pixel's angle and
  compiles inside `sky()`.
- **A directional shadow atlas costs by its area, whatever is cast into it.** On an M4, 8192
  over 4096 was 2.8 ms a frame; lengthening the shadows' reach cost nothing, and redrawing the
  ground into the shadow pass with a depth-only shader in place of one that can `discard` saved
  nothing either. Reach for the atlas size first.
- **The screen-space effects share one prepass.** SSAO, SSIL, SSR and SDFGI each need the
  normal-roughness prepass, so the first one switched on pays for it (about 1.5 ms at 1296
  lines) and the others are cheap beside it: turning one off saves little while another stays.
  Their quality is set on the server, not the environment (`environment_set_ssao_quality()`,
  `environment_set_ssil_quality()`, `environment_set_ssr_half_size()`,
  `gi_set_use_half_resolution()`), and applies to every environment at once.

- **A Button never asks a script for its minimum size.** `Button` overrides
  `get_minimum_size()` natively from its own text and icon, so a script's `_get_minimum_size()` on
  a Button subclass is silently ignored, and controls added inside a Button never grow it: a card
  built as a Button with its words in child labels clips them. Set `custom_minimum_size` from the
  children instead (on their `minimum_size_changed`).
- **A control fitted to its container's width must not read that container's size.** A
  container is never narrower than its children's minimum, so a line that sets its text to
  `box.size.x` and reports the width it drew as its minimum never shrinks: the box has already
  grown to the text unfitted. Take the room from what the box is anchored to
  (`parent.size.x * box.anchor_right - box.offset_left`), fit again on the parent's `resized`,
  and treat a width of 0 (not laid out yet) as "all the room there is", or the first paint is
  set at the smallest size.
- **A theme's nearest owner wins item by item, before any variation.** Lookup walks up from the
  control and, in each theme found, tries the control's types in order (its variation, then its
  class, then the base classes) before going on to the next theme. So a theme set on a subtree
  that defines only `Label.font_color` beats the project theme's `Caption.font_color` for every
  caption in it: a sub-theme meant to turn a part over (light plate, dark ink) must define every
  item the project theme does, built by the same code, or half its text keeps the other ground's
  ink. Setting the project theme itself on a node inside such a subtree turns that node back.
- **An instanced scene keeps its root's offsets unless the instance sets them all.** A
  SubViewportContainer scene saved with `offset_bottom = 600` and instanced with anchors to the
  screen's foot and only `offset_top` set stays 600 pixels below where it was meant to end: the
  instance measured 1520 tall instead of 920, and everything framed in it looked far too close.
  Write every offset (and `offset_bottom = 0.0`) on the instance, or measure its `size`.
- **Additive light vanishes over a bright ground.** A `blend_add` beam or glow adds to what is
  behind it, and white plus anything is white: over snow or white sand it cannot be seen at all.
  Mix it (`blend_mix`) in a colour darker than the ground, and keep additive light for dark
  backgrounds.
- **A skewed `StyleBoxFlat` shears past its own rect**, by `skew.x × height / 2` at two corners,
  while the content inside stays upright: a tall box (a card of text, a portrait frame) loses the
  ends of its first and last lines to the slant. Slant only single lines; keep anything holding
  text or a picture square.
- **A ScrollContainer gives its child the whole width**: a child's `SIZE_SHRINK_CENTER` does
  nothing there. To centre a grid in a page, shrink the ScrollContainer itself (with horizontal
  scrolling off, it is as wide as its child).
- **`set_input_as_handled()` in an `_input` under a late autoload starves the ones before it.**
  `_input` runs from the end of the tree back, so a node under the last autoload sees events
  before an earlier autoload that tracks the device in use; handling a controller button there
  left the game naming keyboard keys. Let a press through unless taking it is the point.
- **A theme item that is not there comes back as a default, without a word**: a colour asked for
  under a type the theme does not define is opaque black, a font the fallback. A widget's lines
  drew black after its type was renamed in the generator and the saved theme was not built
  again. Rebuild the theme after renaming a type, and let a probe that compares the saved theme
  with what the generator builds catch the rest.
- **A theme entry named after a built-in class is refused as a variation**
  ("A type associated with a built-in class cannot be marked as a variation"): `Popup`, `Panel`
  and the like. Name variations for their role (`FloatingText`).
- **Inside a light sub-theme, "pressed" and "focus" take that theme's focus colour too**: a
  toggle button held down and turned over at the same time shows the other ground's plate, dark
  on light. Give a button that is turned over by state its own variation whose pressed box is its
  rest box.
- **A button that is on never shows its words in the focus colour.** `font_focus_color` is given to
  the normal state alone; a toggle (a `CheckButton` above all) that is on draws as pressed, in
  `font_pressed_color`, and the `focus` box is then laid over it, so a switch whose pressed plate is
  its rest plate shows rest-coloured words on the focus plate: white on white. Either give pressed
  the focus look, or swap in a variation on `focus_entered` whose `font_pressed_color` is the focus
  ink. Hover the same: a hover state that can sit under the focus box needs words that read on it.

## Images, heightmaps and measuring

- **Box-filtered mips thin an alpha-cut texture out.** Averaging a leaf's edge makes half-clear
  texels the cut drops: a leaf sheet passed 23% of its texels at full size and 6% at its seventh
  mip, so the crown thinned to sticks with distance. Godot 4.8's importer keeps every mip's
  coverage to the full-size one (`mipmaps/preserve_alpha_test_coverage`, with
  `mipmaps/alpha_test_threshold` at the material's cut). Measure it by reading the passing share
  of each mip from the imported texture; pictures cannot show it through leaf flutter and wind.
- **A data map saved as an RGBA PNG is rewritten on import wherever its alpha is 0.** The texture
  importer's `process/fix_alpha_border`, on for a new file, fills the colour of transparent pixels
  from their neighbours, so data channels under a zero alpha (a lava map's volcanic share, where its
  heat is nothing) are lost. Set it false in the `.import`, and `detect_3d/compress_to` to 0 as
  well: otherwise the engine, seeing the texture used in 3D, switches it to VRAM compression on a
  later import, and `get_image()` then hands back compressed data a probe reads as zeros.
- **A 16-bit PNG is read as 8-bit.** Godot's PNG loader strips every channel to 8 bits, which cuts a
  heightmap into 256 terraces. Store heights as a float EXR.
- **Do not decode EXR at runtime.** The EXR codec is an editor module, and the Image importer keeps
  the raw file, so an exported game cannot read it. Import a heightmap as a `Texture2D` with *VRAM
  Uncompressed* and no mipmaps and read it back with `get_image()`: the floats survive, and the
  dummy renderer of a headless run hands them back too.
- **A `HeightMapShape3D` takes one sample per unit.** For a heightmap at half a metre a pixel,
  divide the heights by the pixel size and scale the shape back up by it, uniformly — a scaled
  collision shape must stay uniform, and scaling alone would squash the heights too.
- **An effect first instanced mid-game compiles its pipelines then** (a hit spark, a spell): with
  4.4's precompilation, keep one hidden instance in the scene from the start and the stutter goes.
  Changing MSAA, SSAO, SSR or SDFGI mid-game recompiles too; do it from a settings screen.
- **A vertex folded to a point in the shader still costs nearly a whole vertex run.** Grass whose
  unneeded blades collapse in `vertex()` pays for them anyway (measured: doubling the blades and
  folding half before any texture read still cost 80% of drawing them all). Save by cutting the
  mesh: rings of tiles with fewer vertices further out, a blade's tip one vertex rather than two.
  Width is nearly free when vertices are the bottleneck, so a sparser ring of wider blades covers as
  thickly. A ring can hand over to the next without a dither band if the next ring's mesh is a
  subset of its blades (every other cell) and the shader narrows the rest to nothing across the
  band while the kept ones widen and straighten to the next ring's shape.
  Cull full-mesh batches before submission when far captured LODs replace them; folding a
  high-detail tree after loading its vertex attributes does not remove that work.
- **Quality scaling must preserve the order of LOD bands.** A fixed close ring can swallow a
  middle ring when every other distance is multiplied by a low-quality draw scale. Scale the
  distance beyond the fixed close boundary instead, and check the lowest tier explicitly.
- **Alpha-blended materials never auto-instance** (opaque, scissor and hash do); many copies of one
  want a `MultiMesh`. Reading anything back from `RenderingServer` or `PhysicsServer3D` every frame
  stalls the server thread, and an RID does not keep its `Resource` alive — hold the resource.
- **A custom `light()` replaces the engine's lighting entirely**, diffuse and specular both. Write
  one only for what only `light()` knows — whether a spot is in shadow (`ATTENUATION`).
- **`load()` of a resource already in memory still costs about 0.1 ms** (0.12 ms measured on a
  small `.tres` in 4.7), cached or not. Keep what a hot path looks up — a `preload`, or a static
  dictionary filled on first use — rather than loading it per call; one lookup in an AI's inner
  loop once cost a planner 10 ms a turn.
- **`Performance.TIME_PROCESS` and `TIME_PHYSICS_PROCESS` are averages over the last second**,
  not the last frame; reading them each frame shows one value for a second at a time. Time frames
  yourself with `Time.get_ticks_usec()` to find a spike.
- **`viewport_get_measured_render_time_gpu()` reads 0 on macOS (Metal).** Time whole frames with
  vsync off (`DisplayServer.VSYNC_DISABLED`, `Engine.max_fps = 0`) and compare against a clean
  worktree of the last commit.

## Models and animation

- **The glTF importer rewrites bone names**: a `:` or `/` becomes `_`, so Mixamo's
  `mixamorig:Hips` arrives as `mixamorig_Hips`. Write a bone map against the imported names.
- **Retarget in the import settings, not by hand.** A `BoneMap` with `SkeletonProfileHumanoid`,
  set as `retarget/bone_map` on the Skeleton3D (`_subresources` → `"nodes"` →
  `"PATH:Armature/Skeleton3D"`, as `Resource("res://...")`), renames the skeleton to a unique
  `GeneralSkeleton` and its bones to the profile's; every clip then addresses
  `%GeneralSkeleton:Hips` and plays on any humanoid. Loops go in the same place
  (`"animations"` → `"idle"` → `"settings/loop_mode": 1`). The editor rewrites the `.import` with
  every default option for each listed clip — thousands of lines — and that is harmless.
- **Mixamo faces +Z; Godot faces -Z.** Turn the imported model half round under a pivot node, and
  move the pivot, or a pitch meant to nod forward nods backward.
- **A rider needs no riding clips.** Pin the rider's hips to a bone of the mount every frame
  (`skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin`, moving the rider's
  model by the difference between that seat and its own Hips), so it rides the gait's own bob;
  play any seated loop for the arms; and turn the legs astride in a `SkeletonModifier3D` that
  runs after the animation — for each thigh and shin, rotate the bone's global pose by the
  rotation from where its tip now points to where it should
  (`Basis(Quaternion(now, toward)) * pose.basis`, then `set_bone_global_pose`), thigh before
  shin. Every other clip the body has (a strike, a cast) then plays from the saddle unchanged.
- **Free animal packs come at any scale and carry each clip twice** (`Gallop` and
  `Armature|Gallop`), with an armature scaled 100 over a mesh in centimetres. Fit a model by the
  box its meshes fill once instantiated (walk every `MeshInstance3D`'s transform up to the root)
  to a length in metres, ask for clips by exact name, and set `loop_mode` on the loops yourself.
- **Match a creature's step to its ground speed from what it measures, not what it is told**: its
  drawn position's travel a frame, eased, over the pace the clip carries at rate 1. One body then
  animates right however it is moved — walked, tweened, carried as a child of something else.

- **`AnimationPlayer.play()` of the clip already playing does not start it again.** A second
  swing asked for mid-swing shows as one; follow the `play()` with `seek(0.0, true)` when the
  clip asked for is the one playing. To count repeats in a probe, watch
  `current_animation_position` fall, since the clip's name never changes.

## Tweens, pausing and time

- **A `Tween` created on a node dies with the node** and pauses with it. That is usually what you
  want; when it is not, create it on a node with `PROCESS_MODE_ALWAYS`.
- **Signals still reach a paused node**: its connected methods run even while its `_process` does
  not. Guard a handler that must not act during a pause.
- **`get_tree().paused = true` stops every node whose `process_mode` inherits.** The menu doing the
  pausing must be `PROCESS_MODE_ALWAYS`, and so must any fade it triggers on the way out.
- **A `SceneTreeTimer` can ignore time scale**: `create_timer(time, true, false, true)` is the
  hit-stop-safe form.
- **Headless runs uncapped**, so `delta` is tiny and wall-clock waits mislead. Use `--fixed-fps 60`
  and count frames — for game time. **Anything on a worker thread runs on wall time**, though: while
  a scene loads with `ResourceLoader.load_threaded_request()` a near-empty headless frame takes
  about 5 us, so 60 000 frames pass in a 0.3 s load, and `--quit-after` or a frame-count wait stops
  the run mid-load (it reports a parse error in the scene as the loader is torn down). Wait on the
  thing itself (the loader's status, a busy flag) with a cap in `Time.get_ticks_msec()`, and guard
  a test run with a wall-clock watchdog rather than `--quit-after`.

## Saving and data

- **JSON turns every number into a float.** Cast on the way in (`int(raw.get("day", 1))`).
- **`Vector2`, `Color` and friends have no JSON form.** Store components and rebuild.
- **Resource references must be saved as paths** (`resource_path`) and relinked with
  `ResourceLoader.exists()` before `load()`, or a renamed file breaks every save.
- **Version the save and refuse unknown versions.** Half-reading an old save produces bugs that look
  like gameplay faults.
- **`user://` is the only writable path.** `res://` is read-only in an exported game.
- **`FileAccess.WRITE` straight onto a save truncates it first**, so a crash, a full disk or a
  killed process mid-write leaves a torn file and a lost run. Write a temporary file, keep the old
  one as a backup, then `DirAccess.rename_absolute()` into place. `store_string()` returns whether it
  wrote (4.4 on); check it before the rename.
- **`FileAccess.get_modified_time()` counts whole seconds.** A cache of what files hold, keyed on
  it alone, serves the old contents of a file written twice inside a second (a test does that all
  the time); key it on the time and the length together.
- **An enum stored as its number is append-only.** Reordering or removing a member silently turns
  every old save's number into a different member; pin the numbers in a probe.

## Tooling and headless

- **A texture made in a headless `--script` run cannot be kept inside a saved resource.** An
  `ImageTexture` holds its pixels on the renderer, which a headless run lacks, so it saves empty;
  a `PortableCompressedTexture2D` saves, but always writes its `size_override` before its data and
  prints `Parameter "tex" is null` from `texture_set_size_override` on every load. Write the
  picture as a file (an SVG) and load it once the project has been imported: have the tool save
  nothing on a pass that wrote a file anew and say to import and run it again.
- **Test texture readback after in-place updates on a real renderer.** In Godot 4.8.dev7 the
  headless dummy renderer returned an `ImageTexture`'s initial pixels from `get_image()` after
  `update()` or `set_image()`, even after `changed` was emitted. A windowed run returned the new
  pixels. Use texture replacement in headless probes and a windowed check for cache invalidation
  after in-place edits.
- **Large scenes need a real-renderer capacity check.** A headless scene can pass while a
  windowed run exhausts the shared shader-instance buffer and repeatedly logs allocation errors.
  Batch distant geometry, omit unused instance uniforms, and size
  `rendering/limits/global_shader_variables/buffer_size` for the measured scene. Check the log
  after moving through its dense regions; a screenshot alone can hide missing shader values.

- **macOS `sed` has no `\b`.** A word-boundary rename with `sed -i ''` silently matches nothing;
  use `perl -pi -e 's/\bold\b/new/g'`. For a rename across a codebase, change by hand the few
  locals that would collide or read wrong, run the regex, then let the linter find what shadows.
- **`--import` first, always.** After deleting or adding `class_name` scripts the global class cache
  must rebuild, or every `class_name` fails to resolve.
- **`--script` tooling does not register autoloads**, so a mint tool cannot load a script that
  references one. Mint resources and scenes, not runtime behaviour.
- **The headless display server cannot do everything**: `keyboard_get_keycode_from_physical()` errors,
  window size defaults to 64×64 (which collapses anchored layouts), and no real input arrives. Guard
  those calls with `DisplayServer.get_name() != "headless"`.
- **GDScript warnings never appear in a headless run.** Only the editor and its language server
  report them; `scripts/lint.py` in this skill reads them from the language server.
- **"Leaked instances at exit" for `GDScript` objects** is usually the engine tearing down
  cross-referencing `class_name` scripts, not a node leak. Check the listed types before chasing it.
