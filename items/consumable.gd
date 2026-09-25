class_name Consumable
extends Article

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Brew { POTION, ELIXIR, TONIC }

const BREWS: Array[String] = ["Potion", "Elixir", "Tonic"]

# -------------------------------------------------------------------------------------------------

@export var brew: Brew = Brew.POTION
@export var restores: Vitals.Pool = Vitals.Pool.LIFE
@export var amount: int = 0
@export var boost: Attributes = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Potions, elixirs and tonics group under their brew.
func category() -> String:
	return BREWS[brew]
