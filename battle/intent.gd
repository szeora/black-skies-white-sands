class_name Intent
extends RefCounted

# What a unit has said it will do on its next turn: one deed at one unit, or at a whole area,
# with the outcome it foresaw, which its allies plan around (Tactics.worth()).
# Every foe declares one when its turn ends (Tactics.declare()), it shows over the foe, on the
# court and on the mini-map, and the foe holds to it when its turn comes (Tactics.plan()): an
# area strike lands on whoever still stands there, and a unit it named is chased if it can be.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var actor: Entity = null
var deed: Action = null
var target: Entity = null
var area: BattleArea = null
var forecast: int = 0
var outcome: Outcome = null

# =================================================================================================
# METHODS
# =================================================================================================

# The intent to do again what an outcome does: its deed, at its unit or at its area.
static func of(made: Outcome) -> Intent:
	var said: Intent = Intent.new()
	said.actor = made.order.actor
	said.deed = made.order.action
	said.target = made.order.target
	said.area = made.order.area if made.order.target == null else null
	said.forecast = roundi(made.expected())
	said.outcome = made
	return said

# The order that carries this intent out, from wherever the actor now stands.
func order() -> Order:
	return Order.on(actor, deed, target) if target != null else Order.at(actor, deed, area)

# Whether this still means anything: the unit it named is standing, or it aims at an area.
func standing() -> bool:
	return area != null or (target != null and target.alive())

# Whether this means harm: an offensive deed, which the party is warned of in red.
func harmful() -> bool:
	return deed is OffensiveAction

# Whether a unit would be caught by this if it landed now.
func aims_at(unit: Entity) -> bool:
	return target == unit or (area != null and unit.area == area)

# The words over the actor's head: the deed and whom or where, with how hard it will land when
# the party can see that far.
func label(numbers: bool) -> String:
	var aim: String = target.title() if target != null \
			else area.display_name if area != null else ""
	var told: String = "%s > %s" % [deed.display_name, aim] if not aim.is_empty() \
			else deed.display_name
	if numbers and forecast > 0:
		told += "  (%d)" % forecast
	return told
