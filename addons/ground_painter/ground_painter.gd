@tool
extends EditorPlugin

# The ground painter: paints the terrain's ground map straight onto the ground in the 3D view,
# after the painterly terrain a Godot user shared, whose splat map is painted live. Select the
# Terrain node, switch "Paint ground" on in the 3D view's toolbar, pick a layer (rock, damp, life,
# or the free fourth) and drag over the ground: each drag lays GroundBrush dabs along its path,
# erasing with "Erase" on. The ground shows the paint at once, the grass fields grow grass where
# life is laid on thick when a stroke ends, every stroke is one step of undo, and the map is
# written back to its file (world/terrain/ground.png) on "Save" or whenever the scene is saved.
# Re-running the placeholder generator writes over whatever was painted.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LAYERS: Array[String] = ["Rock", "Damp", "Life", "Free"]
const DAB_GAP: float = 0.3
const SHOW_EVERY: int = 60
const REACH: float = 4000.0

# -------------------------------------------------------------------------------------------------

var _bar: HBoxContainer = null
var _on: CheckButton = null
var _layer: OptionButton = null
var _size: SpinBox = null
var _strength: SpinBox = null
var _hardness: SpinBox = null
var _erase: CheckButton = null
var _save: Button = null

var _terrain: Terrain = null
var _map: Image = null
var _shown: ImageTexture = null
var _brush: GroundBrush = GroundBrush.new()
var _painting: bool = false
var _before: Image = null
var _touched: Rect2i = Rect2i()
var _last: Vector3 = Vector3.INF
var _last_shown: int = 0
var _dirty: bool = false

# =================================================================================================
# HOOKS
# =================================================================================================

# Puts the painter's controls in the 3D view's toolbar, hidden until a terrain is selected.
func _enter_tree() -> void:
	_bar = HBoxContainer.new()
	_on = _toggle("Paint ground")
	_layer = OptionButton.new()
	for index: int in range(LAYERS.size()):
		_layer.add_item(LAYERS[index], index)
	_layer.select(2)
	_bar.add_child(_layer)
	_size = _number("Size", 0.5, 40.0, 0.5, 4.0)
	_strength = _number("Strength", 0.01, 1.0, 0.01, 0.25)
	_hardness = _number("Hardness", 0.0, 1.0, 0.05, 0.5)
	_erase = _toggle("Erase")
	_save = Button.new()
	_save.text = "Save"
	_save.pressed.connect(_save_map)
	_bar.add_child(_save)
	add_control_to_container(CONTAINER_SPATIAL_EDITOR_MENU, _bar)
	_bar.hide()
	pass

# Takes the controls away again.
func _exit_tree() -> void:
	remove_control_from_container(CONTAINER_SPATIAL_EDITOR_MENU, _bar)
	_bar.queue_free()
	pass

# Whether the painter works on a node: only on a terrain.
func _handles(object: Object) -> bool:
	return object is Terrain

# Takes the terrain being edited, keeping a map already painted on it.
func _edit(object: Object) -> void:
	var picked: Terrain = object as Terrain
	if picked != _terrain:
		if _dirty:
			_save_map()
		_map = null
		_shown = null
	_terrain = picked
	pass

# Shows the controls while a terrain is selected, and ends any stroke when it is not.
func _make_visible(visible: bool) -> void:
	_bar.visible = visible
	if not visible and _painting:
		_end_stroke()
	pass

# Paints while the left button is held over the ground, once painting is switched on; everything
# else goes on to the editor as usual.
func _forward_3d_gui_input(camera: Camera3D, event: InputEvent) -> int:
	if _terrain == null or not _on.button_pressed or _terrain.ground_map == null:
		return AFTER_GUI_INPUT_PASS
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_begin_stroke()
			_paint_at(camera, button.position)
		else:
			_end_stroke()
		return AFTER_GUI_INPUT_STOP
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _painting:
		_paint_at(camera, motion.position)
		return AFTER_GUI_INPUT_STOP
	return AFTER_GUI_INPUT_PASS

# Writes the painted map back to its file whenever the scene is saved.
func _save_external_data() -> void:
	if _dirty:
		_save_map()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# A labelled on-off switch in the toolbar.
func _toggle(title: String) -> CheckButton:
	var toggle: CheckButton = CheckButton.new()
	toggle.text = title
	_bar.add_child(toggle)
	return toggle

# A labelled number in the toolbar.
func _number(title: String, least: float, most: float, step: float, value: float) -> SpinBox:
	var label: Label = Label.new()
	label.text = title
	_bar.add_child(label)
	var number: SpinBox = SpinBox.new()
	number.min_value = least
	number.max_value = most
	number.step = step
	number.value = value
	_bar.add_child(number)
	return number

# Starts a stroke: the map read from the terrain if not yet, and kept as it was for the undo.
func _begin_stroke() -> void:
	if _map == null:
		_map = _terrain.ground_map.get_image().duplicate() as Image
		if _map.is_compressed():
			_map.decompress()
		_map.clear_mipmaps()
		_map.convert(Image.FORMAT_RGBA8)
	_before = _map.duplicate() as Image
	_touched = Rect2i()
	_last = Vector3.INF
	_painting = true
	_brush.layer = _layer.get_selected_id()
	_brush.radius = _size.value
	_brush.strength = _strength.value
	_brush.hardness = _hardness.value
	_brush.erasing = _erase.button_pressed
	pass

# Lays dabs from the last spot to where the mouse meets the ground now, close enough together
# that a fast drag leaves no gaps, and shows the ground painted every so often.
func _paint_at(camera: Camera3D, screen: Vector2) -> void:
	var hit: Vector3 = _terrain.ground_hit(camera.project_ray_origin(screen),
			camera.project_ray_normal(screen), REACH)
	if not hit.is_finite():
		return
	var from: Vector3 = hit if not _last.is_finite() else _last
	var steps: int = maxi(ceili(from.distance_to(hit) / (_brush.radius * DAB_GAP)), 1)
	for step: int in range(1, steps + 1):
		var rect: Rect2i = _brush.dab(_map, _terrain, from.lerp(hit, float(step) / float(steps)))
		if rect.has_area():
			_touched = rect if not _touched.has_area() else _touched.merge(rect)
	_last = hit
	if Time.get_ticks_msec() - _last_shown > SHOW_EVERY:
		_show()
	pass

# Ends a stroke: shown in full, kept as one step of undo, and handed to the grass.
func _end_stroke() -> void:
	if not _painting:
		return
	_painting = false
	if _touched.has_area():
		_show()
		var undo: EditorUndoRedoManager = get_undo_redo()
		undo.create_action("Paint the ground")
		undo.add_do_method(self, &"_put_region", _map.get_region(_touched), _touched.position)
		undo.add_undo_method(self, &"_put_region", _before.get_region(_touched),
				_touched.position)
		undo.commit_action(false)
		_dirty = true
		_refresh_grass()
	_before = null
	pass

# Puts a stretch of the map back as it was (or as it was painted), for undo and redo.
func _put_region(region: Image, at: Vector2i) -> void:
	if _map == null:
		return
	_map.blit_rect(region, Rect2i(Vector2i.ZERO, region.get_size()), at)
	_dirty = true
	_show()
	_refresh_grass()
	pass

# Shows the ground drawn with the map as painted so far.
func _show() -> void:
	var shown: Image = _map.duplicate() as Image
	shown.generate_mipmaps()
	if _shown == null:
		_shown = ImageTexture.create_from_image(shown)
	else:
		_shown.update(shown)
	_terrain.preview_ground_map(_shown)
	_last_shown = Time.get_ticks_msec()
	pass

# Lays every grass field in the edited scene again over the map as painted.
func _refresh_grass() -> void:
	var root: Node = EditorInterface.get_edited_scene_root()
	if root == null or _shown == null:
		return
	for node: Node in root.find_children("*", "GrassField", true, false):
		(node as GrassField).refresh(_map, _shown)
	pass

# Writes the painted map back to the terrain's ground map file and has the editor import it anew.
func _save_map() -> void:
	if _map == null or _terrain == null or _terrain.ground_map == null:
		return
	var path: String = _terrain.ground_map.resource_path
	if path.is_empty():
		return
	var error: Error = _map.save_png(ProjectSettings.globalize_path(path))
	if error != OK:
		push_error("The ground map could not be written to %s: %s" % [path, error_string(error)])
		return
	EditorInterface.get_resource_filesystem().reimport_files(PackedStringArray([path]))
	_dirty = false
	pass
