class_name Foe
extends Node3D

# One of a pack out in the world as something that fights: a child of its figure (the Avatar
# the pack stands for it), holding its hurt box, its Life and a machine of its own
# (`world/foe.tscn`, FoeState). While the pack only wanders or runs the party down it keeps its
# place in the wedge and the pack moves it. Once the pack is fighting (`fighting()`) it leaves
# the wedge: it closes on whoever of the party is nearest on its own feet, winds up in plain
# sight and strikes with its hit box (`blow`, an AttackMove), a few of the pack at a time
# (AttackTokens). Struck, it flashes, loses Life and reels, its wind-up cut short unless the
# blow is weaker than its poise; at no Life it falls where it stands, left behind by the pack,
# and is gone a moment later. It is no physics body: it steps over the ground the pack may
# walk, as the pack does.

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
const SIGHT: float = 16.0
const APART: float = 1.5
const TURN_RATE: float = 8.0

# -------------------------------------------------------------------------------------------------

@export var blow: AttackMove = null

# -------------------------------------------------------------------------------------------------

@onready var machine: StateMachine = %Machine
@onready var hit_box: HitBox = %Hit

var life: int = 0
var whole: int = 0
var poise: int = 0
var down: bool = false
var hurt_box: HurtBox = null
var home: Vector3 = Vector3.ZERO
var target: Walker = null

var _moving: Tween = null
var _rest: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Gives the foe its Life whole, its poise and a hurt box round its figure, on the foes' layer.
func setup(of_life: int, of_poise: int = 0) -> void:
	whole = maxi(of_life, 1)
	life = whole
	poise = of_poise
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

# The figure this foe is: the body the pack stands for it.
func figure() -> Avatar:
	return get_parent() as Avatar

# The pack this foe is of, or null once it has fallen out of it.
func pack() -> EnemyGroup:
	var body: Avatar = figure()
	return body.get_parent() as EnemyGroup if body != null else null

# Whether the leader may lock on this foe: on its feet, and where blows can find it.
func lockable() -> bool:
	return not down and hurt_box != null and hurt_box.active

# Whether its pack has come to blows with the party: fought with blows, running them down, and
# near enough.
func fighting() -> bool:
	var group: EnemyGroup = pack()
	return group != null and group.fighting()

# Lets blows find the foe, or pass through it; one that has fallen is never found.
func set_hittable(on: bool) -> void:
	hurt_box.set_active(on and not down)
	pass

# Whoever of the party the foe would fight: the nearest walker with a Character behind it
# still on its feet, within sight; null for none.
func pick_target() -> Walker:
	var found: Walker = null
	var nearest: float = SIGHT
	for node: Node in get_tree().get_nodes_in_group(Walker.GROUP):
		var one: Walker = node as Walker
		if one == null or one.record == null or one.down or not one.is_visible_in_tree():
			continue
		var gap: float = gap_to(one)
		if gap < nearest:
			nearest = gap
			found = one
	return found

# How far a walker stands from the foe, on the level.
func gap_to(one: Node3D) -> float:
	return Walker.flat(one.global_position - figure().global_position).length()

# Turns the figure toward a point, eased.
func face(point: Vector3, delta: float) -> void:
	var body: Avatar = figure()
	var way: Vector3 = Walker.flat(point - body.global_position)
	if way.length() < 0.01:
		return
	body.global_rotation = Vector3(0.0, lerp_angle(body.global_rotation.y,
			atan2(-way.x, -way.z), minf(TURN_RATE * delta, 1.0)), 0.0)
	pass

# Takes one step toward a point at the pack's running pace, keeping clear of the rest of the
# pack, on the ground and only where the pack may walk.
func step_toward(point: Vector3, delta: float) -> void:
	var group: EnemyGroup = pack()
	var body: Avatar = figure()
	if group == null:
		return
	if _moving != null:
		_moving.kill()
	var way: Vector3 = Walker.flat(point - body.global_position).normalized()
	for other: Foe in group.foes:
		var off: Vector3 = Walker.flat(body.global_position - other.figure().global_position)
		if other != self and off.length() < APART and off.length() > 0.01:
			way += off.normalized() * (1.0 - off.length() / APART)
	var next: Vector3 = body.global_position + way.normalized() * group.chase_speed * delta
	if group.walkable.is_valid() and not group.walkable.call(next):
		return
	body.global_position = group.ground.ground_at(next) if group.ground != null else next
	pass

# Whether the foe's last blow is far enough behind it for another.
func rested() -> bool:
	return _rest <= 0.0

# Starts the wait between two blows.
func rest() -> void:
	_rest = blow.cooldown
	pass

# Shows the blow winding up: the body flashes a warning and swings.
func show_strike(warning: Color) -> void:
	var body: Avatar = figure()
	body.flash(warning)
	body.play_action(blow.clip, blow.time)
	pass

# Gives the foe a new place in its pack's own frame, and walks its figure there.
func settle_at(spot: Vector3) -> void:
	home = spot
	var body: Avatar = figure()
	if body == null or body.get_parent() is not EnemyGroup:
		return
	_move().tween_property(body, "position", home, SETTLE_TIME)
	_move_turn(body)
	pass

# A blow landed: the foe loses its damage in Life and flashes; it reels from it, back and home
# again in the wedge or where it stands in a fight, unless it was winding up a blow of its own
# and the blow is weaker than its poise; and at no Life it falls where it stands, out of its
# pack, to lie a moment and be gone.
func take_hit(hit: HitBox) -> void:
	if down:
		return
	life = maxi(life - hit.damage, 0)
	var body: Avatar = figure()
	if body != null:
		body.flash(Color.WHITE)
	struck.emit(self, hit)
	if life > 0:
		if machine.current_state.name != &"Strike" or hit.damage >= poise:
			_recoil(hit.origin())
			machine.change_state(machine.find(&"Stagger"), true)
		return
	down = true
	hurt_box.set_active(false)
	hit_box.close()
	AttackTokens.give(self)
	remove_from_group(GROUP)
	if _moving != null:
		_moving.kill()
	if body != null:
		body.remove_from_group(Avatar.INTERESTS)
		body.reparent(body.get_parent().get_parent(), true)
		body.reset_physics_interpolation()
		body.stop_action()
		body.topple(FALL_TIME)
		var leaving: Tween = create_tween()
		leaving.tween_interval(STAY)
		leaving.tween_callback(body.queue_free)
	fell.emit(self)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Sets its machine up.
func _ready() -> void:
	machine.setup(self)
	pass

# Steps its machine, unless it has fallen or its pack is held.
func _physics_process(delta: float) -> void:
	var group: EnemyGroup = pack()
	if down or group == null or group.held() or hurt_box == null:
		return
	_rest = maxf(_rest - delta, 0.0)
	machine.physics(delta)
	pass

# Gives back a token it may hold as it leaves.
func _exit_tree() -> void:
	AttackTokens.give(self)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Staggers the figure back from where the blow came: and, in the wedge, brings it home again.
func _recoil(from: Vector3) -> void:
	var body: Avatar = figure()
	var group: Node3D = body.get_parent() as Node3D if body != null else null
	if group == null:
		return
	var at_home: bool = machine.current_state.name == &"Keep"
	if at_home and (_moving == null or not _moving.is_running()):
		home = body.position
	var away: Vector3 = Walker.flat(body.global_position - from)
	away = away.normalized() if away.length() > 0.01 else body.global_basis.z
	body.play_motion(&"hit")
	var knock: Tween = _move()
	knock.tween_property(body, "position", body.position
			+ group.global_basis.inverse() * away * RECOIL, RECOIL_TIME) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if at_home:
		knock.tween_property(body, "position", home, SETTLE_TIME)
	pass

# A fresh tween for moving the figure in its pack, on the physics tick, in place of any other.
func _move() -> Tween:
	if _moving != null:
		_moving.kill()
	_moving = create_tween()
	_moving.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	return _moving

# Turns the figure back to face the way its pack does as it goes home.
func _move_turn(body: Avatar) -> void:
	_moving.parallel().tween_property(body, "rotation", Vector3.ZERO, SETTLE_TIME)
	pass
