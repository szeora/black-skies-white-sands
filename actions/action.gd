class_name Action
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Reach { MELEE, RANGED, SPELL, SELF, ALLY }
enum Suit { DEFENSE, OFFENSE, CONTROL, SUPPORT }

# -------------------------------------------------------------------------------------------------

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var cost: int = 2
@export var spell: bool = false
@export var reach: Reach = Reach.MELEE
@export var suit: Suit = Suit.OFFENSE
@export var ends_turn: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Whether the actor can pay for this, out of power for a spell or energy for anything else.
func affordable(actor: Entity) -> bool:
	return (actor.power if spell else actor.energy) >= price(actor)

# The full result of an order: the action's own work, the actor's riders, then hazard reactions.
func outcome(order: Order, battle: Battle) -> Outcome:
	var made: Outcome = resolve(order, battle)
	if made.valid and order.actor != null:
		for one: Rule in order.actor.rules():
			one.apply_rider(order.actor, made, battle)
	HazardReactions.brew(made, battle)
	return made

# =================================================================================================
# HOOKS
# =================================================================================================

# What this costs the actor after their discounts; override to price it another way.
func price(actor: Entity) -> int:
	return maxi(cost - actor.discount(self), 0)

# How much harm this threatens, for the AI to weigh; override on anything that deals damage.
func power() -> int:
	return 0

# Every order this action could legally be given; override or it offers nothing.
func targets(_actor: Entity, _battle: Battle) -> Array[Order]:
	return []

# What this action would do, computed and not applied; override or it refuses.
func resolve(order: Order, _battle: Battle) -> Outcome:
	return Outcome.refused(order)

# The options this action offers before it is aimed, such as a Warrior's feats.
func choices(_actor: Entity) -> Array[StringName]:
	return []

# Whether this action may interrupt a pending outcome; override on a reaction.
func answers(_reactor: Entity, _pending: Outcome, _battle: Battle) -> bool:
	return false

# How this action changes the outcome it interrupted; override on a reaction.
func respond(_reactor: Entity, pending: Outcome, _battle: Battle) -> Outcome:
	return pending

# What a delayed copy of this action does when its turn comes; override on a delayed action.
func echo(_actor: Entity, _echo: DelayedAction, _battle: Battle) -> Outcome:
	return null
