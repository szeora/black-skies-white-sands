class_name DeepSeaGuard
extends Node3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal struck()

# -------------------------------------------------------------------------------------------------

const KEY: StringName = &"deep_sea"
const DEPTH: float = 17.0
const PATIENCE: float = 4.0
const RETREAT: float = 2.0
const CIRCLE: float = 10.0
const CIRCLE_CLOSEST: float = 5.0
const CIRCLE_RATE: float = 0.45
const SHADOW_LIFT: float = 0.15
const WAKE_REACH: float = 1.6
const WAKE_PRESS: float = 0.004

# -------------------------------------------------------------------------------------------------

@export var sea: WaterBody = null
@export var encounter: Encounter = null

# -------------------------------------------------------------------------------------------------

@onready var shadow: MeshInstance3D = %Shadow

var watched: Walker = null
var ripples: WaterRipples = null

var _lurk: float = 0.0
var _angle: float = 0.0
var _held: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Starts watching a swimmer, whose rings the shape it circles as also stirs.
func watch(swimmer: Walker, water_rings: WaterRipples) -> void:
	watched = swimmer
	ripples = water_rings
	pass

# How near the shape has come, from 0 (not there) to 1 (it strikes).
func menace() -> float:
	return _lurk / PATIENCE

# Holds the shape where it is, neither nearer nor further, or lets it go on: the pause overlay
# holds it as it holds every pack.
func hold(on: bool) -> void:
	_held = on
	pass

# Lets it sink away at once, after a fight or when the swimmer is carried off.
func calm() -> void:
	_lurk = 0.0
	shadow.visible = false
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts with nothing in the water.
func _ready() -> void:
	shadow.visible = false
	pass

# Closes in on a swimmer out over the deep sea, circling nearer and plainer to see, and strikes
# when they stay out too long; turning back lets it sink away, faster than it came.
func _physics_process(delta: float) -> void:
	if watched == null or sea == null or _held:
		return
	var spot: Vector3 = watched.global_position
	var hunting: bool = watched.swimming and sea.depth_at(spot.x, spot.z) > DEPTH
	_lurk = clampf(_lurk + (delta if hunting else -delta * RETREAT), 0.0, PATIENCE)
	_angle = wrapf(_angle + CIRCLE_RATE * delta, 0.0, TAU)
	var share: float = menace()
	shadow.visible = share > 0.0
	if shadow.visible:
		var reach: float = lerpf(CIRCLE, CIRCLE_CLOSEST, share)
		var round_way: Vector3 = Vector3(cos(_angle), 0.0, sin(_angle))
		var there: Vector3 = Vector3(spot.x, sea.level + SHADOW_LIFT, spot.z) + round_way * reach
		shadow.global_transform = Transform3D(Basis(Vector3.UP, -_angle - PI * 0.5), there)
		shadow.set_instance_shader_parameter(&"fade", share)
		if ripples != null:
			ripples.press(Vector2(there.x, there.z), WAKE_REACH, WAKE_PRESS * share)
	if _lurk >= PATIENCE:
		_lurk = 0.0
		struck.emit()
	pass
