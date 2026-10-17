@tool
class_name LavaField
extends Node3D

# The volcano's lava as more than the ground's colour (lava.gdshaderinc draws it): it hands the
# lava map to every shader that reads it (`lava_map` over `lava_area`), lights the land round the
# lava, a warm light over each of its glows and round each lake's shore, sends embers up from its
# vents and lakes and steam up where it meets the sea, and burns: a walker it watches who steps
# onto it is set back where they last stood clear of it (`burned`), the limit shown in the world
# rather than a wall (no lava damage yet; a placeholder until the rules say what lava does). The
# Ember and Steam children are the looks, copied to every spot; the layout and the map come from
# the placeholder world's script (LavaLayout).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal burned(back_to: Vector3)

# -------------------------------------------------------------------------------------------------

const BURN: float = 0.5
const CLEAR: float = 0.05
const CLEAR_REACH: float = 1.5
const LIGHT_LIFT: float = 2.0
const LAKE_LIGHT_STEP: float = 24.0
const LIGHT_FADE_FROM: float = 160.0
const LIGHT_FADE_SPAN: float = 40.0

# -------------------------------------------------------------------------------------------------

@export var layout: LavaLayout = null
@export var map: Texture2D = null
@export var light_colour: Color = Color(1.0, 0.36, 0.08)
@export var light_energy: float = 2.5
@export var light_range: float = 18.0

# -------------------------------------------------------------------------------------------------

@onready var ember: GPUParticles3D = %Ember
@onready var steam: GPUParticles3D = %Steam

var watched: Walker = null

var _image: Image = null
var _safe: Vector3 = Vector3.ZERO

# =================================================================================================
# METHODS
# =================================================================================================

# Starts watching a walker for stepping onto the lava, from where they stand now.
func watch(walker: Walker) -> void:
	watched = walker
	_safe = walker.global_position
	pass

# How much of the ground at a spot of the map is lava, 0 to 1; none off the map.
func lava_at(x: float, z: float) -> float:
	return _laid_at(x, z).r

# How volcanic the ground at a spot of the map is, 0 to 1; none off the map.
func volcanic_at(x: float, z: float) -> float:
	return _laid_at(x, z).b

# The lava map as an image, read in the game (null in the editor or without one).
func image() -> Image:
	return _image

# The square of the map the lava map covers, x and z.
func area() -> Rect2:
	return layout.area if layout != null else Rect2()

# =================================================================================================
# HOOKS
# =================================================================================================

# Hands the lava map to the shaders and, in the game, lights the lava and stirs it.
func _ready() -> void:
	_publish()
	ember.emitting = false
	steam.emitting = false
	if Engine.is_editor_hint() or layout == null:
		return
	if map != null:
		_image = map.get_image()
		if _image.is_compressed():
			_image.decompress()
	_light()
	_stir()
	pass

# Sets back a watched walker who stands on the lava, and remembers each spot they stand clear of
# it.
func _physics_process(_delta: float) -> void:
	if watched == null or Engine.is_editor_hint():
		return
	var spot: Vector3 = watched.global_position
	if watched.is_on_floor() and lava_at(spot.x, spot.z) > BURN:
		burned.emit(_safe)
	elif watched.is_on_floor() and _clear_round(spot):
		_safe = spot
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Hands the lava map and where it lies to every shader that reads them.
func _publish() -> void:
	if map == null or layout == null:
		RenderingServer.global_shader_parameter_set(&"lava_area", Vector4.ZERO)
		return
	RenderingServer.global_shader_parameter_set(&"lava_map", map)
	RenderingServer.global_shader_parameter_set(&"lava_area", Vector4(layout.area.position.x,
			layout.area.position.y, layout.area.size.x, layout.area.size.y))
	pass

# The lava map at a spot of the map, read at the nearest texel; nothing off it or without one.
func _laid_at(x: float, z: float) -> Color:
	if _image == null or layout == null:
		return Color(0.0, 0.0, 0.0, 0.0)
	var texel: Vector2i = Vector2i(((Vector2(x, z) - layout.area.position) / layout.area.size
			* Vector2(_image.get_size())).floor())
	if texel.x < 0 or texel.y < 0 or texel.x >= _image.get_width() \
			or texel.y >= _image.get_height():
		return Color(0.0, 0.0, 0.0, 0.0)
	return _image.get_pixelv(texel)

# Whether the ground round a spot is clear of lava, far enough round for setting a walker back
# there.
func _clear_round(spot: Vector3) -> bool:
	for step: int in range(4):
		var way: Vector2 = Vector2.from_angle(TAU * float(step) / 4.0) * CLEAR_REACH
		if lava_at(spot.x + way.x, spot.z + way.y) > CLEAR:
			return false
	return lava_at(spot.x, spot.z) <= CLEAR

# Stands a warm light over every glow down the flows, and round every lake's shore and over its
# middle.
func _light() -> void:
	for glow: Vector4 in layout.glows:
		_add_light(Vector3(glow.x, glow.y + LIGHT_LIFT, glow.z), light_energy * glow.w,
				light_range)
	for lake: Vector4 in layout.lakes:
		var count: int = maxi(ceili(TAU * lake.z / LAKE_LIGHT_STEP), 3)
		for step: int in range(count):
			var way: Vector2 = Vector2.from_angle(TAU * float(step) / float(count)) * lake.z
			_add_light(Vector3(lake.x + way.x, lake.w + LIGHT_LIFT, lake.y + way.y),
					light_energy, light_range)
		_add_light(Vector3(lake.x, lake.w + lake.z * 0.4, lake.y), light_energy * 2.0,
				lake.z * 1.6)
	pass

# One warm light, casting no shadow, faded out beyond the reach the land round it is seen lit.
func _add_light(at: Vector3, energy: float, reach: float) -> void:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = light_colour
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.shadow_enabled = false
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = LIGHT_FADE_FROM
	lamp.distance_fade_length = LIGHT_FADE_SPAN
	add_child(lamp)
	lamp.global_position = at
	pass

# Sends embers up from every vent and lake, and steam where a flow meets the sea.
func _stir() -> void:
	for vent: Vector3 in layout.vents:
		_copy(ember, vent, 1.0)
	for lake: Vector4 in layout.lakes:
		_copy(ember, Vector3(lake.x, lake.w, lake.y), lake.z * 0.5)
	for mouth: Vector3 in layout.mouths:
		_copy(steam, mouth, 1.0)
	pass

# A copy of a look's particles at a spot, spread over a square `spread` metres either way.
func _copy(look: GPUParticles3D, at: Vector3, spread: float) -> void:
	var copy: GPUParticles3D = look.duplicate() as GPUParticles3D
	copy.unique_name_in_owner = false
	var stirring: ParticleProcessMaterial = (look.process_material as ParticleProcessMaterial) \
			.duplicate() as ParticleProcessMaterial
	stirring.emission_box_extents = Vector3(spread, 0.5, spread)
	copy.process_material = stirring
	copy.amount = maxi(roundi(float(look.amount) * maxf(spread, 1.0) / 4.0), look.amount)
	add_child(copy)
	copy.global_position = at
	copy.emitting = true
	pass
