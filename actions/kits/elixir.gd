class_name Elixir
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

const TIER_STEP: int = 3

# -------------------------------------------------------------------------------------------------

@export var brew: Article = null

# =================================================================================================
# METHODS
# =================================================================================================

# The tier the actor brews at, rising one step every few levels.
func tier(actor: Entity) -> int:
	var level: int = actor.character.level if actor.character != null else 1
	return 1 + (level - 1) / TIER_STEP

# =================================================================================================
# HOOKS
# =================================================================================================

# Aimed at the actor, so long as there is a brew to make.
func targets(actor: Entity, _battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if affordable(actor) and brew != null:
		found.append(Order.on(actor, self, actor))
	return found

# Brews one flask at the actor's tier, straight into the bag.
func resolve(order: Order, _battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if brew == null or order.target != actor or (not order.free and not affordable(actor)):
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	made.gains.append(Reward.of_item(Item.of(brew, tier(actor))))
	return made
