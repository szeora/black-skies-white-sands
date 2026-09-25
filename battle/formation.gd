class_name Formation
extends Node3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SHIFT_TIME: float = 0.25
const MARCH_BACK: float = 14.0
const MARCH_STEP: float = 0.12
const MARCH_PACE: float = 6.0
const MARK_PATHS: PackedStringArray = ["", "res://characters/conditions/engaged.tres",
		"res://characters/conditions/screened.tres", "res://characters/conditions/flanked.tres"]

# -------------------------------------------------------------------------------------------------

static var _marks: Array[Condition] = []

var _battle: Battle = null
var _areas: Array[BattleArea] = []

# =================================================================================================
# METHODS
# =================================================================================================

# The Condition that shows one placement, loaded on first use: preloading it here would close a
# load cycle (Condition, Rule, Battle, and back to the Formation).
static func placement_mark(kind: Condition.Placement) -> Condition:
	if _marks.is_empty():
		for path: String in MARK_PATHS:
			_marks.append(load(path) as Condition if not path.is_empty() else null)
	return _marks[kind]

# Binds the formation to a battle and gathers every area under it.
func setup(battle: Battle) -> void:
	_battle = battle
	_areas.clear()
	_gather(self)
	pass

# -------------------------------------------------------------------------------------------------

# The eight areas of the field.
func areas() -> Array[BattleArea]:
	return _areas

# -------------------------------------------------------------------------------------------------

# Everyone standing in an area, whichever side they are on.
func within(area: BattleArea) -> Array[Entity]:
	var found: Array[Entity] = []
	for unit: Entity in _battle.units():
		if unit.area == area:
			found.append(unit)
	return found

# Everyone of one team standing in an area.
func crew(area: BattleArea, team: Entity.Team) -> Array[Entity]:
	var found: Array[Entity] = []
	for unit: Entity in within(area):
		if unit.team == team:
			found.append(unit)
	return found

# Whether an area can take one more, counting a Nightmare that fills it alone.
func has_room(area: BattleArea, comer: Entity = null) -> bool:
	var line: Array[Entity] = within(area)
	for one: Entity in line:
		if one.alone() and one != comer:
			return false
	if comer != null and comer.alone():
		return line.is_empty() or (line.size() == 1 and line[0] == comer)
	return line.size() < area.capacity

# -------------------------------------------------------------------------------------------------

# Every area a unit could reach with one reach kind.
func reachable(actor: Entity, reach: Action.Reach, from: BattleArea = null) -> Array[BattleArea]:
	var here: BattleArea = from if from != null else actor.area
	var found: Array[BattleArea] = []
	if here == null:
		return found
	for there: BattleArea in _areas:
		if _reaches(here, there, reach):
			found.append(there)
	return found

# Whether a unit reaches an area with one reach kind.
func reaches(actor: Entity, reach: Action.Reach, there: BattleArea) -> bool:
	return actor.area != null and there != null \
			and _reaches(actor.area, there, reach)

# -------------------------------------------------------------------------------------------------

# Whether a unit shares its area with anyone hostile to it: Engaged, so its Long attacks land
# lighter and walking out gives each of them a free Attack.
func engaged(unit: Entity) -> bool:
	if unit.area == null:
		return false
	for other: Entity in within(unit.area):
		if other.alive() and unit.hostile(other):
			return true
	return false

# Whether a unit in a Rearguard is Screened: the Vanguard in front of it holds one of its side.
func screened(mark: Entity) -> bool:
	var screen: BattleArea = _screen_of(mark)
	if screen == null:
		return false
	for other: Entity in within(screen):
		if other.alive() and not other.hostile(mark):
			return true
	return false

# Whether a Screened target is screened from one actor: from a Flank, from that Vanguard, or
# from inside the Rearguard itself, the screen is no help.
func covered(actor: Entity, mark: Entity) -> bool:
	if actor.area == null or not screened(mark):
		return false
	return actor.area.row != BattleArea.Row.FLANK and actor.area != _screen_of(mark) \
			and actor.area != mark.area

# The areas around a target's own that hold someone hostile to it; two or more and it is Flanked.
func flankers(mark: Entity) -> Array[BattleArea]:
	var found: Array[BattleArea] = []
	if mark.area == null:
		return found
	for there: BattleArea in mark.area.near():
		for other: Entity in within(there):
			if other.alive() and other.hostile(mark):
				found.append(there)
				break
	return found

# Whether a target has hostile bodies in two or more of the areas around it.
func flanked(mark: Entity) -> bool:
	return flankers(mark).size() >= 2

# How much of a blow lands for where the two stand: a Long attack takes the Engaged share when
# its actor is Engaged, and the Screened share when its target is screened from it. Spells and
# area strikes ignore both.
func position_share(actor: Entity, mark: Entity, deed: OffensiveAction) -> float:
	if not _long_shot(actor, deed):
		return 1.0
	var share: float = 1.0
	if engaged(actor):
		share *= Formation.placement_mark(Condition.Placement.ENGAGED).placement_share
	if covered(actor, mark):
		share *= Formation.placement_mark(Condition.Placement.SCREENED).placement_share
	return share

# Why a blow lands lighter for where the two stand, for the forecast.
func position_remarks(actor: Entity, mark: Entity, deed: OffensiveAction) -> PackedStringArray:
	var found: PackedStringArray = []
	if not _long_shot(actor, deed):
		return found
	if engaged(actor):
		found.append("Engaged")
	if covered(actor, mark):
		found.append("Screened")
	return found

# Puts the Engaged, Screened and Flanked Conditions on everyone standing that way and takes them
# off everyone who no longer is, so where a unit stands shows as tags on its plate.
func refresh_placements() -> void:
	for unit: Entity in _battle.units():
		_wear(unit, Condition.Placement.ENGAGED, engaged(unit))
		_wear(unit, Condition.Placement.SCREENED, screened(unit))
		_wear(unit, Condition.Placement.FLANKED, flanked(unit))
	pass

# -------------------------------------------------------------------------------------------------

# Moves a unit into an area and re-slots the bodies in both the old and the new one.
func place(unit: Entity, area: BattleArea, snap: bool = false) -> void:
	var left: BattleArea = unit.area
	unit.area = area
	_arrange(area, snap)
	if left != null and left != area:
		_arrange(left, snap)
	pass

# Seats a unit in its preferred rank, falling back to any area on its side with room.
func deploy(unit: Entity, row: BattleArea.Row) -> bool:
	var wanted: Array[BattleArea] = []
	for area: BattleArea in _areas:
		if area.row == row and area.belongs(unit.team):
			wanted.append(area)
	for area: BattleArea in _areas:
		if area.belongs(unit.team) and not wanted.has(area):
			wanted.append(area)
	for area: BattleArea in wanted:
		if has_room(area, unit):
			place(unit, area, true)
			return true
	return false

# The area of one rank on one side.
func home(team: Entity.Team, row: BattleArea.Row) -> BattleArea:
	for area: BattleArea in _areas:
		if area.row == row and area.belongs(team):
			return area
	return null

# The adjacent area that takes a unit furthest from a point and still has room. "taken" counts
# whoever has already been sent somewhere this action, so a rout never overfills one area.
func away(unit: Entity, from: BattleArea,
		taken: Dictionary[BattleArea, int] = {}) -> BattleArea:
	if unit.area == null or from == null:
		return null
	var best: BattleArea = null
	var most: float = unit.area.global_position.distance_to(from.global_position)
	for there: BattleArea in unit.area.near():
		var gap: float = there.global_position.distance_to(from.global_position)
		var room: bool = has_room(there, unit) if taken.is_empty() \
				else within(there).size() + taken.get(there, 0) < there.capacity
		if gap > most and room:
			best = there
			most = gap
	return best

# The adjacent area one step toward the unit's own side.
func behind(unit: Entity) -> BattleArea:
	return _toward(unit, -1.0 if unit.team == Entity.Team.ALLY else 1.0)

# The adjacent area one step toward the enemy.
func ahead(unit: Entity) -> BattleArea:
	return _toward(unit, 1.0 if unit.team == Entity.Team.ALLY else -1.0)

# Re-slots one area's bodies, easing them into place.
func rearrange(area: BattleArea) -> void:
	_arrange(area, false)
	pass

# Walks both sides on to their seats and returns how long the longest walk takes: from where
# each stood in the world when the fight was met, at a walker's pace, or from the wings.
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
		unit.stand_at(home, stride)
		longest = maxf(longest, stride)
	return longest

# A round of every hazard on the field: its condition, its mending, and one round off it.
func tick_hazards() -> Outcome:
	var made: Outcome = Outcome.natural()
	for area: BattleArea in _areas:
		if area.hazard == null:
			continue
		var sky: Hazard = area.hazard
		var from: Entity = area.hazard_source
		for unit: Entity in within(area):
			if sky.spare_source and unit == from:
				continue
			var friend: bool = from != null and not from.hostile(unit)
			if sky.condition != null and not friend:
				made.effects.append(ConditionChange.upon(unit, sky.condition))
			elif sky.condition != null and from == null:
				made.effects.append(ConditionChange.upon(unit, sky.condition))
			if friend and sky.mend > 0:
				made.flows.append(PoolChange.restore(unit, Vitals.Pool.LIFE, sky.mend))
			if friend and sky.cleanse:
				for one: Condition in unit.worn():
					if one.bane:
						made.effects.append(ConditionChange.off(unit, one))
		var aged: HazardChange = HazardChange.over(area, sky, area.hazard_left - 1)
		aged.source = from
		made.weathers.append(aged)
	return made

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Whether a deed is a Long attack at one target: a strike that is no Spell, reaching past its
# neighbours, whether an armament's Attack or a Nightmare's own.
func _long_shot(actor: Entity, deed: OffensiveAction) -> bool:
	return not deed.spell and not deed.whole_area \
			and actor.reach_of(deed) == Action.Reach.RANGED

# The Vanguard in front of a unit standing in a Rearguard, or null anywhere else.
func _screen_of(mark: Entity) -> BattleArea:
	if mark.area == null or mark.area.row != BattleArea.Row.REAR:
		return null
	for area: BattleArea in _areas:
		if area.row == BattleArea.Row.VAN and area.camp == mark.area.camp:
			return area
	return null

# Puts a placement's Condition on a unit or takes it off, only when that changes.
func _wear(unit: Entity, kind: Condition.Placement, on: bool) -> void:
	var condition: Condition = Formation.placement_mark(kind)
	if on and not unit.wears(condition):
		unit.adorn(condition, 0)
	elif not on and unit.wears(condition):
		unit.lift(condition)
	pass

# Collects every BattleArea under a node, however deep.
func _gather(node: Node) -> void:
	for child: Node in node.get_children():
		var area: BattleArea = child as BattleArea
		if area != null:
			_areas.append(area)
		_gather(child)
	pass

# Whether one area reaches another: itself for self, itself or a neighbour for melee, all else.
func _reaches(here: BattleArea, there: BattleArea, reach: Action.Reach) -> bool:
	match reach:
		Action.Reach.SELF:
			return there == here
		Action.Reach.MELEE:
			return there == here or here.adjacent(there)
	return true

# The adjacent area furthest along one direction of the field that still has room.
func _toward(unit: Entity, way: float) -> BattleArea:
	if unit.area == null:
		return null
	var best: BattleArea = null
	var most: float = 0.0
	var here: float = to_local(unit.area.global_position).x
	for there: BattleArea in unit.area.near():
		var gain: float = (to_local(there.global_position).x - here) * way
		if gain > most and has_room(there, unit):
			best = there
			most = gain
	return best

# Re-slots the bodies in one area so two of them never stand in the same spot.
func _arrange(area: BattleArea, snap: bool) -> void:
	var line: Array[Entity] = within(area)
	line.sort_custom(Formation._before)
	for index: int in range(line.size()):
		line[index].tier = index
		var spot: Vector3 = area.global_position if line[index].alone() \
				else area.slot(index, line.size())
		line[index].stand_at(GroundRay.point_below(get_world_3d(), spot),
				0.0 if snap else SHIFT_TIME)
	pass

# Standing order within an area: allies first, then roster order.
static func _before(a: Entity, b: Entity) -> bool:
	if a.team != b.team:
		return a.team == Entity.Team.ALLY
	return a.rank < b.rank
