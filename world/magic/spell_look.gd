class_name SpellLook
extends Node3D

# What a spell out in the world looks like. The body (SpellBody) knows nothing of looks: it
# says what happens to it (the form it takes, what it shows where it is, a blow landed, a
# strike arcing on) and this node, the one reader of the plan's element, draws it with effects
# from the set (SpellLookSet), in the colours the plan has: the gold of Rún, or whatever a
# modifier turned the spell into.
#
# A **form** is what the spell is for a while (a bolt, a wave, a field): an effect that stays,
# carried with the body, as large as the body's girth, until the body takes another form or
# ends; then it is left behind in the world to die away, never cut off. What is **displayed**
# happens once where the body is (a burst, a split) and stays in the world. An effect that is
# grounded is laid on the ground under the body. The element's own layer (`flourish`) is laid
# over every form.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LOOKS: SpellLookSet = preload("res://world/magic/looks/set.tres")
const IMPACT: StringName = &"impact"
const ARC: StringName = &"arc"
const VORTEX: StringName = &"vortex"
const GROUND_REACH: float = 6.0

# -------------------------------------------------------------------------------------------------

var _body: SpellBody = null
var _form: Effect = null
var _flourish: Effect = null
var _pull: Effect = null
var _form_key: StringName = &""
var _form_size: float = 1.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Finds the body it draws.
func _ready() -> void:
	_body = owner as SpellBody
	pass

# Keeps the form as large as the body's girth.
func _process(_delta: float) -> void:
	if is_instance_valid(_form) and not _form.stopping():
		_form.scale = _body.girth * _form_size
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The body took a form: the one it had dies away where it is and the new one is carried, at
# the size asked; the same form asked again is kept as it is, and no key is no form.
func _on_formed(key: StringName, size: float) -> void:
	if key == _form_key and is_instance_valid(_form):
		_form_size = size
		return
	_leave_form()
	_form_key = key
	_form_size = size
	var scene: PackedScene = LOOKS.find(key)
	if scene == null:
		return
	_form = _carry(scene)
	if _body.plan != null and _body.plan.element.flourish != null:
		_flourish = _carry(_body.plan.element.flourish)
	pass

# The body showed something where it is: an effect of its own out in the world, as large as
# asked.
func _on_displayed(key: StringName, size: float, at: Vector3) -> void:
	var scene: PackedScene = LOOKS.find(key)
	if scene == null:
		return
	var made: Effect = _set_off(scene, at, _body.global_basis)
	made.scale = Vector3.ONE * size
	pass

# The body draws foes toward itself from so far: a vortex that wide is carried under it for
# as long as it lasts.
func _on_drew(reach: float) -> void:
	var scene: PackedScene = LOOKS.find(VORTEX)
	if scene == null or is_instance_valid(_pull):
		return
	_pull = _carry(scene)
	_pull.scale = Vector3.ONE * reach
	pass

# A blow of the body's landed somewhere.
func _on_landed(at: Vector3) -> void:
	var scene: PackedScene = LOOKS.find(IMPACT)
	if scene != null:
		_set_off(scene, at, _body.global_basis)
	pass

# A strike arced on from one point to another: the arc is laid from the first toward the
# second, as long as they are apart.
func _on_arced(from: Vector3, to: Vector3) -> void:
	var scene: PackedScene = LOOKS.find(ARC)
	if scene == null or from.is_equal_approx(to):
		return
	var way: Vector3 = to - from
	var facing: Basis = Basis.looking_at(way.normalized(), Vector3.UP if absf(
			way.normalized().y) < 0.99 else Vector3.RIGHT)
	var made: Effect = _set_off(scene, from, facing)
	made.scale = Vector3(1.0, 1.0, way.length())
	pass

# The body ended: its form, and what showed it drawing foes in, are left in the world to die
# away.
func _on_ended(_bolt: SpellBody) -> void:
	_leave_form()
	_leave(_pull)
	_pull = null
	pass

# An effect carried with the body, in the spell's colours, on the ground under it if it is
# grounded.
func _carry(scene: PackedScene) -> Effect:
	var made: Effect = scene.instantiate() as Effect
	add_child(made)
	if made.grounded:
		made.global_position = _ground_under(_body.global_position)
		made.global_basis = Basis.IDENTITY
	_tint(made)
	return made

# An effect of its own out in the world, in the spell's colours, on the ground under the
# point if it is grounded.
func _set_off(scene: PackedScene, at: Vector3, facing: Basis) -> Effect:
	var made: Effect = Effect.spawn(scene, _body.get_parent(), at, facing)
	if made.grounded:
		made.global_transform = Transform3D(Basis.IDENTITY, _ground_under(at))
		made.reset_physics_interpolation()
	_tint(made)
	return made

# Gives an effect the colours of the spell's element, and its heart the gold of Rún whatever
# that element is.
func _tint(made: Effect) -> void:
	if _body.plan == null or _body.plan.element == null:
		return
	var made_of: SpellElement = _body.plan.element
	var rune: SpellElement = SpellPlan.RUNE
	made.heart(rune.core, rune.body, rune.shade)
	made.tint(made_of.core, made_of.body, made_of.shade, made_of.light)
	pass

# Leaves the form, and the element's layer over it, in the world where they are, to die away.
func _leave_form() -> void:
	_leave(_form)
	_leave(_flourish)
	_form = null
	_flourish = null
	_form_key = &""
	pass

# Leaves one carried effect in the world where it is, to die away; nothing for none.
func _leave(left: Effect) -> void:
	if left == null or not is_instance_valid(left):
		return
	var kept: Transform3D = left.global_transform
	left.reparent(_body.get_parent())
	left.global_transform = kept
	left.stop()
	pass

# The ground under a point, or the point itself where there is none within reach.
func _ground_under(point: Vector3) -> Vector3:
	var under: PhysicsIntersectRayResult3D = SpaceQuery.ray(get_world_3d(),
			point + Vector3.UP * 0.5, point + Vector3.DOWN * GROUND_REACH, Walker.FLOOR_MASK)
	return under.get_position() if under != null else point
