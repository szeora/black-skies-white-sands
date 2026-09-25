class_name Fortune
extends SupportAction

# =================================================================================================
# HOOKS
# =================================================================================================

# The support it grants, but refreshed rather than stacked if the target already wears it.
func resolve(order: Order, battle: Battle) -> Outcome:
	var made: Outcome = super(order, battle)
	if not made.valid:
		return made
	var stacked: Array[ConditionChange] = []
	for charm: ConditionChange in made.effects:
		if charm.unit.wears(charm.condition):
			stacked.append(ConditionChange.off(charm.unit, charm.condition))
		stacked.append(charm)
	made.effects = stacked
	return made
