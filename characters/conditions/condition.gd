class_name Condition
extends Rule

# A state worn in a fight: from an Action for so many turns, or from a burst at a level (GAME.md,
# Elements), the stacks it burst. How it wears off is its `wear`: turns counted down at the top of
# the bearer's turns, a level lost at the end of each of them, gone when the bearer's next turn
# ends (Fracture), or gone the next time they act (Confluence). What it does is its rule's (a
# passive's numbers) and, for one worn at a level, each of the numbers below times that level.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Keep { ALWAYS, UNHURT }
enum Wear { TURNS, LEVEL, TURN_END, NEXT_ACTION }

# -------------------------------------------------------------------------------------------------

@export var tint: Color = Color(1.0, 1.0, 1.0)
@export var turns: int = 1
@export var bane: bool = true
@export var keep: Keep = Keep.ALWAYS
@export var skips: bool = false
@export var wear: Wear = Wear.TURNS

# -------------------------------------------------------------------------------------------------

@export var power_drain: int = 0
@export var cost_cut: int = 0
@export var burn_share: float = 0.0
@export var glow_share: float = 0.0
@export var guard_step: int = 0
@export var harm_step: float = 0.0
@export var leech_share: float = 0.0
@export var spark: int = 0
@export var sap: int = 0

# =================================================================================================
# METHODS
# =================================================================================================

# Whether this never expires on its own.
func lasting() -> bool:
	return wear == Wear.TURNS and turns <= 0

# Whether this is worn at a level rather than for so many turns.
func levelled() -> bool:
	return wear != Wear.TURNS
