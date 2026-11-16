class_name Weapon
extends Article

# What the leader fights with (Roberto, November 2026: a sword, not fists), the one piece of
# gear besides rings, and the leader's alone. It is held in the right hand (`model`, at a
# `size` and a `turn` in degrees that set it in the fist), and it is what makes the Base Attack
# a sword's: with one wielded the swings play their own clips and land with all their damage
# times its `might`, reaching `reach` further; with none the leader punches. A placeholder
# model and placeholder numbers.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var model: PackedScene = null
@export var size: float = 1.0
@export var turn: Vector3 = Vector3.ZERO
@export var might: float = 1.0
@export var reach: float = 0.5

# =================================================================================================
# HOOKS
# =================================================================================================

# A weapon is wielded in the hand.
func slot() -> Slot:
	return Slot.WEAPON

# The display category an item list groups this under: the Inventory's Swords pocket (Roberto,
# November 2026), every weapon being a sword today.
func category() -> String:
	return "Sword"
