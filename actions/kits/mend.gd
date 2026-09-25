class_name Mend
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var attribute: Attributes.Kind = Attributes.Kind.PSYCHE
@export var factor: int = 2

# =================================================================================================
# METHODS
# =================================================================================================

# How much Life a unit is short of whole.
static func missing(unit: Entity) -> int:
	return maxi(unit.vitals().life - unit.life, 0)

# Whether the target is a wounded ally in reach.
func can_mend(actor: Entity, mark: Entity, battle: Battle) -> bool:
	if mark == null or not mark.alive() or actor.hostile(mark) or Mend.missing(mark) <= 0:
		return false
	return battle.formation.reaches(actor, reach, mark.area)

# How much Life this would restore, capped by what is actually missing.
func amount(actor: Entity, mark: Entity) -> int:
	return mini(actor.score(attribute) * factor, Mend.missing(mark))

# =================================================================================================
# HOOKS
# =================================================================================================

# Every wounded ally in reach.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not affordable(actor):
		return found
	for one: Entity in battle.units():
		if can_mend(actor, one, battle):
			found.append(Order.on(actor, self, one))
	return found

# Closes as much of the target's wounds as the actor can manage.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if not order.free and not affordable(actor):
		return Outcome.refused(order)
	elif not can_mend(actor, order.target, battle):
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	made.flows.append(PoolChange.restore(order.target, Vitals.Pool.LIFE, amount(actor, order.target)))
	return made
