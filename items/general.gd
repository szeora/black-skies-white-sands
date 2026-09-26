class_name General
extends Article

# Grenades and other simple goods: a grenade deals damage to every enemy and may leave an
# element behind, all of which is its effect (GAME.md, Inventory).

# =================================================================================================
# HOOKS
# =================================================================================================

# The display category an item list groups this under.
func category() -> String:
	return "General"
