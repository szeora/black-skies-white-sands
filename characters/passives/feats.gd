class_name Feats
extends Passive

# =================================================================================================
# ELEMENTS
# =================================================================================================

const FEATS: Array[StringName] = [&"bolster", &"dash", &"repel", &"block", &"impair",
		&"dismount"]
const BOLSTER: int = 2

# -------------------------------------------------------------------------------------------------

@export var hold: Condition = null
@export var trap: Condition = null
@export var unhorse: Condition = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Offers the six feats on any attack.
func options(_bearer: Entity, deed: Action) -> Array[StringName]:
	return FEATS.duplicate() if deed is Attack else []

# Attaches the chosen feat to each blow that landed, behind a contest the target may win.
func apply_rider(bearer: Entity, made: Outcome, battle: Battle) -> void:
	var feat: StringName = made.order.option
	if not FEATS.has(feat) or not made.order.action is Attack:
		return
	var dashed: bool = false
	for blow: Hit in made.blows:
		if blow.missed or blow.reflex:
			continue
		if feat == &"dash" and dashed:
			continue
		var gate: CheckGate = CheckGate.winning([SkillCheck.contest(bearer,
				Skills.Kind.INSTINCT, blow.target, Skills.Kind.REFLEX)] as Array[SkillCheck])
		dashed = _feat(feat, bearer, blow.target, gate.then, battle) or dashed
		if not gate.then.barren():
			made.gates.append(gate)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# What one feat does, written into the gate's winning branch.
func _feat(feat: StringName, bearer: Entity, mark: Entity, then: Outcome, battle: Battle) -> bool:
	match feat:
		&"bolster":
			then.flows.append(PoolChange.drain(mark, Vitals.Pool.LIFE, BOLSTER))
		&"dash":
			var back: BattleArea = battle.formation.behind(bearer)
			if back != null:
				then.steps.append(Step.across(bearer, back))
				return true
		&"repel":
			var away: BattleArea = battle.formation.away(mark, bearer.area)
			if away != null:
				then.steps.append(Step.shove(mark, away))
		&"block":
			then.effects.append(ConditionChange.upon(mark, hold))
		&"impair":
			then.effects.append(ConditionChange.upon(mark, trap))
		&"dismount":
			if mark.mounted():
				then.effects.append(ConditionChange.upon(mark, unhorse))
	return false
