class_name Use
extends Action

# Using an item from the party's shared bag in battle, which any character may do (GAME.md,
# Inventory). Which item rides on the order's option (the article's path), so the Item menu
# lists the bag by name. A potion or elixir is taken by one ally; a grenade or a mystic item
# does what its own effect does, aimed as that effect aims.

# =================================================================================================
# METHODS
# =================================================================================================

# The party's bag, which only the party may reach into.
static func bag_for(actor: Entity) -> Inventory:
	if actor.battle == null or actor.team != Entity.Team.ALLY:
		return null
	return actor.battle.inventory

# Every item in the bag that does something in a fight.
static func stocked(actor: Entity) -> Array[Item]:
	var found: Array[Item] = []
	var kept: Inventory = Use.bag_for(actor)
	if kept == null:
		return found
	for one: Item in kept.items:
		if one.article.fights():
			found.append(one)
	return found

# The stocked item the chosen option names, or the first one.
static func picked(actor: Entity, option: StringName) -> Item:
	var roll: Array[Item] = Use.stocked(actor)
	for one: Item in roll:
		if StringName(one.article.resource_path) == option:
			return one
	return roll.front() if not roll.is_empty() else null

# The effect an item has in battle when it carries one of its own, or null for a drink.
static func effect_of(item: Item) -> Ability:
	return item.article.effect if item != null and item.article.effect != null else null

# =================================================================================================
# HOOKS
# =================================================================================================

# How the item is delivered: as its own effect is (a grenade is thrown), in place for a drink.
func delivered(order: Order = null) -> Delivery:
	var item: Item = Use.picked(order.actor, order.option) if order != null else null
	var effect: Ability = Use.effect_of(item)
	return effect.delivered() if effect != null else Delivery.IN_PLACE

# One option per distinct usable article in the bag.
func choices(actor: Entity) -> Array[StringName]:
	var found: Array[StringName] = []
	for one: Item in Use.stocked(actor):
		var key: StringName = StringName(one.article.resource_path)
		if not found.has(key):
			found.append(key)
	return found

# Every order the item on offer can be given: a drink for any ally, an effect as it aims.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	return targets_for(actor, battle, &"")

# The orders one particular item can be given.
func targets_for(actor: Entity, battle: Battle, option: StringName) -> Array[Order]:
	var found: Array[Order] = []
	var item: Item = Use.picked(actor, option)
	if item == null or not affordable(actor):
		return found
	var effect: Ability = Use.effect_of(item)
	if effect != null:
		for order: Order in effect.targets(actor, battle):
			var made: Order = order.with_option(StringName(item.article.resource_path))
			made.action = self
			found.append(made)
		return found
	for one: Entity in battle.units():
		if not actor.hostile(one):
			found.append(Order.on(actor, self, one).with_option(
					StringName(item.article.resource_path)))
	return found

# What using the item does, spending it: a drink's pool and boost on one ally, or the item's
# own effect, free of its own price since the item is what pays.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	var item: Item = Use.picked(actor, order.option)
	if item == null or (not order.free and not affordable(actor)):
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	var effect: Ability = Use.effect_of(item)
	if effect != null:
		var inner: Order = Order.everyone(actor, effect) if effect.sweeping() \
				else Order.on(actor, effect, order.target)
		inner.free = true
		var done: Outcome = effect.resolve(inner, battle)
		if not done.valid:
			return Outcome.refused(order)
		made.blows = done.blows
		made.flows = done.flows
		made.doses = done.doses
		made.effects = done.effects
	else:
		var brew: Consumable = item.article as Consumable
		if order.target == null or actor.hostile(order.target) or brew == null:
			return Outcome.refused(order)
		if brew.amount > 0:
			made.flows.append(PoolChange.restore(order.target, brew.restores,
					brew.amount * item.tier))
		if brew.boost != null:
			made.effects.append(ConditionChange.upon(order.target, brew.lift()))
	if made.barren():
		return Outcome.refused(order)
	made.gains.append(Reward.spent(item))
	return made
