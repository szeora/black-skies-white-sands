class_name MarkPassive
extends Passive

# A mark of the bearer's that stands on one enemy at a time and goes on when that enemy falls (the
# Crow, the Bond, Harpooned): put on as the fight opens (`opens_on`), or on whoever the bearer's
# Strikes land on (`on_strike`); passed on, when its bearer falls, to the enemy with the most or
# the least Life (`passes_to_most`), for so much Power to the bearer (`power_on_pass`). What the
# mark itself does is the Condition's.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Opening { NONE, MOST_LIFE }

# -------------------------------------------------------------------------------------------------

@export var mark: Condition = null
@export var opens_on: Opening = Opening.NONE
@export var on_strike: bool = false
@export var passes_on: bool = true
@export var passes_to_most: bool = false
@export var power_on_pass: int = 0

# =================================================================================================
# HOOKS
# =================================================================================================

# As the fight opens, the mark goes on the enemy with the most Life, when it says so.
func on_fight_opened(bearer: Entity, battle: Battle) -> Outcome:
	if opens_on == Opening.NONE:
		return null
	var first: Entity = MarkPassive.pick(bearer, battle, null, true)
	if first == null:
		return null
	var made: Outcome = Outcome.natural()
	made.effects.append(ConditionChange.upon(first, mark).by(bearer))
	return made

# A Strike of the bearer's moves the mark onto the first enemy it landed on, when it says so, so
# the menu and the planner already see it there.
func shape_outcome(bearer: Entity, made: Outcome, _battle: Battle) -> void:
	if not on_strike or made.order == null \
			or made.order.listed().form_of(bearer) != Action.Form.STRIKE:
		return
	for blow: Hit in made.blows:
		if blow.target == null or not blow.target.hostile(bearer) or blow.reflex:
			continue
		var before: Entity = bearer.marked_with(mark)
		if before == blow.target:
			return
		if before != null:
			made.effects.append(ConditionChange.off(before, mark))
		made.effects.append(ConditionChange.upon(blow.target, mark).by(bearer))
		return
	pass

# When the enemy wearing the bearer's mark falls, the mark goes on, and the bearer gains Power.
func on_felled(bearer: Entity, fallen: Entity, battle: Battle) -> Outcome:
	if not passes_on or not fallen.hostile(bearer) or fallen.layers.get(mark, null) != bearer:
		return null
	var made: Outcome = Outcome.natural()
	var next: Entity = MarkPassive.pick(bearer, battle, fallen, passes_to_most)
	if next != null:
		made.effects.append(ConditionChange.upon(next, mark).by(bearer))
	if power_on_pass > 0:
		made.flows.append(PoolChange.restore(bearer, Vitals.Pool.POWER, power_on_pass,
				tr(display_name)))
	return made

# The enemy of the bearer's with the most, or the least, Life, but one left out; null with none.
static func pick(bearer: Entity, battle: Battle, left_out: Entity, most: bool) -> Entity:
	var found: Entity = null
	for one: Entity in battle.units():
		if one == left_out or not one.hostile(bearer):
			continue
		if found == null or (one.life > found.life if most else one.life < found.life):
			found = one
	return found
