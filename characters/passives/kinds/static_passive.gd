class_name StaticPassive
extends Passive

# A storm kept in reserve (Ozydias's Identity Passive): every Action of the bearer's but a Strike
# builds a level of their Static, up to `most`; a Strike spends it all, laying a stack of `element`
# for each level on every enemy it lands on.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var static_charge: Condition = null
@export var element: Element = null
@export var most: int = 3

# =================================================================================================
# HOOKS
# =================================================================================================

# What the bearer's Strikes lay: a stack for every level of Static.
func strike_doses(bearer: Entity) -> Array[ElementDose]:
	var found: Array[ElementDose] = []
	var height: int = bearer.level_of(static_charge)
	if height > 0 and element != null:
		found.append(ElementDose.of(element, height))
	return found

# A Strike spends the Static it lays.
func shape_outcome(bearer: Entity, made: Outcome, _battle: Battle) -> void:
	if made.order == null or made.order.listed().form_of(bearer) != Action.Form.STRIKE \
			or bearer.level_of(static_charge) <= 0:
		return
	made.effects.append(ConditionChange.off(bearer, static_charge))
	pass

# Every other Action builds a level.
func on_acted(bearer: Entity, done: Outcome, _battle: Battle) -> Outcome:
	if done.order == null or done.order.listed().form_of(bearer) == Action.Form.STRIKE \
			or done.order.listed() is Defend or done.order.listed() is Use:
		return null
	var made: Outcome = Outcome.natural()
	made.effects.append(ConditionChange.at_level(bearer, static_charge,
			mini(bearer.level_of(static_charge) + 1, most)).by(bearer))
	return made
