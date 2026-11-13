class_name ScrollingField
extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

const STEP: float = 1.0 / 60.0
const STEPS_MOST: int = 3
const GROUP_SIZE: int = 8
const PUSH_SIZE: int = 32

# -------------------------------------------------------------------------------------------------

var focus: Node3D = null

var _device: RenderingDevice = null
var _shader: RID = RID()
var _pipeline: RID = RID()
var _picture: RID = RID()
var _scratch: RID = RID()
var _binding: RID = RID()
var _stamps: RID = RID()
var _shown: Texture2DRD = null
var _corner: Vector2i = Vector2i.ZERO
var _owed: float = 0.0
var _started: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# How wide one cell of the square is, in metres.
func cell_size() -> float:
	return _span() / float(_cells())

# =================================================================================================
# HOOKS
# =================================================================================================

# Readies the step on the rendering device the game draws with and hands the materials the
# picture; with no device (a headless run) the field simply never changes.
func _ready() -> void:
	if RenderingServer.get_rendering_device() == null:
		return
	_shown = Texture2DRD.new()
	RenderingServer.call_on_render_thread(_start)
	RenderingServer.global_shader_parameter_set(_map_name(), _shown)
	pass

# Steps the field sixty times a second, the square following the focus a whole cell at a time.
# What the materials read is one picture, handed over once and written into from then on: the
# two pictures a step passes between used to be shown turn about, and swapping the picture
# behind a global sampler has every material that reads it made again, which for the grass was
# most of the frame (30 ms of 34 on the PC, by tests/look.sh bench).
func _process(delta: float) -> void:
	if _shown == null or focus == null:
		return
	_owed = minf(_owed + delta, STEP * STEPS_MOST)
	var cell: float = cell_size()
	while _owed >= STEP:
		_owed -= STEP
		var middle: Vector2 = Vector2(focus.global_position.x, focus.global_position.z)
		var corner: Vector2i = Vector2i(((middle - Vector2.ONE * _span() * 0.5) / cell).round())
		var shift: Vector2i = corner - _corner
		_corner = corner
		RenderingServer.call_on_render_thread(_step.bind(shift, _gather_stamps(cell),
				_step_values()))
	if _picture.is_valid() and _shown.texture_rd_rid != _picture:
		_shown.texture_rd_rid = _picture
	RenderingServer.global_shader_parameter_set(_area_name(),
			Vector4(float(_corner.x) * cell, float(_corner.y) * cell, _span(), _span()))
	pass

# Hands the materials a still picture in place of the field's, and lets the device free what it
# held.
func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(_area_name(), Vector4.ZERO)
	if _shown == null:
		return
	var still: Image = Image.create(1, 1, false, Image.FORMAT_RGF)
	RenderingServer.global_shader_parameter_set(_map_name(), ImageTexture.create_from_image(still))
	_shown.texture_rd_rid = RID()
	RenderingServer.call_on_render_thread(_stop)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The compute shader one step runs.
func _field_shader() -> RDShaderFile:
	return null

# How many cells the square has along each side.
func _cells() -> int:
	return 512

# How wide the square is, in metres.
func _span() -> float:
	return 32.0

# What each cell holds.
func _field_format() -> RenderingDevice.DataFormat:
	return RenderingDevice.DATA_FORMAT_R32_SFLOAT

# The global shader uniform the picture is handed to the materials by.
func _map_name() -> StringName:
	return &""

# The global shader uniform that says where on the map the square lies.
func _area_name() -> StringName:
	return &""

# The most stamps one step takes, and how many numbers each one is.
func _stamp_room() -> Vector2i:
	return Vector2i(32, 4)

# What presses the field this step, as its stamps' numbers laid end to end.
func _gather_stamps(_cell: float) -> PackedFloat32Array:
	return PackedFloat32Array()

# The step's own four numbers, after the shift and the size, around the count of stamps.
func _step_values() -> PackedFloat32Array:
	return PackedFloat32Array([0.0, 0.0, 0.0, 0.0])

# Compiles the step and makes the field's two pictures, on the render thread: the one the
# materials read, which every step writes, and a scratch copy of it for the step to read.
func _start() -> void:
	_device = RenderingServer.get_rendering_device()
	_shader = _device.shader_create_from_spirv(_field_shader().get_spirv())
	_pipeline = _device.compute_pipeline_create(_shader)
	var format: RDTextureFormat = RDTextureFormat.new()
	format.format = _field_format()
	format.width = _cells()
	format.height = _cells()
	format.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT \
			| RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT \
			| RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT \
			| RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT \
			| RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	_picture = _device.texture_create(format, RDTextureView.new(), [])
	_scratch = _device.texture_create(format, RDTextureView.new(), [])
	_device.texture_clear(_picture, Color(0.0, 0.0, 0.0, 0.0), 0, 1, 0, 1)
	_device.texture_clear(_scratch, Color(0.0, 0.0, 0.0, 0.0), 0, 1, 0, 1)
	var room: Vector2i = _stamp_room()
	_stamps = _device.storage_buffer_create(room.x * room.y * 4)
	_binding = _device.uniform_set_create([_image(0, _scratch), _image(1, _picture),
			_buffer(2, _stamps)], _shader, 0)
	_started = true
	pass

# One step of the field on the render thread: the picture is copied to the scratch, and the
# step is worked out from the scratch back into the picture.
func _step(shift: Vector2i, stamps: PackedFloat32Array, values: PackedFloat32Array) -> void:
	if not _started:
		return
	var whole: Vector3 = Vector3(float(_cells()), float(_cells()), 1.0)
	_device.texture_copy(_picture, _scratch, Vector3.ZERO, Vector3.ZERO, whole, 0, 0, 0, 0)
	var room: Vector2i = _stamp_room()
	var count: int = mini(floori(float(stamps.size()) / float(room.y)), room.x)
	if count > 0:
		_device.buffer_update(_stamps, 0, count * room.y * 4, stamps.to_byte_array())
	var push: PackedByteArray = PackedByteArray()
	push.resize(PUSH_SIZE)
	push.encode_s32(0, shift.x)
	push.encode_s32(4, shift.y)
	push.encode_float(8, float(_cells()))
	push.encode_float(12, values[0])
	push.encode_float(16, values[1])
	push.encode_float(20, float(count))
	push.encode_float(24, values[2])
	push.encode_float(28, values[3])
	var groups: int = ceili(float(_cells()) / float(GROUP_SIZE))
	var list: int = _device.compute_list_begin()
	_device.compute_list_bind_compute_pipeline(list, _pipeline)
	_device.compute_list_bind_uniform_set(list, _binding, 0)
	_device.compute_list_set_push_constant(list, push, push.size())
	_device.compute_list_dispatch(list, groups, groups, 1)
	_device.compute_list_end()
	pass

# Frees the pictures, the stamps and the step on the render thread; what was bound to them goes
# with them.
func _stop() -> void:
	if not _started:
		return
	_started = false
	_device.free_rid(_picture)
	_device.free_rid(_scratch)
	_device.free_rid(_stamps)
	_device.free_rid(_shader)
	pass

# A storage picture bound to one slot of the step.
func _image(slot: int, texture: RID) -> RDUniform:
	var bound: RDUniform = RDUniform.new()
	bound.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	bound.binding = slot
	bound.add_id(texture)
	return bound

# A storage buffer bound to one slot of the step.
func _buffer(slot: int, buffer: RID) -> RDUniform:
	var bound: RDUniform = RDUniform.new()
	bound.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	bound.binding = slot
	bound.add_id(buffer)
	return bound
