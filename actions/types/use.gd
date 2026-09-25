class_name Use
extends Action

# =================================================================================================
# METHODS
# =================================================================================================

# The party's bag, which only allies in a battle may reach into.
static func bag_for(actor: Entity) -> Inventory:
	if actor.battle == null or actor.team != Entity.Team.ALLY:
		return null
	return actor.battle.inventory

# Every potion and elixir in the bag; tonics are for outside the fight.
static func stocked(actor: Entity) -> Array[Item]:
	var found: Array[Item] = []
	var kept: Inventory = Use.bag_for(actor)
	if kept == null:
		return found
	for one: Item in kept.items:
		var brew: Consumable = one.article as Consumable
		if brew != null and brew.brew != Consumable.Brew.TONIC:
			found.append(one)
	return found

# The stocked item the chosen option names, or the first one.
static func picked(actor: Entity, option: StringName) -> Item:
	var roll: Array[Item] = Use.stocked(actor)
	for one: Item in roll:
		if StringName(one.article.resource_path) == option:
			return one
	return roll.front() if not roll.is_empty() else null

# The item's tier as this actor brews it, raised by their rules.
static func tier_of(actor: Entity, item: Item) -> int:
	var tier: int = item.tier
	for rule: Rule in actor.rules():
		if rule is Research:
			tier += (rule as Research).tier_bonus
	return tier

# What drinking one item does: what it restores, and the boost it grants while it lasts.
static func sipping(actor: Entity, mark: Entity, item: Item, share: int) -> Outcome:
	var brew: Consumable = item.article as Consumable
	var made: Outcome = Outcome.natural()
	var tier: int = Use.tier_of(actor, item)
	if brew.amount > 0:
		made.flows.append(PoolChange.restore(mark, brew.restores, brew.amount * tier / share))
	if brew.boost != null:
		var lift: Condition = Condition.new()
		lift.display_name = brew.display_name
		lift.blurb = brew.blurb
		lift.bane = false
		lift.turns = 0
		lift.boost = brew.boost
		made.effects.append(ConditionChange.upon(mark, lift))
	return made

# =================================================================================================
# HOOKS
# =================================================================================================

# One option per distinct drinkable article in the bag.
func choices(actor: Entity) -> Array[StringName]:
	var found: Array[StringName] = []
	for one: Item in Use.stocked(actor):
		var key: StringName = StringName(one.article.resource_path)
		if not found.has(key):
			found.append(key)
	return found

# Every ally in reach.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not affordable(actor) or Use.stocked(actor).is_empty():
		return found
	for one: Entity in battle.units():
		if not actor.hostile(one) and battle.formation.reaches(actor, reach, one.area):
			found.append(Order.on(actor, self, one))
	return found

# Drinks the item on an ally in reach and spends it.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	var mark: Entity = order.target
	var item: Item = Use.picked(actor, order.option)
	if mark == null or item == null or actor.hostile(mark):
		return Outcome.refused(order)
	elif not order.free and not affordable(actor):
		return Outcome.refused(order)
	elif not battle.formation.reaches(actor, reach, mark.area):
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	var drink: Outcome = Use.sipping(actor, mark, item, 1)
	made.flows = drink.flows
	made.effects = drink.effects
	made.gains.append(Reward.spent(item))
	return made if not made.flows.is_empty() or not made.effects.is_empty() \
			else Outcome.refused(order)
