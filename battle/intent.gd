class_name Intent
extends RefCounted

# What a unit has said it will do on its next turn (GAME.md, Intents): one action, plain or
# empowered, at one unit or at a whole side, with the outcome it foresaw, which its allies plan
# around. Every foe declares when its turn ends (Tactics.declare()); it shows over the foe, and
# the foe holds to it when its turn comes (Tactics.hold_to()).

# =================================================================================================
# ELEMENTS
# =================================================================================================

var actor: Entity = null
var action: Action = null
var base: Action = null
var essence: int = 0
var target: Entity = null
var forecast: int = 0
var outcome: Outcome = null
var share: float = 1.0
var averted_by: Entity = null

# =================================================================================================
# METHODS
# =================================================================================================

# The intent to do again what an outcome does: its action, plain or empowered, at its unit or side.
static func of(made: Outcome) -> Intent:
	var said: Intent = Intent.new()
	said.actor = made.order.actor
	said.action = made.order.action
	said.base = made.order.base
	said.essence = made.order.essence
	said.target = made.order.target
	said.forecast = roundi(made.expected())
	said.outcome = made
	return said

# The order that carries this intent out, at the share it was left at (Avert).
func order() -> Order:
	var made: Order = Order.on(actor, action, target) if target != null \
			else Order.everyone(actor, action)
	if base != null:
		made = made.empowered_from(base, essence)
	made.scale = share
	return made

# Strikes this out or halves it (Avert): it lands at the lower share, never empowered, and its
# user remembers who did it this round (Shatter Guard).
func avert(by: Entity, at: float) -> void:
	share = minf(share, at)
	averted_by = by
	if base != null:
		action = base
		base = null
		essence = 0
	actor.averted_by = by
	if by.battle != null:
		actor.set_counter(&"averted_round", by.battle.cycle.round_number)
	pass

# Whether this was struck out whole, and will not happen.
func struck_out() -> bool:
	return share <= 0.0

# Names another unit in place of the enemy this was aimed at, and works out again what it will
# do there, on the Power the actor's turn will open with, as it was declared (the actor's turn
# is opened without a word and put back); an intent on a whole side, on the actor's own side or on
# itself is left as it is.
func retarget(unit: Entity, battle: Battle) -> void:
	if target == null or unit == null or target == unit or not actor.hostile(target) \
			or not actor.hostile(unit) or not unit.alive():
		return
	target = unit
	var saved: EntityState = actor.state()
	var hushed: bool = actor.quiet
	actor.quiet = true
	actor.begin_turn()
	outcome = action.outcome(order(), battle)
	actor.restore(saved)
	actor.quiet = hushed
	forecast = roundi(outcome.expected())
	pass

# Whether this still means anything: the unit it named is standing, or it names none.
func standing() -> bool:
	return target == null or target.alive()

# Whether this means harm, which the party is warned of in red.
func harmful() -> bool:
	return action.hostile()

# Whether a unit would be caught by this if it landed now.
func aims_at(unit: Entity) -> bool:
	if target != null:
		return target == unit
	return action.target == Action.Target.FOES and actor.hostile(unit)

# The words over the actor's head: the action (empowered or not) and whom it names, with how hard
# it will land when the party can see that far.
func label(numbers: bool) -> String:
	var named: String = TranslationServer.translate((base if base != null else action).display_name)
	if base != null:
		named = TranslationServer.translate("%s, Empowered") % named
	var aim: String = ""
	if target != null and target != actor:
		aim = target.title()
	elif action.target == Action.Target.FOES:
		aim = TranslationServer.translate("Everyone")
	var told: String = "%s > %s" % [named, aim] if not aim.is_empty() else named
	if numbers and forecast > 0:
		told += "  (%d)" % forecast
	return told
