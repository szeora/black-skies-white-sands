class_name Foe
extends CharacterBody3D

# One of a band out in the world: a body of its own (`world/foe.tscn`) with its Avatar, its hurt
# box and hit box, its Life, and a machine of its own (FoeState, `world/foes/`). While the band
# keeps together it walks to its place in it (Keep); once the band has come to blows it fights
# for itself: it closes on whoever of the party is nearest (Chase), stands off circling them
# while it waits its turn (Circle), chooses a blow by how the fight stands and strikes with it
# (Strike), backs off when it is hurt (Retreat) and reels when it is struck (Stagger). What it
# chooses with is its temper (FoeTemper): the blows it has and how it likes to fight. Struck,
# it flashes, loses Life and reels, its wind-up cut short unless the blow is weaker than its
# poise or its own blow is a heavy one; at no Life it falls where it stands, lies a
# moment and goes in mist (`Avatar.vanish()`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal struck(foe: Foe, hit: HitBox)
signal fell(foe: Foe)

# -------------------------------------------------------------------------------------------------

const GROUP: StringName = &"foes"
const KNOCK: float = 6.0
const FALL_TIME: float = 0.75
const STAY: float = 2.0
const LIE: float = 0.25
const SETTLE_TIME: float = 0.5
const SIGHT: float = 16.0
const APART: float = 1.5
const TURN_RATE: float = 8.0
const GRIP: float = 10.0
const GRAVITY: float = 24.0
const SNAP: float = 0.5
const DRAWN_NEAR: float = 0.75
const CROWN: float = 2.1

# -------------------------------------------------------------------------------------------------

@export var temper: FoeTemper = null

# -------------------------------------------------------------------------------------------------

@onready var body: Avatar = %Body
@onready var machine: StateMachine = %Machine
@onready var hit_box: HitBox = %Hit
@onready var hurt_box: HurtBox = %Hurt

var band: EnemyGroup = null
var kind: Resource = null
var life: int = 0
var whole: int = 0
var poise: int = 0
var down: bool = false
var target: Walker = null
var blow: AttackMove = null
var blow_from: Vector3 = Vector3.ZERO

var status: FoeStatus = FoeStatus.new()

var _rests: Dictionary[AttackMove, float] = {}
var _drawn: Vector3 = Vector3.ZERO

# =================================================================================================
# METHODS
# =================================================================================================

# Makes the foe what it is of a band: a Nightmare or a villain, dressed and sized as it, with
# its Life whole, its poise and the temper of its kind.
func setup(what: Resource, of_band: EnemyGroup) -> void:
	band = of_band
	kind = what
	var beast: Nightmare = what as Nightmare
	if beast != null:
		body.dress_nightmare(beast)
		body.scale = Vector3.ONE * beast.stature
		hurt_box.scale = Vector3.ONE * beast.stature
		whole = maxi(beast.life, 1)
		poise = beast.poise
		temper = FoeTemper.of(beast)
	else:
		body.dress(what as Character)
		whole = maxi((what as Character).vitals().life, 1)
		temper = FoeTemper.of(null)
	life = whole
	body.add_to_group(Avatar.INTERESTS)
	add_to_group(GROUP)
	pass

# The point just over the foe's head, where its bar stands on the HUD.
func crown() -> Vector3:
	return global_position + Vector3.UP * CROWN * body.scale.y

# The Sora this foe leaves as it falls: its Nightmare's, and none for a villain.
func bounty() -> int:
	var beast: Nightmare = kind as Nightmare
	return beast.currency if beast != null else 0

# Holds every blow the foe has back for a time, when it rests less than that already.
func tire(time: float) -> void:
	for move: AttackMove in temper.blows:
		_rests[move] = maxf(_rests.get(move, 0.0), time)
	pass

# The figure this foe is drawn as.
func figure() -> Avatar:
	return body

# The band this foe is of, or null once it has fallen out of it.
func pack() -> EnemyGroup:
	return band if not down else null

# Whether the leader may lock on this foe: on its feet, and where blows can find it.
func lockable() -> bool:
	return not down and hurt_box.active

# Whether its band has come to blows with the party.
func fighting() -> bool:
	return not down and band != null and band.fighting()

# Whether the foe's band is after the party, and the foe still up.
func hunting() -> bool:
	return not down and band != null and band.hunting()

# Lets blows find the foe, or pass through it; one that has fallen is never found.
func set_hittable(on: bool) -> void:
	hurt_box.set_active(on and not down)
	pass

# Whoever of the party the foe would fight: the nearest within sight, or null.
func pick_target() -> Walker:
	var found: Walker = null
	var nearest: float = SIGHT
	for one: Walker in band.party():
		var gap: float = gap_to(one)
		if gap < nearest:
			nearest = gap
			found = one
	return found

# How far something stands from the foe, on the level.
func gap_to(one: Node3D) -> float:
	return Walker.flat(one.global_position - global_position).length()

# How much of its Life the foe has left, from none to all.
func life_share() -> float:
	return float(life) / float(maxi(whole, 1))

# Turns the foe toward a point, eased.
func face(point: Vector3, delta: float) -> void:
	var way: Vector3 = Walker.flat(point - global_position)
	if way.length() < 0.01:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), minf(TURN_RATE * delta, 1.0))
	pass

# Throws the foe back from a point at a speed, over whatever it was doing (a spell of Air).
func shove(from: Vector3, speed: float) -> void:
	var away: Vector3 = Walker.flat(global_position - from)
	away = away.normalized() if away.length() > 0.01 else global_basis.z
	velocity = Vector3(away.x * speed, velocity.y, away.z * speed)
	pass

# Takes one physics tick going a way on the level at a speed (a share of it under a status
# that slows or roots): eased there, kept clear of the
# rest of the band, falling to the ground, and never onto ground the band may not walk.
func step(want: Vector3, delta: float) -> void:
	var asked: Vector3 = Walker.flat(want) * status.speed_scale() + _drawn
	_drawn = Vector3.ZERO
	for other: Foe in band.foes:
		var off: Vector3 = Walker.flat(global_position - other.global_position)
		if other != self and off.length() < APART and off.length() > 0.01:
			asked += off.normalized() * (1.0 - off.length() / APART) * band.chase_speed
	var ahead: Vector3 = global_position + asked * delta * 4.0
	if asked.length() > 0.01 and band.walkable.is_valid() and not band.walkable.call(ahead):
		asked = Vector3.ZERO
	var glide: Vector3 = Walker.flat(velocity).lerp(asked, minf(GRIP * delta, 1.0))
	velocity = Vector3(glide.x, 0.0 if is_on_floor() else velocity.y - GRAVITY * delta, glide.z)
	move_and_slide()
	pass

# Drags the foe toward a point at a speed for the tick to come, over whatever it means to do
# (a spell that draws foes together); it is gone again the tick after unless asked again.
func draw_toward(point: Vector3, speed: float) -> void:
	var way: Vector3 = Walker.flat(point - global_position)
	_drawn = way.normalized() * speed if way.length() > DRAWN_NEAR else Vector3.ZERO
	pass

# The blow the foe would make at a prey so far off, chosen from those its temper has that are
# rested and reach it, by their weights and the band's own luck: a heavy one likelier while the
# prey reels or lies open, a far one only from afar. None when none fits.
func choose_blow(gap: float, prey: Walker) -> AttackMove:
	var fit: Array[AttackMove] = []
	var total: float = 0.0
	for move: AttackMove in temper.blows:
		if _rests.get(move, 0.0) > 0.0 or gap > move.reach or gap < move.least:
			continue
		fit.append(move)
		total += _weight_of(move, prey)
	if fit.is_empty():
		return null
	var roll: float = band.rolls.randf() * total
	for move: AttackMove in fit:
		roll -= _weight_of(move, prey)
		if roll <= 0.0:
			return move
	return fit.back()

# How near the foe must come to make a blow it has rested, from where it stands: the furthest
# reach among the rested ones it is not already too near for; nothing with none.
func ready_reach(gap: float) -> float:
	var most: float = 0.0
	for move: AttackMove in temper.blows:
		if _rests.get(move, 0.0) <= 0.0 and gap >= move.least:
			most = maxf(most, move.reach)
	return most

# The furthest any of its blows reaches, which is how near it must come to fight.
func longest_reach() -> float:
	var most: float = 0.0
	for move: AttackMove in temper.blows:
		most = maxf(most, move.reach)
	return most

# Starts the wait before the blow just made may be made again.
func rest_blow() -> void:
	if blow != null:
		_rests[blow] = blow.cooldown
	pass

# Shows a blow winding up: the body flashes a warning and swings.
func show_strike(warning: Color) -> void:
	body.flash(warning)
	body.play_action(blow.clip, blow.time)
	pass

# A blow landed: the foe loses its damage in Life, flashes and sounds it; it reels back from it,
# unless it was winding up a heavy blow of its own or the blow is weaker than its poise (a blow
# that breaks cuts any wind-up short); and at no Life it falls where it stands, out of its band, to
# lie a moment and go in mist.
func take_hit(hit: HitBox) -> void:
	if down:
		return
	life = maxi(life - roundi(float(hit.damage) * status.taken_scale()), 0)
	body.flash(Color.WHITE)
	blow_from = hit.origin()
	AudioManager.play_sound(&"hit" if life > 0 else &"fell")
	struck.emit(self, hit)
	if life > 0:
		var winding: bool = machine.current_state.name == &"Strike"
		if not winding or hit.breaks or (hit.damage >= poise and not blow.heavy):
			machine.change_state(machine.find(&"Stagger"), true)
		return
	_fall()
	pass

# Wears Life away with no blow behind it (a status that burns or rots): nothing reels from
# it, but a foe with no Life left falls as from any blow.
func wear(amount: int) -> void:
	if down or amount <= 0:
		return
	life = maxi(life - amount, 0)
	body.flash(status.tint_of(status.kinds()[0]) if not status.kinds().is_empty()
			else Color.WHITE)
	if life <= 0:
		AudioManager.play_sound(&"fell")
		_fall()
	pass

# Falls: it can be struck no more, gives back what it held, lies a moment and goes in mist.
func _fall() -> void:
	down = true
	status.clear()
	hurt_box.set_active(false)
	hit_box.close()
	AttackTokens.give(self)
	remove_from_group(GROUP)
	body.remove_from_group(Avatar.INTERESTS)
	body.stop_action()
	body.topple(FALL_TIME)
	collision_layer = 0
	collision_mask = 0
	var leaving: Tween = create_tween()
	leaving.tween_interval(FALL_TIME + LIE)
	leaving.tween_callback(body.vanish.bind(STAY - FALL_TIME - LIE))
	leaving.tween_interval(STAY - FALL_TIME - LIE)
	leaving.tween_callback(queue_free)
	fell.emit(self)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Sets its machine up, held to the ground like any walker, and hears its own hurt box.
func _ready() -> void:
	floor_snap_length = SNAP
	machine.setup(self)
	hurt_box.damaged.connect(take_hit)
	pass

# Steps its machine, counts its blows' rests and runs what it bears (which may fell it), unless
# it has fallen, its band is held or lies in wait, or nothing of the party is near enough to
# matter.
func _physics_process(delta: float) -> void:
	if down or band == null or band.held() or not visible or not band.awake():
		return
	for move: AttackMove in _rests:
		_rests[move] = maxf(_rests[move] - delta, 0.0)
	wear(status.advance(delta))
	if down:
		return
	machine.physics(delta)
	pass

# Gives back a token it may hold as it leaves.
func _exit_tree() -> void:
	AttackTokens.give(self)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# How likely a blow is to be the one chosen against a prey: its own weight, a heavy one's
# raised while the prey cannot answer (reeling, or with its back turned).
func _weight_of(move: AttackMove, prey: Walker) -> float:
	var open: bool = prey.committed() or prey.heading.dot(
			Walker.flat(global_position - prey.global_position).normalized()) < 0.0
	return move.weight * (temper.punish if move.heavy and open else 1.0)
