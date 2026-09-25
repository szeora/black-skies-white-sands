class_name Dawn
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var attribute: Attributes.Kind = Attributes.Kind.PSYCHE
@export var factor: int = 2

# =================================================================================================
# METHODS
# =================================================================================================

# Whether the target is an ally in reach with wounds to close or a bane to lift.
func can_mend(actor: Entity, mark: Entity, battle: Battle) -> bool:
	if mark == null or not mark.alive() or actor.hostile(mark):
		return false
	elif not battle.formation.reaches(actor, reach, mark.area):
		return false
	return mending(actor, mark) > 0 or blight(mark) != null

# How much Life this would restore, capped by what is actually missing.
func mending(actor: Entity, mark: Entity) -> int:
	var missing: int = maxi(mark.vitals().life - mark.life, 0)
	return mini(actor.score(attribute) * factor, missing)

# The first bane on the target that is not a curse, or null.
func blight(mark: Entity) -> Condition:
	for one: Condition in mark.worn():
		if one.bane and not one.curse:
			return one
	return null

# =================================================================================================
# HOOKS
# =================================================================================================

# Every ally in reach who is hurt or afflicted.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not affordable(actor):
		return found
	for one: Entity in battle.units():
		if can_mend(actor, one, battle):
			found.append(Order.on(actor, self, one))
	return found

# Closes wounds and lifts one bane, whichever of the two applies.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if not order.free and not affordable(actor):
		return Outcome.refused(order)
	elif not can_mend(actor, order.target, battle):
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	var heal: int = mending(actor, order.target)
	if heal > 0:
		made.flows.append(PoolChange.restore(order.target, Vitals.Pool.LIFE, heal))
	var ill: Condition = blight(order.target)
	if ill != null:
		made.effects.append(ConditionChange.off(order.target, ill))
	return made
