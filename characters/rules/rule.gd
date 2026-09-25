class_name Rule
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var unarmored: bool = false
@export var while_hidden: bool = false
@export var mounted: bool = false

# -------------------------------------------------------------------------------------------------

@export var guard: int = 0
@export var guard_scale: float = 1.0
@export var hurt_scale: float = 1.0
@export var exposed: float = 0.0
@export var vulnerable: int = 0
@export var boost: Attributes = null
@export var advantage: Array[Skills.Kind] = []
@export var disadvantage: Array[Skills.Kind] = []
@export var bewildered: bool = false
@export var calm: bool = false

# -------------------------------------------------------------------------------------------------

@export var stride_free: bool = false
@export var stride_tax: int = 0
@export var rooted: bool = false
@export var unimpeded: bool = false
@export var impaired: bool = false
@export var armed: bool = false
@export var discount: int = 0
@export var carry: int = 0
@export var bonus: int = 0
@export var scale: float = 1.0
@export var heavy_only: bool = false
@export var reach_all: bool = false
@export var sure_crit: bool = false

# -------------------------------------------------------------------------------------------------

@export var deflect: bool = false
@export var dodge: bool = false
@export var thorns: int = 0
@export var immune: bool = false
@export var hallowed: bool = false
@export var undying: bool = false
@export var steadfast: bool = false
@export var taunt: bool = false
@export var hidden: bool = false
@export var fleeting: bool = false
@export var foresight: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Whether this rule is live right now, by armor, mount and hiding.
func applies(bearer: Entity) -> bool:
	if unarmored and bearer.character != null and bearer.character.armor != null:
		return false
	elif mounted and bearer.unhorsed():
		return false
	return not while_hidden or bearer.hidden()

# Whether a deed is the kind of attack this rule's flat bonuses cover.
func fits(deed: Action) -> bool:
	if not deed is Attack:
		return false
	return not heavy_only or (deed as Attack).heavy()

# =================================================================================================
# HOOKS
# =================================================================================================

# The rule's lean on one skill: +1 for advantage, -1 for disadvantage, 0 for neither.
func edge_for(_bearer: Entity, kind: Skills.Kind) -> int:
	var lean: int = 1 if advantage.has(kind) else 0
	if bewildered or disadvantage.has(kind):
		lean -= 1
	return lean

# The options this rule adds before a deed is aimed; override to offer any.
func options(_bearer: Entity, _deed: Action) -> Array[StringName]:
	return []

# The rule's mark on a finished outcome; override to add to what an action already did.
func apply_rider(_bearer: Entity, _made: Outcome, _battle: Battle) -> void:
	pass

# Flat damage this adds to a fitting deed.
func bonus_for(_bearer: Entity, deed: Action, _target: Entity) -> int:
	return bonus if fits(deed) else 0

# The multiplier this puts on a fitting deed's damage.
func scale_for(_bearer: Entity, deed: Action) -> float:
	return scale if fits(deed) else 1.0

# What this takes off a fitting deed's price.
func discount_for(_bearer: Entity, deed: Action) -> int:
	return discount if fits(deed) else 0

# Whether this lets the bearer move without paying; override to make it conditional.
func strides_free(_bearer: Entity) -> bool:
	return stride_free

# A check this attaches to a blow, such as a save against poison; override to add one.
func rider(_bearer: Entity, _target: Entity, _deed: Action) -> CheckGate:
	return null

# Whether this bats a ranged attack aside, which costs Power to do.
func deflects(bearer: Entity, deed: Action) -> bool:
	return deflect and deed is Attack and deed.reach == Action.Reach.RANGED and bearer.power > 0

# Whether this could keep the bearer standing at one Life; override to say when.
func can_spare(_bearer: Entity) -> bool:
	return false

# Spends whatever the sparing costs; override alongside can_spare.
func spare(_bearer: Entity) -> void:
	pass

# Runs when the rule lands on someone; override to stock charges or set a shell.
func gained(_bearer: Entity) -> void:
	pass

# The condition that shatters when this rule is broken; override to name it.
func break_condition(_bearer: Entity) -> Condition:
	return null

# -------------------------------------------------------------------------------------------------

# Runs at the top of the bearer's turn; override to act then.
func on_turn_start(_bearer: Entity, _battle: Battle) -> Outcome:
	return null

# Answers a blow taken, returning thorns by default.
func on_struck(bearer: Entity, blow: Hit, _battle: Battle) -> Outcome:
	if thorns <= 0 or blow.reflex or blow.source == null or not blow.source.alive():
		return null
	var made: Outcome = Outcome.natural()
	var back: Hit = Hit.upon(blow.source, bearer, thorns, blow.source.guard())
	back.reflex = true
	made.blows.append(back)
	return made

# Runs when the bearer's blow bites; override to act on it.
func on_hit_landed(_bearer: Entity, _blow: Hit, _battle: Battle) -> Outcome:
	return null

# Runs on the bearer's critical; override to act on it.
func on_critical(_bearer: Entity, _blow: Hit, _battle: Battle) -> Outcome:
	return null

# Runs when the bearer wins a check; override to act on it.
func on_check_won(_bearer: Entity, _check: SkillCheck, _battle: Battle) -> Outcome:
	return null

# Runs when someone moves in the bearer's sight; override for an opportunity strike.
func on_move_seen(_bearer: Entity, _step: Step, _battle: Battle) -> Outcome:
	return null

# Runs when an ally goes down; override to act on it.
func on_ally_fell(_bearer: Entity, _fallen: Entity, _battle: Battle) -> Outcome:
	return null

# Runs when the bearer steps in front of an ally; override to act on it.
func on_protect(_bearer: Entity, _ally: Entity, _battle: Battle) -> Outcome:
	return null
