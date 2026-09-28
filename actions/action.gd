class_name Action
extends Resource

# What an entity can do on the field (GAME.md, Actions, Spells and Defiances): an Action paid
# with Energy, a Spell with Power, a Defiance with Essence. Every deed, from any source, goes
# through the same pipeline: targets() says what could be done, outcome() what it would do
# (read-only), and the runner alone applies it.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Kind { ACTION, SPELL, DEFIANCE }
enum Target { FOE, FOES, ALLY, ALLIES, SELF }

const KINDS: Array[String] = ["Action", "Spell", "Defiance"]
const POOLS: Array[Vitals.Pool] = [Vitals.Pool.ENERGY, Vitals.Pool.POWER, Vitals.Pool.ESSENCE]
const ENTANGLED: String = "Entangled"

# -------------------------------------------------------------------------------------------------

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var kind: Kind = Kind.ACTION
@export var target: Target = Target.FOE
@export var cost: int = 1
@export var attribute: Attributes.Kind = Attributes.Kind.STRENGTH
@export var ends_turn: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# The pool this is paid from: Energy for an Action, Power for a Spell, Essence for a Defiance.
func pool() -> Vitals.Pool:
	return POOLS[kind]

# Whether the actor can pay for this out of the pool it costs.
func affordable(actor: Entity) -> bool:
	return actor.pool_left(pool()) >= price(actor)

# Whether this aims at a whole side rather than at one unit.
func sweeping() -> bool:
	return target == Target.FOES or target == Target.ALLIES

# Whether this means harm to the side it is aimed at.
func hostile() -> bool:
	return target == Target.FOE or target == Target.FOES

# Whom this is aimed at, in a few words for its card.
func aim_text() -> String:
	match target:
		Target.FOES:
			return "Every enemy"
		Target.ALLY:
			return "One ally"
		Target.ALLIES:
			return "Every ally"
		Target.SELF:
			return "Yourself"
	return "One enemy"

# The full result of an order: the deed's own work and the actor's riders, with what the actor's
# elements take for it: Fire burns them for acting, and Bramble denies the deed outright,
# spending a stack instead.
func outcome(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if actor != null and not order.readying and actor.stack(&"bramble") > 0:
		return _entangled(order)
	var made: Outcome = resolve(order, battle)
	if not made.valid or actor == null or order.readying:
		return made
	for one: Rule in actor.rules():
		one.apply_rider(actor, made, battle)
	var fire: int = actor.stack(&"fire")
	if fire > 0:
		var burn: PoolChange = PoolChange.drain(actor, Vitals.Pool.LIFE, fire,
				Element.named(&"fire"))
		burn.attribute = Element.of(&"fire").attribute
		made.flows.append(burn)
	return made

# =================================================================================================
# HOOKS
# =================================================================================================

# What this costs the actor: the authored cost, less what Water takes off a Spell.
func price(actor: Entity) -> int:
	var sum: int = cost
	if kind == Kind.SPELL:
		sum -= actor.stack(&"water")
	return maxi(sum, 0)

# How much harm this threatens, for the AI to weigh; override on anything that deals damage.
func power() -> int:
	return 0

# What this does, in plain words for its card; override to read it off the deed's own data.
func summary() -> String:
	return blurb

# Every order this action could legally be given; override or it offers nothing.
func targets(_actor: Entity, _battle: Battle) -> Array[Order]:
	return []

# What this action would do, computed and not applied; override or it refuses.
func resolve(order: Order, _battle: Battle) -> Outcome:
	return Outcome.refused(order)

# The options this action offers before it is aimed, such as which item to use.
func choices(_actor: Entity) -> Array[StringName]:
	return []

# Whether this held Defiance may answer a pending outcome; override on a Defiance.
func answers(_reactor: Entity, _pending: Outcome, _battle: Battle) -> bool:
	return false

# What this Defiance does when it answers a pending outcome; override on a Defiance.
func respond(_reactor: Entity, pending: Outcome, _battle: Battle) -> Outcome:
	return Outcome.refused(pending.order)

# =================================================================================================
# OPERATIONS
# =================================================================================================

# A deed denied by Bramble: it is paid for and does nothing, and one stack is spent.
func _entangled(order: Order) -> Outcome:
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(order.actor))
	made.entangled = true
	made.doses.append(ElementChange.of(order.actor, &"bramble", -1, null, ENTANGLED))
	return made
