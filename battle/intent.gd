class_name Intent
extends RefCounted

# What a unit has said it will do on its next turn (GAME.md, Intents): one deed at one unit, at a
# whole side, or a Defiance to hold, with the outcome it foresaw, which its allies plan around.
# Every foe declares one when its turn ends (Tactics.declare()); it shows over the foe with a line
# to whoever it names, and the foe holds to it when its turn comes (Tactics.hold_to()).

# =================================================================================================
# ELEMENTS
# =================================================================================================

var actor: Entity = null
var deed: Action = null
var target: Entity = null
var forecast: int = 0
var outcome: Outcome = null

# =================================================================================================
# METHODS
# =================================================================================================

# The intent to do again what an outcome does: its deed, at its unit or its side.
static func of(made: Outcome) -> Intent:
	var said: Intent = Intent.new()
	said.actor = made.order.actor
	said.deed = made.order.action
	said.target = made.order.target if not made.order.readying else null
	said.forecast = roundi(made.expected())
	said.outcome = made
	return said

# The order that carries this intent out.
func order() -> Order:
	if deed.kind == Action.Kind.DEFIANCE:
		return Order.hold(actor, deed)
	elif target != null:
		return Order.on(actor, deed, target)
	return Order.everyone(actor, deed)

# Whether this still means anything: the unit it named is standing, or it names none.
func standing() -> bool:
	return target == null or target.alive()

# Whether this means harm, which the party is warned of in red.
func harmful() -> bool:
	return deed.hostile()

# Whether a unit would be caught by this if it landed now.
func aims_at(unit: Entity) -> bool:
	if target != null:
		return target == unit
	return deed.target == Action.Target.FOES and actor.hostile(unit)

# The words over the actor's head: the deed and whom it names, with how hard it will land when
# the party can see that far.
func label(numbers: bool) -> String:
	var aim: String = ""
	if deed.kind == Action.Kind.DEFIANCE:
		aim = tr("held")
	elif target != null:
		aim = target.title()
	elif deed.target == Action.Target.FOES:
		aim = tr("Everyone")
	var told: String = "%s > %s" % [deed.display_name, aim] if not aim.is_empty() \
			else deed.display_name
	if numbers and forecast > 0:
		told += "  (%d)" % forecast
	return told
