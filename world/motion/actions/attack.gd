class_name ActionAttack
extends ActionState

# The Base Attack: a combo of three swings (`combo`). A swing pressed out of standing or walking
# is the combo's next; out of a dash, a run, a slide or the air it is that way of moving's own
# (`MotionState.opener`: a lunge, a running, a sliding, a jump attack), which counts as a step of
# the combo all the same, so a lunge is followed by the second swing and then the third. The
# third step ends the combo. The count is kept a moment after a swing (`chain_time`) and then
# starts over.
#
# What the skills of the tree change about the swings is read off the walker (`Walker.sword`,
# a SwordSkill, all it knows as one): swings added to the combo's end; a swing out of a dash
# landing harder, or keeping the combo's count instead of lunging; the last swing breaking a
# wind-up; every swing striking a second time, lighter; a spell loosed as a swing's blow
# opens (SpellBook.loose_from_swing()); and a heavy swing that ends the combo when attack is
# held through a swing.
#
# A swing's moments are marks on its own clock. Until the blow's window has closed it is
# committed: the legs take no press and keep only a share of their pace (`AttackMove.pace`). After
# it, in recovery, a waiting attack chains the combo's next swing in place, and a jump, a dash or
# a slide the legs take ends the swing. The walker's hit box is open between the marks, and is
# closed whatever ends the action. The swing plays on the upper body alone, over the legs' own
# clip. As its blow opens the swing shows its arc before the walker, as far as the blow reaches
# and lying as the move has it (`AttackMove.slash_roll`, `slash_flip`), and a blow that lands
# shows where (placeholders, both effects).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const BARE_MIGHT: float = 0.5
const BARE_REACH: float = 0.75
const ECHO_TIME: float = 0.125
const SLASH: PackedScene = preload("res://world/effects/library/slash.tscn")
const HIT: PackedScene = preload("res://world/effects/library/hit.tscn")
const SLASH_HIGH: float = 1.1
const SLASH_SHARE: float = 0.75
const SIDE_TURN: float = 1.0

# -------------------------------------------------------------------------------------------------

@export var combo: Array[AttackMove] = []
@export var chain_time: float = 1.0

# -------------------------------------------------------------------------------------------------

var move: AttackMove = null

var _clock: float = 0.0
var _fresh: bool = false
var _opened: bool = false
var _closed: bool = false
var _last: bool = false
var _legs_then: State = null
var _from_dash: bool = false
var _echo_left: float = 0.0
var _held: bool = false
var _charged: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Chooses the swing to make now and counts it as a step of the combo; false when the way the
# walker moves has no attack (swimming), or for a swing chained in the air. A swing
# pressed afresh is the legs' own where they have one (but, for one who knows how, a swing
# out of a dash mid-combo is the combo's next); one chained is always the combo's next. A
# rider's is always the mount's sweep, pressed afresh or chained, and no step of the combo.
func take_up(fresh: bool) -> bool:
	var legs: MotionState = walker.legs()
	var steps: Array[AttackMove] = swings()
	if legs == null or not legs.armed or steps.is_empty():
		return false
	var opening: AttackMove = legs.opener_now()
	var keeps: bool = walker.sword.keeps_chain and legs is MotionDash \
			and not walker.airborne and walker.combo_step > 0
	_from_dash = false
	_charged = false
	if opening != null and legs.sweeps():
		move = opening
		_last = false
		return true
	if fresh and opening != null and not keeps:
		move = opening
		_from_dash = legs is MotionDash
	elif walker.airborne:
		return false
	else:
		move = steps[walker.combo_step % steps.size()]
	_last = walker.combo_step % steps.size() == steps.size() - 1
	walker.combo_step = (walker.combo_step + 1) % steps.size()
	return true

# The combo's swings as the walker makes them now: its own, then those its skills add.
func swings() -> Array[AttackMove]:
	var steps: Array[AttackMove] = []
	steps.append_array(combo)
	steps.append_array(walker.sword.extra)
	return steps

# A swing is committed until its blow's window has closed.
func holds_legs() -> bool:
	return not _closed

# Whether the blow's window has closed, so that the swing may be chained or cut short.
func recovering() -> bool:
	return _closed

# What a swing of one move takes: all of the move's damage times the weapon's might, or a
# share of it with bare hands, and what the walker's rings add to every blow of a weapon.
func damage_of(swing: AttackMove) -> int:
	var might: float = walker.weapon.might if walker.weapon != null else BARE_MIGHT
	var added: int = walker.record.gift().might if walker.record != null \
			and walker.weapon != null else 0
	return maxi(roundi(float(swing.damage) * might) + added, 1)

# =================================================================================================
# HOOKS
# =================================================================================================

# Learns its siblings, and holds time for a moment whenever its blow lands.
func init() -> void:
	super.init()
	walker.hit_box.struck.connect(_on_struck)
	pass

# Starts the swing.
func enter() -> void:
	_start()
	pass

# Closes the hit box whatever cut the swing short, gives the legs their pace back and lets
# the upper body go.
func exit() -> void:
	walker.hit_box.close(self)
	walker.pace_share = 1.0
	walker.stop_action()
	pass

# Counts the swing, keeping the combo's count alive as long as it lasts and a moment after:
# opens the hit box at its first mark and closes it at its second (a move that
# lasts until landing holds it open while the walker is in the air), striking once more,
# lighter, for one who knows how; slows the legs until then; in recovery chains the next
# swing on a waiting press (or the heavy one, with attack held through the swing), and ends
# if the legs burst into a jump, a dash or a slide; and ends when its time is up, or if the
# walker takes to water or a mount.
func physics(delta: float) -> State:
	var legs: MotionState = walker.legs()
	if legs == null or not legs.armed:
		return waiting
	if _fresh:
		_fresh = false
		walker.show_action(move.clip if walker.weapon != null or move.bare_clip.is_empty()
				else move.bare_clip, move.time)
	_clock += delta
	walker.keep_chain(chain_time)
	var held_open: bool = move.until_landing and walker.airborne
	if held_open:
		_clock = minf(_clock, move.active_until)
	_held = _held and input.held_attack
	if not _opened and _clock >= move.active_from:
		_opened = true
		_open_box(_blow(), _last and walker.sword.breaks_on_last)
		_show_slash()
		_loose_spells()
	elif _opened and not _closed and _clock >= move.active_until and not held_open:
		_closed = true
		_legs_then = legs
		walker.hit_box.close(self)
		if walker.sword.echo_share > 0.0:
			_echo_left = ECHO_TIME
			_open_box(maxi(roundi(float(_blow()) * walker.sword.echo_share), 1), false)
	elif _echo_left > 0.0:
		_echo_left -= delta
		if _echo_left <= 0.0:
			walker.hit_box.close(self)
	walker.pace_share = 1.0 if _closed else move.pace
	if _closed:
		if legs != _legs_then and legs.bursts():
			return waiting
		if walker.sword.charged != null and _held and not _charged and not walker.airborne \
				and not legs.sweeps():
			move = walker.sword.charged
			_from_dash = false
			_last = true
			walker.combo_step = 0
			_start()
			_charged = true
			return null
		if not _last and input.buffer.has(MotionInput.ATTACK) and take_up(false):
			input.buffer.consume(MotionInput.ATTACK)
			_start()
			return null
	return waiting if _clock >= move.time else null

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Begins the move in hand from its start: turned toward what the walker is locked on, or the
# way steered (unless it is a move that does not turn them), and, from a standstill or a walk,
# stepping into the blow at the move's `carry`.
func _start() -> void:
	_clock = 0.0
	_fresh = true
	_opened = false
	_closed = false
	_echo_left = 0.0
	_held = input.held_attack
	walker.hit_box.close(self)
	walker.keep_chain(chain_time)
	var toward: Vector3 = walker.quarry_way()
	if toward == Vector3.ZERO:
		toward = input.want
	if move.turns and toward.length() > 0.01:
		walker.face(toward)
	if not walker.airborne and Walker.flat(walker.velocity).length() < move.carry:
		walker.velocity = Vector3(walker.heading.x * move.carry, walker.velocity.y,
				walker.heading.z * move.carry)
	pass

# What the swing in hand takes: its damage, and more for one made out of a dash by a walker
# who knows how.
func _blow() -> int:
	var scale: float = walker.sword.opener_scale if _from_dash else 1.0
	return maxi(roundi(float(damage_of(move)) * scale), 1)

# Looses the spells the walker's skills have a swing loose, as its blow opens: each on the
# combo's last swing, or on every one, at its own share.
func _loose_spells() -> void:
	if walker.spell_book == null:
		return
	for one: SwordSkill in walker.sword.loosing:
		if not one.loose_on_every and not _last:
			continue
		var spell: Spell = one.looses if one.looses != null \
				else walker.spell_book.spell_at(one.looses_slot)
		walker.spell_book.loose_from_swing(spell, walker, one.loose_share)
	pass

# Opens the walker's hit box for a blow of the move in hand: before them, or, for a move made
# beside them, about them and as far to that side as the move says.
func _open_box(blow: int, breaking: bool) -> void:
	var beside: bool = not is_zero_approx(move.aside)
	walker.hit_box.open(blow, _box(), walker, breaking, beside, self)
	if beside:
		walker.hit_box.position.x += move.aside
	pass

# Shows the swing's arc before the walker, carried with them: as far out as the blow reaches,
# tipped over and turned as the move has it, and turned to the side of a move made beside
# them. Bare hands show none.
func _show_slash() -> void:
	if walker.weapon == null:
		return
	var way: Vector3 = walker.heading if is_zero_approx(move.aside) \
			else walker.heading.rotated(Vector3.UP, -signf(move.aside) * SIDE_TURN)
	var facing: Basis = Basis.looking_at(way).rotated(way, deg_to_rad(move.slash_roll))
	var made: Effect = Effect.spawn(SLASH, walker, walker.global_position
			+ Vector3.UP * SLASH_HIGH, facing)
	made.scale = Vector3(-1.0 if move.slash_flip else 1.0, 1.0, 1.0) * _box().z * SLASH_SHARE
	pass

# The box the swing strikes in: the move's, as much deeper as the weapon reaches, or shorter
# with bare hands.
func _box() -> Vector3:
	if walker.weapon == null:
		return Vector3(move.box.x, move.box.y, move.box.z * BARE_REACH)
	return move.box + Vector3(0.0, 0.0, walker.weapon.reach)

# The blow landed on something: time holds for a moment.
func _on_struck(hurt: HurtBox) -> void:
	if machine.current_state == self:
		HitStop.hold(get_tree())
		var struck: Node3D = hurt.get_parent() as Node3D
		if struck != null:
			Effect.spawn(HIT, walker.get_parent(), struck.global_position
					+ Vector3.UP * SLASH_HIGH, Basis.looking_at(walker.heading))
	pass
