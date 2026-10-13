class_name Rule
extends Resource

# The one interface behind everything that bends a fight without being an Action: a Passive a
# Character carries (their Identity's, their Traits', their rings') and a Condition a unit wears.
# What both have in common lives here — a name and its words, how much harder blows land on the
# bearer, what it adds to their attributes — and the moments a rule may answer, each by handing
# back an Outcome, which the runner queues as a reaction (and a reaction never earns a follow-up):
# a blow struck on the bearer, an enemy the bearer put down, anyone falling, a critical hit the
# bearer landed, an Action the bearer took, stacks laid on the bearer, the bearer's turn opening
# and closing, the fight opening and a round closing. One moment changes rather than answers:
# `shape_outcome()`, where a rule of the actor's bends what their own Action would do before
# anything sees it, so the menu, the planner and the runner all read the bent outcome.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""

# -------------------------------------------------------------------------------------------------

@export var hurt_scale: float = 1.0
@export var boost: Attributes = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Runs when a blow deals the bearer damage; override to answer it.
func on_struck(_bearer: Entity, _blow: Hit, _battle: Battle) -> Outcome:
	return null

# Runs when a blow of the bearer's puts an enemy down; override to answer it.
func on_vanquish(_bearer: Entity, _blow: Hit, _battle: Battle) -> Outcome:
	return null

# Runs when anyone on the field falls, while the bearer stands; override to answer it.
func on_felled(_bearer: Entity, _fallen: Entity, _battle: Battle) -> Outcome:
	return null

# Runs when a blow of the bearer's lands as a critical hit; override to answer it.
func on_critical(_bearer: Entity, _blow: Hit, _battle: Battle) -> Outcome:
	return null

# Runs once an Action the bearer gave has landed; override to answer it.
func on_acted(_bearer: Entity, _done: Outcome, _battle: Battle) -> Outcome:
	return null

# Runs when stacks of an element are laid on the bearer; override to answer it.
func on_dosed(_bearer: Entity, _dose: ElementChange, _battle: Battle) -> Outcome:
	return null

# Runs as the bearer's turn opens, after its upkeep; override to answer it.
func on_turn_opened(_bearer: Entity, _battle: Battle) -> Outcome:
	return null

# Runs as the bearer's turn closes; override to answer it.
func on_turn_closed(_bearer: Entity, _battle: Battle) -> Outcome:
	return null

# Runs once, as the fight's first round opens; override to answer it.
func on_fight_opened(_bearer: Entity, _battle: Battle) -> Outcome:
	return null

# Runs as each round closes; override to answer it.
func on_round_closed(_bearer: Entity, _battle: Battle) -> Outcome:
	return null

# The stacks the bearer's Strikes also lay on each enemy they land on (Pale Vow, Static);
# override to give some.
func strike_doses(_bearer: Entity) -> Array[ElementDose]:
	return []

# Bends what one of the bearer's own Actions would do, in place, before the menu, the planner or
# the runner reads it; override to change it. It must only read the field, never change it.
func shape_outcome(_bearer: Entity, _made: Outcome, _battle: Battle) -> void:
	pass
