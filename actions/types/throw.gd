class_name Throw
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

const HEAVY_STRENGTH: int = 5
const DILUTED: int = 2

# =================================================================================================
# METHODS
# =================================================================================================

# Everything throwable in the bag, minus heavy arms the actor is too weak to hurl.
static func stocked(actor: Entity) -> Array[Item]:
	var found: Array[Item] = []
	var kept: Inventory = Use.bag_for(actor)
	if kept == null:
		return found
	for one: Item in kept.items:
		if not one.article.throwable:
			continue
		var arm: Armament = one.article as Armament
		if arm != null and arm.weight == Article.Weight.HEAVY \
				and actor.score(Attributes.Kind.STRENGTH) < HEAVY_STRENGTH:
			continue
		found.append(one)
	return found

# The stocked item the chosen option names, or the first one.
static func picked(actor: Entity, option: StringName) -> Item:
	var roll: Array[Item] = Throw.stocked(actor)
	for one: Item in roll:
		if StringName(one.article.resource_path) == option:
			return one
	return roll.front() if not roll.is_empty() else null

# =================================================================================================
# HOOKS
# =================================================================================================

# A throw threatens little on its own; what it throws carries the harm.
func power() -> int:
	return 1

# One option per distinct throwable article in the bag.
func choices(actor: Entity) -> Array[StringName]:
	var found: Array[StringName] = []
	for one: Item in Throw.stocked(actor):
		var key: StringName = StringName(one.article.resource_path)
		if not found.has(key):
			found.append(key)
	return found

# Every foe in reach, and every area with anyone standing in it.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not affordable(actor) or Throw.stocked(actor).is_empty():
		return found
	for there: BattleArea in battle.formation.areas():
		if not battle.formation.within(there).is_empty():
			found.append(Order.at(actor, self, there))
	for one: Entity in battle.units():
		if actor.hostile(one) and not one.hidden():
			found.append(Order.on(actor, self, one))
	return found

# Hurls the item: a weapon strikes one foe, anything else scatters over an area.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	var item: Item = Throw.picked(actor, order.option)
	if item == null or (not order.free and not affordable(actor)):
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	var arm: Armament = item.article as Armament
	if arm != null:
		if order.target == null or not actor.hostile(order.target):
			return Outcome.refused(order)
		var raw: int = arm.damage(actor.character, item.tier) if actor.character != null else 0
		var hurled: Hit = Hit.upon(order.target, actor, raw, order.target.guard())
		hurled.deed = self
		made.blows.append(hurled)
	elif order.target != null:
		return Outcome.refused(order)
	else:
		_scatter(actor, item, order.area, made, battle)
	made.gains.append(Reward.spent(item))
	return made if not made.barren() else Outcome.refused(order)

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Spreads a thrown item over an area — a grenade's harm, or a potion at diluted strength.
func _scatter(actor: Entity, item: Item, there: BattleArea, made: Outcome, battle: Battle) -> void:
	var goods: General = item.article as General
	var brew: Consumable = item.article as Consumable
	var share: int = 1 if _undiluted(actor) else DILUTED
	for one: Entity in battle.formation.within(there):
		if goods != null and goods.harm > 0:
			made.blows.append(Hit.upon(one, actor, goods.harm, one.guard()))
		elif brew != null:
			var drink: Outcome = Use.sipping(actor, one, item, share)
			made.flows.append_array(drink.flows)
			made.effects.append_array(drink.effects)
	pass

# Whether a rule lets this actor throw a brew at full strength.
func _undiluted(actor: Entity) -> bool:
	for rule: Rule in actor.rules():
		if rule is Research and (rule as Research).full_throw:
			return true
	return false
