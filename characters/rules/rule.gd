class_name Rule
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""

# -------------------------------------------------------------------------------------------------

@export var hurt_scale: float = 1.0
@export var boost: Attributes = null
@export var advantage: Array[Skills.Kind] = []
@export var disadvantage: Array[Skills.Kind] = []

# -------------------------------------------------------------------------------------------------

@export var bonus: int = 0
@export var scale: float = 1.0
@export var keen: float = 0.0
@export var potency: int = 0
@export var mending: int = 0
@export var vigor: int = 0
@export var carry: int = 0
@export var foresight: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Whether a deed is the base Attack, which is what the flat bonuses and multipliers cover.
func fits(deed: Action) -> bool:
	return deed is Ability and (deed as Ability).basic

# =================================================================================================
# HOOKS
# =================================================================================================

# The rule's lean on one skill: +1 for advantage, -1 for disadvantage, 0 for neither.
func edge_for(_bearer: Entity, kind: Skills.Kind) -> int:
	var lean: int = 1 if advantage.has(kind) else 0
	if disadvantage.has(kind):
		lean -= 1
	return lean

# The rule's mark on a finished outcome; override to add to what an action already did.
func apply_rider(_bearer: Entity, _made: Outcome, _battle: Battle) -> void:
	pass

# Flat damage this adds to a fitting deed.
func bonus_for(_bearer: Entity, deed: Action, _target: Entity) -> int:
	return bonus if fits(deed) else 0

# The multiplier this puts on a fitting deed's damage.
func scale_for(_bearer: Entity, deed: Action) -> float:
	return scale if fits(deed) else 1.0

# Runs when the rule lands on someone; override to stock something on them.
func gained(_bearer: Entity) -> void:
	pass

# -------------------------------------------------------------------------------------------------

# Runs at the top of the bearer's turn; override to act then.
func on_turn_start(_bearer: Entity, _battle: Battle) -> Outcome:
	return null

# Runs when a blow deals the bearer damage; override to answer it.
func on_struck(_bearer: Entity, _blow: Hit, _battle: Battle) -> Outcome:
	return null

# Runs when the bearer's blow bites; override to act on it.
func on_hit_landed(_bearer: Entity, _blow: Hit, _battle: Battle) -> Outcome:
	return null

# Runs on the bearer's critical hit; override to act on it.
func on_critical(_bearer: Entity, _blow: Hit, _battle: Battle) -> Outcome:
	return null

# Runs when the bearer rolls a natural 20; override to act on it.
func on_check_won(_bearer: Entity, _check: SkillCheck, _battle: Battle) -> Outcome:
	return null

# Runs when one of the bearer's side goes down; override to act on it.
func on_ally_fell(_bearer: Entity, _fallen: Entity, _battle: Battle) -> Outcome:
	return null
