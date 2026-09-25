class_name Condition
extends Rule

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Keep { ALWAYS, ATTACKING, KILLING, UNHURT }
enum Placement { NONE, ENGAGED, SCREENED, FLANKED }

# -------------------------------------------------------------------------------------------------

@export var tint: Color = Color(1.0, 1.0, 1.0)
@export var turns: int = 1
@export var bane: bool = true
@export var keep: Keep = Keep.ALWAYS

# -------------------------------------------------------------------------------------------------

@export var burn: int = 0
@export var strain: int = 0
@export var sap: int = 0
@export var skips: bool = false
@export var turncoat: bool = false
@export var rebuff: int = 0
@export var charges: int = 0
@export var charge: StringName = &""
@export var curse: bool = false
@export var unhorses: bool = false

# -------------------------------------------------------------------------------------------------

@export var placement: Placement = Placement.NONE
@export var placement_share: float = 1.0

# =================================================================================================
# METHODS
# =================================================================================================

# Whether this never expires on its own.
func lasting() -> bool:
	return turns <= 0

# Whether this marks where the bearer stands, which the Formation alone puts on and takes off
# (Formation.refresh_placements()); its placement_share is how much of a blow it lets through.
func positional() -> bool:
	return placement != Placement.NONE

# =================================================================================================
# HOOKS
# =================================================================================================

# Stocks the charges this condition carries when it lands.
func gained(bearer: Entity) -> void:
	if charges > 0 and not charge.is_empty():
		bearer.notes[charge] = bearer.charges(charge) + charges
	pass
