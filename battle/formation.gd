class_name Formation
extends Node3D

# The battlefield as two lineups facing each other (GAME.md, Battlefield): the party on one side,
# its enemies on the other, a good way apart (`LINE_GAP`), each side one beside the other along a
# gentle arc, its middle drawn back from the other side and its ends forward (`ARC_DEPTH`, less
# for the enemies), the way a party stands rather than a rank on parade. The stage's own x runs
# from the party to its enemies, so a stage turned to any bearing lays out the same. Nothing about
# where a unit stands changes what it can reach: anyone may be aimed at from anywhere.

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

# -------------------------------------------------------------------------------------------------

var _battle: Battle = null

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the formation to a battle.
func setup(battle: Battle) -> void:
	_battle = battle
	pass

# Everyone on one side, standing or fallen, in lineup order.
func line_of(team: Entity.Team) -> Array[Entity]:
	var found: Array[Entity] = []
	for child: Node in _battle.entities.get_children():
		var unit: Entity = child as Entity
		if unit != null and unit.team == team:
			found.append(unit)
	found.sort_custom(func(a: Entity, b: Entity) -> bool: return a.rank < b.rank)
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
	var along: float = -span * 0.5
	var at: float = 0.0
	for index: int in range(line.size()):
		if line[index] == unit:
			at = along + widths[index] * 0.5
			break
		along += widths[index]
	var side: float = -1.0 if unit.team == Entity.Team.ALLY else 1.0
	var bend: float = 1.0 - pow(at / maxf(span * 0.5, 0.01), 2.0)
	var depth: float = (ARC_DEPTH if unit.team == Entity.Team.ALLY else FOE_ARC) * bend
	return Vector3(side * (LINE_GAP * 0.5 + depth), 0.0, at)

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

# Puts every unit in its seat on the ground, at once.
func arrange() -> void:
	for child: Node in _battle.entities.get_children():
		var unit: Entity = child as Entity
		if unit != null:
			unit.view.stand_at(GroundRay.point_below(get_world_3d(), to_global(seat_of(unit))), 0.0)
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
		var stride: float = maxf(time, walk) + float(unit.rank) * MARCH_STEP
		unit.global_position = start
		unit.view.stand_at(home, stride, _battle.face_foes.bind(unit))
		longest = maxf(longest, stride)
	return longest
