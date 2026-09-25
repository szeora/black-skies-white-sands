class_name EnvenomedState
extends Condition

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var poison: Condition = null
@export var resist: Skills.Kind = Skills.Kind.ENDURANCE
@export var measure: Attributes.Kind = Attributes.Kind.DEXTERITY

# =================================================================================================
# METHODS
# =================================================================================================

# Whether a blow bit deep enough to carry the poison through.
func dosed(hit: Hit) -> bool:
	if hit.missed:
		return false
	return hit.raw > hit.guard or (hit.chance >= 1.0 and hit.crit_amount() > 0)

# =================================================================================================
# HOOKS
# =================================================================================================

# Sets the charges outright rather than adding to them, so the dose does not stack.
func gained(bearer: Entity) -> void:
	if charges > 0 and not charge.is_empty():
		bearer.notes[charge] = charges
	pass

# The save against the poison, attached to any attack that bites and has a charge left.
func rider(bearer: Entity, target: Entity, deed: Action) -> CheckGate:
	if poison == null or not deed is Attack or bearer.charges(charge) <= 0:
		return null
	elif not dosed((deed as Attack).blow_on(bearer, target)):
		return null
	var test: SkillCheck = SkillCheck.test(target, resist, SkillCheck.difficulty_of(bearer, measure))
	var made: CheckGate = CheckGate.unless(test)
	made.then.effects.append(ConditionChange.upon(target, poison))
	return made

# Spends one dose when an attack bites.
func on_hit_landed(bearer: Entity, blow: Hit, _battle: Battle) -> Outcome:
	if blow.deed is Attack and dosed(blow):
		bearer.spend_charge(charge)
	return null
