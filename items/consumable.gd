class_name Consumable
extends Article

# A potion heals a fundamental, an elixir raises an attribute for the rest of a battle, and a
# tonic does something of its own, out of battle as well — the Tonic of Rebirth respecs a
# Character (GAME.md, Inventory).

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
@export var rebirth: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# The Condition an elixir leaves while it lasts, which is the rest of the battle.
func lift() -> Condition:
	var made: Condition = Condition.new()
	made.display_name = display_name
	made.blurb = blurb
	made.bane = false
	made.turns = 0
	made.boost = boost
	return made

# Whether this can be taken outside a fight: a potion, or a tonic.
func calm_use() -> bool:
	return rebirth or (brew == Brew.POTION and amount > 0)

# =================================================================================================
# HOOKS
# =================================================================================================

# Potions, elixirs and tonics group under consumables.
func category() -> String:
	return "Consumable"

# Whether this does anything in a fight: a potion, an elixir, or a tonic with its own effect.
func fights() -> bool:
	return effect != null or (not rebirth and (amount > 0 or boost != null))
