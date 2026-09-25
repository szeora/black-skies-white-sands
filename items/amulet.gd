class_name Amulet
extends Article

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var passive: Passive = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Amulets fill the amulet slot.
func slot() -> Article.Slot:
	return Article.Slot.AMULET

# The display category an item list groups this under.
func category() -> String:
	return "Amulet"
