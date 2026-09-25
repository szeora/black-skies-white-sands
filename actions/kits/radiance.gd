class_name Radiance
extends OffensiveAction

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var attribute: Attributes.Kind = Attributes.Kind.PSYCHE
@export var element: StringName = &"light"

# =================================================================================================
# METHODS
# =================================================================================================

# Whether the actor may sweep that area and there is anyone hostile in it.
func can_shine(actor: Entity, there: BattleArea, battle: Battle) -> bool:
	if not can_sweep(actor, there, battle):
		return false
	for one: Entity in battle.formation.within(there):
		if actor.hostile(one):
			return true
	return false

# =================================================================================================
# HOOKS
# =================================================================================================

# The parent's blow, raised by the actor's attribute, which a lighter share or a frail target
# scales like the rest.
func blow_on(actor: Entity, mark: Entity, share: float = 1.0) -> Hit:
	var made: Hit = super(actor, mark, share)
	if made.missed:
		return made
	made.raw += roundi(float(actor.score(attribute)) * actor.damage_scale(self) * share
			* mark.frailty())
	made.amount = maxi(made.raw - made.guard, 0)
	return made

# Every reachable area with a foe in it.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not affordable(actor):
		return found
	for there: BattleArea in battle.formation.areas():
		if can_shine(actor, there, battle):
			found.append(Order.at(actor, self, there))
	return found

# The sweep, with its element folded into every blow that lands.
func resolve(order: Order, battle: Battle) -> Outcome:
	if order.target != null or not can_shine(order.actor, order.area, battle):
		return Outcome.refused(order)
	var made: Outcome = super(order, battle)
	var light: Element = Element.of(element)
	if not made.valid or light == null:
		return made
	for blow: Hit in made.blows.duplicate():
		var shone: Outcome = Outcome.granted(Order.on(order.actor, self, blow.target), 0)
		shone.blows.append(blow)
		light.add_element(order.actor, shone, battle)
		made.steps.append_array(shone.steps)
		made.flows.append_array(shone.flows)
		made.effects.append_array(shone.effects)
	return made
