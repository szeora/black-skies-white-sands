class_name Stealth
extends Passive

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var veil: Condition = null
@export var skill: Skills.Kind = Skills.Kind.FINESSE
@export var against: Skills.Kind = Skills.Kind.PERCEPTION

# =================================================================================================
# METHODS
# =================================================================================================

# Everyone hostile who could reach the actor with something that hurts.
static func watchers(actor: Entity, battle: Battle) -> Array[Entity]:
	var found: Array[Entity] = []
	for other: Entity in battle.units():
		if not actor.hostile(other):
			continue
		for deed: Action in other.deeds():
			if deed.power() > 0 and battle.formation.reachable(other, deed.reach).has(actor.area):
				found.append(other)
				break
	return found

# Whether the bearer stands off the front rank, which is where hiding is possible.
func sheltered(bearer: Entity) -> bool:
	return bearer.area != null and bearer.area.row != BattleArea.Row.VAN

# =================================================================================================
# HOOKS
# =================================================================================================

# Slips into hiding if the bearer out-rolls everyone who could reach them.
func on_turn_start(bearer: Entity, battle: Battle) -> Outcome:
	if veil == null or bearer.wears(veil) or not sheltered(bearer):
		return null
	var contests: Array[SkillCheck] = []
	for other: Entity in Stealth.watchers(bearer, battle):
		contests.append(SkillCheck.contest(bearer, skill, other, against))
	var made: Outcome = Outcome.natural()
	var gate: CheckGate = CheckGate.winning(contests)
	gate.then.effects.append(ConditionChange.upon(bearer, veil))
	made.gates.append(gate)
	return made
