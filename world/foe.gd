class_name Foe
extends Node3D

# One of a pack out in the world as something the party's blows land on: a child of its figure
# (the Avatar the pack stands for it), holding its hurt box and its Life. Struck, it flashes,
# staggers back from the blow and comes back to its place in the pack, and loses Life; at none
# it falls where it stands, left behind by the pack, and is gone a moment later. It lands no
# blow itself yet: what a Nightmare does to the party belongs to the combat still to come.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal struck(foe: Foe, hit: HitBox)
signal fell(foe: Foe)

# -------------------------------------------------------------------------------------------------

const GROUP: StringName = &"foes"
const RADIUS: float = 0.5
const HEIGHT: float = 1.8
const RECOIL: float = 0.75
const RECOIL_TIME: float = 0.125
const SETTLE_TIME: float = 0.5
const FALL_TIME: float = 0.75
const STAY: float = 2.0

# -------------------------------------------------------------------------------------------------

var life: int = 0
var whole: int = 0
var down: bool = false
var hurt_box: HurtBox = null
var home: Vector3 = Vector3.ZERO

var _moving: Tween = null

# =================================================================================================
# METHODS
# =================================================================================================

# Gives the foe its Life whole and a hurt box round its figure, on the foes' layer.
func setup(of_life: int) -> void:
	whole = maxi(of_life, 1)
	life = whole
	hurt_box = HurtBox.new()
	hurt_box.name = "Hurt"
	hurt_box.collision_layer = PhysicsLayers.FOE_HURT
	hurt_box.collision_mask = 0
	var hull: CollisionShape3D = CollisionShape3D.new()
	var form: CapsuleShape3D = CapsuleShape3D.new()
	form.radius = RADIUS
	form.height = HEIGHT
	hull.shape = form
	hurt_box.add_child(hull)
	add_child(hurt_box)
	hurt_box.position = Vector3.UP * HEIGHT * 0.5
	hurt_box.damaged.connect(take_hit)
	add_to_group(GROUP)
	pass

# Whether the leader may lock on this foe: on its feet, and where blows can find it.
func lockable() -> bool:
	return not down and hurt_box != null and hurt_box.active

# Lets blows find the foe, or pass through it; one that has fallen is never found.
func set_hittable(on: bool) -> void:
	hurt_box.set_active(on and not down)
	pass

# Gives the foe a new place in its pack's own frame, and walks its figure there.
func settle_at(spot: Vector3) -> void:
	home = spot
	var figure: Avatar = get_parent() as Avatar
	if figure == null:
		return
	_move().tween_property(figure, "position", home, SETTLE_TIME)
	pass

# A blow landed: the foe loses its damage in Life, flashes and staggers back from it, and at
# none falls where it stands, out of its pack, to lie a moment and be gone.
func take_hit(hit: HitBox) -> void:
	if down:
		return
	life = maxi(life - hit.damage, 0)
	var figure: Avatar = get_parent() as Avatar
	if figure != null:
		figure.flash(Color.WHITE)
	struck.emit(self, hit)
	if life > 0:
		_recoil(hit.origin())
		return
	down = true
	hurt_box.set_active(false)
	remove_from_group(GROUP)
	if _moving != null:
		_moving.kill()
	if figure != null:
		figure.remove_from_group(Avatar.INTERESTS)
		figure.reparent(figure.get_parent().get_parent(), true)
		figure.reset_physics_interpolation()
		figure.topple(FALL_TIME)
		var leaving: Tween = create_tween()
		leaving.tween_interval(STAY)
		leaving.tween_callback(figure.queue_free)
	fell.emit(self)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Staggers the figure back from where the blow came and brings it home to its place again.
func _recoil(from: Vector3) -> void:
	var figure: Avatar = get_parent() as Avatar
	var pack: Node3D = figure.get_parent() as Node3D if figure != null else null
	if pack == null:
		return
	if _moving == null or not _moving.is_running():
		home = figure.position
	var away: Vector3 = Walker.flat(figure.global_position - from)
	away = away.normalized() if away.length() > 0.01 else figure.global_basis.z
	figure.play_motion(&"hit")
	var knock: Tween = _move()
	knock.tween_property(figure, "position", home + pack.global_basis.inverse() * away * RECOIL,
			RECOIL_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	knock.tween_property(figure, "position", home, SETTLE_TIME)
	pass

# A fresh tween for moving the figure in its pack, on the physics tick, in place of any other.
func _move() -> Tween:
	if _moving != null:
		_moving.kill()
	_moving = create_tween()
	_moving.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	return _moving
