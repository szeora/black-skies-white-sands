class_name MendCleansePassive
extends Passive

# Life restored also cleanses (Sharona's Identity Passive): whenever the bearer restores an ally's
# Life, that ally also loses the last harmful stack laid on them.

# =================================================================================================
# HOOKS
# =================================================================================================

# Adds the cleansing to every ally whose Life the bearer's Action restores.
func shape_outcome(bearer: Entity, made: Outcome, _battle: Battle) -> void:
	var cleansed: Array[Entity] = []
	for flow: PoolChange in made.flows:
		var one: Entity = flow.unit
		if flow.pool != Vitals.Pool.LIFE or flow.amount <= 0 or one.hostile(bearer) \
				or one.stacks.is_empty() or cleansed.has(one) or MendCleansePassive._taken(made, one):
			continue
		cleansed.append(one)
		made.doses.append(ElementChange.of(one, one.last_stacked(), -1, tr(display_name)))
	pass

# Whether the outcome already takes stacks off that unit.
static func _taken(made: Outcome, one: Entity) -> bool:
	for dose: ElementChange in made.doses:
		if dose.unit == one and dose.amount < 0:
			return true
	return false
