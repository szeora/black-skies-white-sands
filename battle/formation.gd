class_name Formation
extends Node3D

# The battlefield as two lineups facing each other (GAME.md, Battlefield): the party on one side,
# its enemies on the other, a good way apart (`LINE_GAP`), each side one beside the other along a
# gentle arc, its middle drawn back from the other side and its ends forward (`ARC_DEPTH`, less
# for the enemies), the way a party stands rather than a rank on parade. The stage's own x runs
# from the party to its enemies, so a stage turned to any bearing lays out the same. Nothing about
# where a unit stands changes what it can reach: anyone may be aimed at from anywhere. A line
# longer than the stage is wide (a fifth ally summoned) stands closer together to fit it.
#
# It also stands the animals that fight beside their Hunters (KITS.md, Companion): a Creature
# each, a step behind and to one side of its Hunter's seat, which takes no place in the line, is
# nobody's target, walks on with its Hunter, and leaps at whoever it is sent to bite and back.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LINE_GAP: float = 12.0
const ARC_DEPTH: float = 2.0
const FOE_ARC: float = 1.0
const SPACING: float = 4.0
const PARTY_SPACING: float = 6.0
const MARCH_BACK: float = 14.0
const MARCH_STEP: float = 0.12
const MARCH_PACE: float = 6.0
const MARCH_LAST: int = 4
const LINE_SPAN: float = 24.0
const ESCORT_BACK: float = 0.75
const ESCORT_ASIDE: float = 1.25
const POUNCE_GAP: float = 1.25
const GATHER_SPACING: float = 2.25

# -------------------------------------------------------------------------------------------------

var _battle: Battle = null
var _escorts: Dictionary[Entity, Creature] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the formation to a battle.
func setup(battle: Battle) -> void:
	_battle = battle
	pass

# Everyone on one side, standing or fallen, in lineup order; nobody gone from the field (a
# creature not yet called, a decoy burst).
func line_of(team: Entity.Team) -> Array[Entity]:
	var found: Array[Entity] = []
	for child: Node in _battle.entities.get_children():
		var unit: Entity = child as Entity
		if unit != null and unit.team == team and not unit.gone:
			found.append(unit)
	found.sort_custom(func(a: Entity, b: Entity) -> bool:
			return a.line_place() < b.line_place())
	return found

# Where one unit stands in the stage's own frame: its side's line, spaced by how big everyone in
# it stands, centred, and bowed back in the middle. The party stands wider apart than its enemies
# (`PARTY_SPACING`), so the close shot over one ally's shoulder shows no other.
func seat_of(unit: Entity) -> Vector3:
	var line: Array[Entity] = line_of(unit.team)
	var widths: Array[float] = []
	var span: float = 0.0
	var gap: float = PARTY_SPACING if unit.team == Entity.Team.ALLY else SPACING
	for one: Entity in line:
		widths.append(gap * maxf(one.stature(), 1.0))
		span += widths.back()
	var squeeze: float = minf(LINE_SPAN / maxf(span, 0.01), 1.0)
	span *= squeeze
	var along: float = -span * 0.5
	var at: float = 0.0
	for index: int in range(line.size()):
		if line[index] == unit:
			at = along + widths[index] * squeeze * 0.5
			break
		along += widths[index] * squeeze
	var side: float = -1.0 if unit.team == Entity.Team.ALLY else 1.0
	var bend: float = 1.0 - pow(at / maxf(span * 0.5, 0.01), 2.0)
	var depth: float = (ARC_DEPTH if unit.team == Entity.Team.ALLY else FOE_ARC) * bend
	return Vector3(side * (LINE_GAP * 0.5 + depth), 0.0, at)

# Where a side's winners gather to strike their poses once a fight is won, in the stage's own
# frame: in the order they stand, `GATHER_SPACING` apart (more for anyone bigger), centred on
# where their line's middle stands, so the closing shot holds them all close.
func gather_seats(winners: Array[Entity]) -> PackedVector3Array:
	var found: PackedVector3Array = []
	if winners.is_empty():
		return found
	var middle: Vector3 = Vector3.ZERO
	var span: float = 0.0
	for one: Entity in winners:
		middle += seat_of(one)
		span += GATHER_SPACING * maxf(one.stature(), 1.0)
	middle /= float(winners.size())
	var along: float = -span * 0.5
	for one: Entity in winners:
		var width: float = GATHER_SPACING * maxf(one.stature(), 1.0)
		found.append(Vector3(middle.x, 0.0, along + width * 0.5))
		along += width
	return found

# Who stands next to a unit in its own line, on either hand: none, one or two.
func beside(unit: Entity) -> Array[Entity]:
	var line: Array[Entity] = line_of(unit.team)
	var at: int = line.find(unit)
	var found: Array[Entity] = []
	if at > 0:
		found.append(line[at - 1])
	if at >= 0 and at < line.size() - 1:
		found.append(line[at + 1])
	return found

# Puts every unit in its seat on the ground, at once, and every companion beside its Hunter.
func arrange() -> void:
	for child: Node in _battle.entities.get_children():
		var unit: Entity = child as Entity
		if unit != null:
			unit.view.stand_at(GroundRay.point_below(get_world_3d(), to_global(seat_of(unit))), 0.0)
	for hunter: Entity in _escorts:
		_escorts[hunter].global_position = _escort_seat(hunter)
		_escorts[hunter].rotation.y = hunter.rotation.y
	pass

# Stands a unit's companion beside it: a Creature of that Beast, which is no combatant.
func escort(unit: Entity, kind: Beast) -> Creature:
	dismiss(unit)
	var beside_it: Creature = Creature.new()
	beside_it.name = "Escort%d" % (_escorts.size() + 1)
	add_child(beside_it)
	beside_it.wear(kind)
	_escorts[unit] = beside_it
	if unit.is_inside_tree():
		beside_it.global_position = _escort_seat(unit, unit.global_position)
		beside_it.rotation.y = unit.rotation.y
	return beside_it

# Sends a unit's companion away, when the unit no longer keeps one.
func dismiss(unit: Entity) -> void:
	if _escorts.has(unit):
		_escorts[unit].queue_free()
		_escorts.erase(unit)
	pass

# The companion standing beside a unit, or null.
func escort_of(unit: Entity) -> Creature:
	return _escorts.get(unit, null)

# A companion leaps at whoever it bites, bites as it arrives, and leaps back to its Hunter's side.
func pounce(hunter: Entity, target: Entity, time: float) -> void:
	var fang: Creature = escort_of(hunter)
	if fang == null or target == null or time <= 0.0:
		return
	var home: Vector3 = _escort_seat(hunter)
	var way: Vector3 = Walker.flat(target.global_position - home)
	var at: Vector3 = GroundRay.point_below(get_world_3d(), home + way.normalized()
			* maxf(way.length() - POUNCE_GAP * target.stature(), 0.0))
	var leap: Tween = fang.create_tween()
	leap.tween_property(fang, ^"global_position", at, time)
	leap.tween_callback(fang.act.bind(&"strike"))
	leap.tween_interval(time * 0.5)
	leap.tween_property(fang, ^"global_position", home, time)
	pass

# Lays a fallen Hunter's companion down beside them.
func lay_down(unit: Entity) -> void:
	var beside_it: Creature = escort_of(unit)
	if beside_it != null:
		beside_it.fall()
	pass

# Walks both sides on to their seats and returns how long the longest walk takes: from where
# each stood in the world when the fight was met, at a walker's pace, or from the wings. Each
# turns to face its enemies as it arrives.
func march_in(time: float, starts: Dictionary[Entity, Vector3] = {}) -> float:
	if time <= 0.0:
		return 0.0
	var aside: Vector3 = global_basis.x.normalized()
	var longest: float = time
	for unit: Entity in _battle.units():
		var home: Vector3 = unit.global_position
		var side: float = -1.0 if unit.team == Entity.Team.ALLY else 1.0
		var from: Vector3 = starts.get(unit, home + aside * (side * MARCH_BACK))
		var start: Vector3 = GroundRay.point_below(get_world_3d(), from)
		var walk: float = Walker.flat(home - start).length() / MARCH_PACE \
				if starts.has(unit) else 0.0
		var stride: float = maxf(time, walk) + float(mini(unit.rank, MARCH_LAST)) * MARCH_STEP
		unit.global_position = start
		unit.view.stand_at(home, stride, _battle.face_foes.bind(unit))
		longest = maxf(longest, stride)
		var beside_it: Creature = escort_of(unit)
		if beside_it != null:
			var seat: Vector3 = _escort_seat(unit, home)
			beside_it.global_position = GroundRay.point_below(get_world_3d(),
					start + seat - home)
			beside_it.look_at(Vector3(seat.x, beside_it.global_position.y, seat.z))
			var walk_on: Tween = beside_it.create_tween()
			walk_on.tween_property(beside_it, ^"global_position", seat, stride) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			walk_on.tween_property(beside_it, ^"rotation:y", unit.rotation.y, 0.25)
	return longest

# Where a unit's companion stands, on the ground: a step behind the unit's seat (or a point given
# for it) and to one side along the line — for an ally, its left, away from the camera, which
# looks over their right shoulder.
func _escort_seat(unit: Entity, at: Vector3 = Vector3.INF) -> Vector3:
	var seat: Vector3 = at if at.is_finite() else to_global(seat_of(unit))
	var side: float = -1.0 if unit.team == Entity.Team.ALLY else 1.0
	var offset: Vector3 = global_basis.x.normalized() * side * ESCORT_BACK \
			+ global_basis.z.normalized() * side * ESCORT_ASIDE
	return GroundRay.point_below(get_world_3d(), seat + offset)
