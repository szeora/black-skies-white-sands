class_name PhaseAmbush
extends State

# The opening strike of whoever caught the other unaware (GAME.md, Encounters): every unit of the
# ambushing side uses a one-Energy strike on a random enemy, free, one after another.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var after_ambush: State = null

var _strikers: Array[Entity] = []

# =================================================================================================
# HOOKS
# =================================================================================================

# Lines up the ambushing side, or nobody when no one was caught unaware.
func enter() -> void:
	var battle: Battle = actor as Battle
	_strikers.clear()
	if battle.ambush == BattleRequest.Ambush.NONE:
		return
	var side: Entity.Team = Entity.Team.ALLY if battle.ambush == BattleRequest.Ambush.PARTY \
			else Entity.Team.FOE
	_strikers = battle.side(side)
	battle.hud.tell("Ambush!")
	battle.hud.announce("Ambush!")
	pass

# Pushes the next strike each time the last has played out, then opens the first round.
func process(_delta: float) -> State:
	var battle: Battle = actor as Battle
	if battle.runner.busy():
		return next_state
	elif battle.verdict() >= 0 or _strikers.is_empty():
		return after_ambush
	var striker: Entity = _strikers.pop_front()
	var made: Outcome = battle.ambush_strike(striker)
	if made != null:
		battle.runner.push(made)
	return next_state
