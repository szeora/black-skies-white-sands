class_name PhaseEnemy
extends State

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var after_enemy: State = null
@export var after_end: State = null

var _pending: Outcome = null
var _offers: Array[ReactionOffer] = []

# =================================================================================================
# HOOKS
# =================================================================================================

# Holds for the enemy pause, so their turn is watchable.
func enter() -> void:
	var cycle: TurnCycle = machine as TurnCycle
	cycle.hold(cycle.enemy_pause)
	pass

# Drops the pending plan, clears the prompt and closes the turn.
func exit() -> void:
	_pending = null
	_offers.clear()
	(actor as Battle).hud.ask(null)
	(machine as TurnCycle).close_turn()
	pass

# The enemy's turn: plan, offer any reactions, then hand the plan to the runner. Any deed but a
# step spends what the unit declared, whether it was that deed or the declaration was dropped.
func process(_delta: float) -> State:
	var battle: Battle = actor as Battle
	var cycle: TurnCycle = machine as TurnCycle
	var unit: Entity = cycle.current
	if battle.runner.busy():
		return next_state
	elif battle.verdict() >= 0:
		return after_end
	elif _pending != null:
		return _settle(battle)
	elif unit == null or not unit.alive():
		return after_enemy
	elif cycle.resting():
		return next_state

	var plan: Outcome = unit.tactics().plan(unit, battle)
	if plan == null:
		unit.declared = null
		return after_enemy
	if not plan.order.action is Move:
		unit.declared = null
	_offers = battle.replies(plan)
	if _offers.is_empty():
		battle.runner.push(plan)
		return next_state
	_pending = plan
	_offer(battle)
	return next_state

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Asks the next reaction: the AI answers its own side, the player is prompted for theirs.
func _offer(battle: Battle) -> void:
	var offer: ReactionOffer = _offers.front()
	if offer.reactor.team == Entity.Team.FOE or offer.reactor.turncoat():
		var mind: Tactics = offer.reactor.tactics()
		battle.reply = 1 if mind.answer(offer.reactor, offer, _pending, battle) else 0
		return
	battle.ask(offer)
	pass

# Folds an answered reaction into the pending plan, and pushes it once the offers run out.
func _settle(battle: Battle) -> State:
	if battle.reply < 0:
		return next_state
	var offer: ReactionOffer = _offers.pop_front()
	if battle.reply == 1 and offer.deed.affordable(offer.reactor) \
			and offer.deed.answers(offer.reactor, _pending, battle):
		offer.reactor.spend(offer.deed.price(offer.reactor), offer.deed.spell)
		_pending = offer.deed.respond(offer.reactor, _pending, battle)
		_offers.clear()
	if not _offers.is_empty():
		_offer(battle)
		return next_state
	battle.runner.push(_pending)
	_pending = null
	return next_state
