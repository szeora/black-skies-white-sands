class_name FreeEchoPassive
extends Passive

# The first Action each fight that repeats another or turns enemies' Actions back costs no Power
# (Gwendolyn's Identity Passive): an Echo, or one that puts on a mirror.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SPENT: StringName = &"free_echo_spent"

# =================================================================================================
# HOOKS
# =================================================================================================

# Makes the first such Action of the fight free.
func shape_outcome(bearer: Entity, made: Outcome, _battle: Battle) -> void:
	if bearer.counter(SPENT) > 0 or made.order == null or not FreeEchoPassive.echoes(made.order):
		return
	made.cost = 0
	pass

# Notes that the free one has been taken.
func on_acted(bearer: Entity, done: Outcome, _battle: Battle) -> Outcome:
	if done.order != null and FreeEchoPassive.echoes(done.order):
		bearer.set_counter(SPENT, 1)
	return null

# Whether an order repeats an Action or turns enemies' Actions back.
static func echoes(order: Order) -> bool:
	var action: Action = order.listed()
	if action is Echo:
		return true
	if action is Ability:
		for dose: ConditionDose in (action as Ability).grants:
			if dose.condition != null and dose.condition.reflect > 0.0:
				return true
	return false
