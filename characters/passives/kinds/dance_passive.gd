class_name DancePassive
extends Passive

# A dance of Strikes (Illyas's Identity Passive): every Strike the bearer lands adds a step, up to
# `steps_most`, and each step makes their Strikes land harder (the Condition's own strike_step);
# a turn without a Strike ends the Dance, and so does an Action that spends it (Finale).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const STRUCK: StringName = &"struck_this_turn"

# -------------------------------------------------------------------------------------------------

@export var dance: Condition = null
@export var steps_most: int = 3

# =================================================================================================
# HOOKS
# =================================================================================================

# A Strike that landed on an enemy adds a step, unless it was the one that spends the Dance.
func on_acted(bearer: Entity, done: Outcome, _battle: Battle) -> Outcome:
	var action: Action = done.order.listed() if done.order != null else null
	if action == null or action.form_of(bearer) != Action.Form.STRIKE or not _landed(bearer, done):
		return null
	bearer.set_counter(STRUCK, 1)
	if action is Ability and (action as Ability).scales_with == dance:
		return null
	var made: Outcome = Outcome.natural()
	made.effects.append(ConditionChange.at_level(bearer, dance,
			mini(bearer.level_of(dance) + 1, steps_most)).by(bearer))
	return made

# A turn begins with no Strike yet.
func on_turn_opened(bearer: Entity, _battle: Battle) -> Outcome:
	bearer.set_counter(STRUCK, 0)
	return null

# A turn without a Strike ends the Dance.
func on_turn_closed(bearer: Entity, _battle: Battle) -> Outcome:
	if bearer.counter(STRUCK) > 0 or not bearer.wears(dance):
		return null
	var made: Outcome = Outcome.natural()
	made.effects.append(ConditionChange.off(bearer, dance))
	return made

# Whether an outcome landed a blow on an enemy of the bearer's.
func _landed(bearer: Entity, done: Outcome) -> bool:
	for blow: Hit in done.blows:
		if blow.target != null and blow.target.hostile(bearer) and blow.amount > 0:
			return true
	return false
