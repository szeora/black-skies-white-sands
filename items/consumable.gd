class_name Consumable
extends Article

# A potion gives Life back, and a tonic does something of its own: the Tonic of Rebirth
# respecs a Character.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var amount: int = 0
@export var rebirth: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Whether this can be taken: a potion that gives Life back, or the tonic.
func calm_use() -> bool:
	return rebirth or amount > 0

# =================================================================================================
# HOOKS
# =================================================================================================

# Potions and tonics group under consumables.
func category() -> String:
	return "Consumable"
