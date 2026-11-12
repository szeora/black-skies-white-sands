class_name HitBox
extends Node3D

# The dealing side of a blow: a box in front of whoever wields it, which while open strikes
# every HurtBox on its mask it finds, once each an opening. It looks every physics tick, after
# its wielder has moved, and not only where it is: it sweeps the box from where it was the tick
# before to where it is now, in steps, so a lunge never carries it through a target between two
# ticks. It asks the physics outright with the box at each place rather than waiting on overlaps,
# which answer a tick late for a body that has just moved. Closed before it has looked once, it
# still looks once: a window a slow frame squeezed into one tick lands all the same.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal struck(hurt: HurtBox)

# -------------------------------------------------------------------------------------------------

const STEP: float = 0.25
const STEPS_MOST: int = 12

# -------------------------------------------------------------------------------------------------

@export_flags_3d_physics var mask: int = PhysicsLayers.FOE_HURT

# -------------------------------------------------------------------------------------------------

var active: bool = false
var damage: int = 0
var breaks: bool = false
var wielder: Node3D = null
var opener: Object = null

var _box: BoxShape3D = BoxShape3D.new()
var _struck: Array[HurtBox] = []
var _last: Transform3D = Transform3D.IDENTITY
var _swept: bool = false
var _scans: int = 0
var _closing: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Opens the box for a blow of so much damage by a wielder: so wide, high and deep, standing on
# the ground in front of them, or, `about`, round them. A blow that `breaking` cuts a wind-up
# short whatever its weight. Where several things open the one box (a walker's swing, its
# dash, its slam), each names itself (`by_whom`), so that it closes only its own opening.
func open(blow: int, box: Vector3, by: Node3D, breaking: bool = false,
		about: bool = false, by_whom: Object = null) -> void:
	damage = blow
	breaks = breaking
	wielder = by
	opener = by_whom
	_box.size = box
	position = Vector3(0.0, box.y * 0.5, 0.0 if about else -box.z * 0.5)
	_struck.clear()
	_swept = false
	_scans = 0
	_closing = false
	active = true
	pass

# Closes the box: at once, or after its first look when it has not looked yet. Whoever names
# itself closes it only if the opening is still its own.
func close(by_whom: Object = null) -> void:
	if by_whom != null and opener != by_whom:
		return
	if active and _scans == 0:
		_closing = true
		return
	active = false
	_closing = false
	pass

# Has this opening pass over a hurt box as though it had struck it already.
func pass_over(hurt: HurtBox) -> void:
	if not _struck.has(hurt):
		_struck.append(hurt)
	pass

# Whether this opening has already struck a hurt box.
func has_struck(hurt: HurtBox) -> bool:
	return _struck.has(hurt)

# Where the blow comes from, for whoever is struck to recoil away from.
func origin() -> Vector3:
	return wielder.global_position if is_instance_valid(wielder) else global_position

# =================================================================================================
# HOOKS
# =================================================================================================

# While open, looks for what the box touches along the way it came this tick.
func _physics_process(_delta: float) -> void:
	if not active:
		return
	_scan()
	_scans += 1
	if _closing:
		active = false
		_closing = false
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Strikes every hurt box the box touches between where it was and where it is, each once.
func _scan() -> void:
	var now: Transform3D = global_transform
	var from: Transform3D = _last if _swept else now
	var steps: int = clampi(ceili(from.origin.distance_to(now.origin) / STEP), 1, STEPS_MOST)
	for index: int in range(steps + 1):
		var place: Transform3D = from.interpolate_with(now, float(index) / float(steps))
		for area: Area3D in SpaceQuery.areas_under(get_world_3d(), _box, place, mask):
			var hurt: HurtBox = area as HurtBox
			if hurt == null or not hurt.active or _struck.has(hurt):
				continue
			_struck.append(hurt)
			hurt.take_hit(self)
			struck.emit(hurt)
	_last = now
	_swept = true
	pass
