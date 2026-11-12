class_name Article
extends Resource

# Anything the party carries (GAME.md, Inventory). Only a ring is worn; everything else sits in
# the shared bag, and what it does in a fight, if anything, is its `effect`. What it does in a
# line (`blurb`) is what the bag's list shows; its `picture` and its `lore`, a longer piece of its
# story, are shown only in the Inventory's panel.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Slot { NONE, RING, WEAPON }

# -------------------------------------------------------------------------------------------------

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var picture: Texture2D = null
@export_multiline var lore: String = ""
@export var value: int = 0
@export var effect: Ability = null

# =================================================================================================
# METHODS
# =================================================================================================

# Whether many of these share one inventory entry, which only unworn things do.
func stacks() -> bool:
	return slot() == Slot.NONE

# =================================================================================================
# HOOKS
# =================================================================================================

# Which slot this is worn in; NONE means it is not worn.
func slot() -> Slot:
	return Slot.NONE

# The display category an item list groups this under.
func category() -> String:
	return "Article"

# Whether this does something when used in battle.
func fights() -> bool:
	return effect != null
