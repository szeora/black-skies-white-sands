extends Node3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LOOK_RATE: float = 0.003
const FAST: float = 4.0
const RISE: StringName = &"terrain_preview_rise"
const FALL: StringName = &"terrain_preview_fall"
const STOPS: Array[NodePath] = [^"Valley", ^"Cliff", ^"Forest"]
const ACTIONS: Array[StringName] = [&"slot_1", &"slot_2", &"slot_3", &"slot_4"]

@export var speed: float = 64.0

@onready var terrain: Terrain = %Terrain
@onready var camera: Camera3D = %Camera

# =================================================================================================
# METHODS
# =================================================================================================

# Frames a terrain point from a low aerial view, reading its height from the composed ground.
func visit(at: Vector3) -> void:
	var target: Vector3 = terrain.ground_at(at)
	camera.position = target + Vector3(96.0, 64.0, 128.0)
	camera.look_at(target)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts above the protected Tower plaza and clears the unrelated placeholder volcano's globals.
func _ready() -> void:
	_bind_key(RISE, KEY_E)
	_bind_key(FALL, KEY_Q)
	RenderingServer.global_shader_parameter_set(&"lava_area", Vector4.ZERO)
	visit(Vector3.ZERO)
	pass

# Flies the inspection camera with movement, local rise and fall actions, and the game's dash.
func _process(delta: float) -> void:
	var across: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var motion: Vector3 = camera.basis * Vector3(across.x, 0.0, across.y)
	motion.y += Input.get_action_strength(RISE) - Input.get_action_strength(FALL)
	camera.position += motion.limit_length() * speed * delta \
			* (FAST if Input.is_action_pressed(&"dash") else 1.0)
	pass

# Removes the inspection controls when leaving the preview scene.
func _exit_tree() -> void:
	InputMap.erase_action(RISE)
	InputMap.erase_action(FALL)
	pass

# Turns while the right mouse button is held, jumps to landmarks, or frames the whole continent.
func _unhandled_input(event: InputEvent) -> void:
	var mouse: InputEventMouseMotion = event as InputEventMouseMotion
	if mouse != null and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		camera.rotation.y -= mouse.relative.x * LOOK_RATE
		camera.rotation.x = clampf(camera.rotation.x - mouse.relative.y * LOOK_RATE, -1.5, 1.5)
		get_viewport().set_input_as_handled()
	for index: int in range(ACTIONS.size()):
		if event.is_action_pressed(ACTIONS[index]):
			visit(Vector3.ZERO if index == 0
					else (terrain.get_node(STOPS[index - 1]) as Marker3D).global_position)
			get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"map"):
		var middle: Vector2 = terrain.extent().get_center()
		var above: float = terrain.extent().size.y * 0.5 / tan(deg_to_rad(camera.fov) * 0.5)
		camera.position = Vector3(middle.x, above * 1.1 + terrain.height_range().y, middle.y)
		camera.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
		get_viewport().set_input_as_handled()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Registers an inspection-only key without editing or replacing the game's input settings.
func _bind_key(action: StringName, key: Key) -> void:
	InputMap.add_action(action)
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)
	pass
