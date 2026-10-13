class_name Action
extends Resource

# What an entity can do on its turn (SOURCE.md, Actions): every one is paid in Power, which
# nothing refills on its own, and may be taken empowered for as much Essence as it costs Power
# (at least 1, `essence_cost()`): as an empowered form of its own (`empowered`), the Action it
# becomes, or else in the default way, half again as strong and laying a stack of one of its
# user's affinities (Order.boosted). Every action, from any source, goes through
# the same pipeline: orders() says what could be done, outcome() what it would do (read-only), and
# the runner alone applies it. How it is delivered (`delivery`: in melee, at range or in place)
# changes nothing it does, only how it is acted out: a melee action runs its user up to the target
# to strike, a ranged one looses something that flies there.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Target { FOE, FOES, ALLY, ALLIES, SELF }
enum Form { STRIKE, HEX, WARD, AID, CALL, SHIFT }
enum Pose { AUTO, STRIKE, CAST }
enum Delivery { AUTO, MELEE, RANGED, IN_PLACE }

# -------------------------------------------------------------------------------------------------

const EMPOWER_SCALE: float = 1.5
const FORMS: Array[String] = ["Strike", "Hex", "Ward", "Aid", "Call", "Shift"]

# -------------------------------------------------------------------------------------------------

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var target: Target = Target.FOE
@export var form: Form = Form.STRIKE
@export var cost: int = 1
@export var attribute: Attributes.Kind = Attributes.Kind.STRENGTH
@export var pose: Pose = Pose.AUTO
@export var delivery: Delivery = Delivery.AUTO
@export var empowered: Action = null

# =================================================================================================
# METHODS
# =================================================================================================

# Whether the actor can pay for this: its Power (which some may pay in Life or Essence,
# Entity.power_reach()), and the Essence an empowered order adds (which some may pay in Life,
# Entity.essence_reach()).
func affordable(actor: Entity, essence: int = 0) -> bool:
	return actor.power_reach() >= price(actor) and actor.essence_reach() >= essence

# What this fundamentally is (SOURCE.md, the six forms), which Traits find Actions by; what
# stands in for another Action (a repeat) takes that one's form.
func form_of(_actor: Entity) -> Form:
	return form

# Whether this aims at a whole side rather than at one unit.
func sweeping() -> bool:
	return target == Target.FOES or target == Target.ALLIES

# Whether this means harm to the side it is aimed at.
func hostile() -> bool:
	return target == Target.FOE or target == Target.FOES

# How this is delivered, which decides only how it is acted out: as authored, or by what it is —
# in place for what means no harm, in melee when Strength or Dexterity drives it, at range when
# Intellect or Psyche does. The order tells an Action that stands in for another (an item, a
# repeated action) which one.
func delivered(_order: Order = null) -> Delivery:
	if delivery != Delivery.AUTO:
		return delivery
	if not hostile():
		return Delivery.IN_PLACE
	return Delivery.MELEE if attribute in [Attributes.Kind.STRENGTH, Attributes.Kind.DEXTERITY] \
			else Delivery.RANGED

# What empowering this costs in Essence: as much as it costs in Power, and never less than 1.
func essence_cost() -> int:
	return maxi(cost, 1)

# Every order this could be given now, as itself or, when `empower` is asked, as its empowered
# form (its own, or itself in the default way): each such order names this as its base and
# carries the Essence it costs, and none is offered that the actor cannot pay that Essence for,
# that cannot be empowered at all, or aimed at an enemy no one may empower against (Null); and
# nothing at all for an Action the actor's Traits forbid them now (Entity.forbids()).
func orders(actor: Entity, battle: Battle, empower: bool = false) -> Array[Order]:
	var found: Array[Order] = []
	if actor.forbids(self):
		return found
	if not empower:
		return targets(actor, battle)
	if not empowerable() or not actor.may_empower() or actor.essence_reach() < essence_cost():
		return found
	var strong_form: Action = empowered if empowered != null else self
	for one: Order in strong_form.targets(actor, battle):
		if one.target == null or not actor.hostile(one.target) \
				or not one.target.empower_warded():
			found.append(one.empowered_from(self, essence_cost()))
	return found

# What the empowered form does, in plain words: its own form's rules, or the default form's.
func empowered_summary() -> String:
	if empowered != null:
		return empowered.summary()
	return tr("Half again as strong, and lays 1 stack of one of your affinities, at random, on "
			+ "each enemy it lands on.")

# Whom this is aimed at, in a few words for its card.
func aim_text() -> String:
	match target:
		Target.FOES:
			return tr("Every enemy")
		Target.ALLY:
			return tr("One ally")
		Target.ALLIES:
			return tr("Every ally")
		Target.SELF:
			return tr("Yourself")
	return tr("One enemy")

# The full result of an order: the action's own work, bent by what the actor carries and wears
# (Rule.shape_outcome()), the Essence an empowered order spends, and what the levels the actor
# wears take for acting: Spark burns them, Vampirism heals them a share of the damage they deal.
func outcome(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	var made: Outcome = resolve(order, battle)
	if not made.valid or actor == null:
		return made
	for one: Rule in actor.rules():
		one.shape_outcome(actor, made, battle)
	made.essence = 0 if order.free else order.essence
	if actor.spark_toll() > 0:
		made.flows.append(PoolChange.drain(actor, Vitals.Pool.LIFE, actor.spark_toll(),
				tr("Spark")))
	var dealt: int = 0
	for blow: Hit in made.blows:
		if actor.hostile(blow.target):
			dealt += blow.amount
	if actor.leech() > 0.0 and dealt > 0:
		made.flows.append(PoolChange.restore(actor, Vitals.Pool.LIFE,
				maxi(roundi(float(dealt) * actor.leech()), 1), tr("Vampirism")))
	return made

# =================================================================================================
# HOOKS
# =================================================================================================

# The Power this costs the actor.
func price(_actor: Entity) -> int:
	return maxi(cost, 0)

# Whether this may be taken empowered at all: every Action may; Defend and an Item may not.
func empowerable() -> bool:
	return true

# What this does, in plain words for its card; override to read it off the action's own data.
func summary() -> String:
	return blurb

# Every order this action could legally be given; override or it offers nothing.
func targets(_actor: Entity, _battle: Battle) -> Array[Order]:
	return []

# What this action would do, computed and not applied; override or it refuses.
func resolve(order: Order, _battle: Battle) -> Outcome:
	return Outcome.refused(order)

# What follows when one of this action's blows puts its target down, as a reaction of its own;
# override to give one.
func on_felled(_actor: Entity, _blow: Hit, _battle: Battle) -> Outcome:
	return null

# What having another action done in this one's name comes to, at this one's price: an item's
# effect when the item is used, an Action repeated. The other action is worked out free, at the
# same aim, and everything it does is taken as this one's own.
func lent(order: Order, action: Ability, battle: Battle) -> Outcome:
	var inner: Order = Order.everyone(order.actor, action) if action.sweeping() \
			else Order.on(order.actor, action, order.target)
	inner.free = true
	inner.boosted = order.boosted
	inner.scale = order.scale
	var done: Outcome = action.resolve(inner, battle)
	if not done.valid:
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(order.actor))
	made.blows = done.blows
	made.flows = done.flows
	made.doses = done.doses
	made.effects = done.effects
	made.changes = done.changes
	return made if not made.barren() else Outcome.refused(order)
