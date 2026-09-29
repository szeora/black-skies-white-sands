class_name DefianceOffer
extends RefCounted

# A Defiance held ready by one unit that could answer the move about to be made (GAME.md,
# Defiances): put to the player as a prompt, or to the AI as a choice.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var defier: Entity = null
var deed: Action = null
var mover: Entity = null

# =================================================================================================
# METHODS
# =================================================================================================

# One offer of a held Defiance against a move.
static func of(who: Entity, what: Action, against: Entity) -> DefianceOffer:
	var made: DefianceOffer = DefianceOffer.new()
	made.defier = who
	made.deed = what
	made.mover = against
	return made

# -------------------------------------------------------------------------------------------------

# The offer as the prompt reads it: who may defy whom, with what, and what it costs.
func line() -> String:
	return tr("%s may defy %s with %s  (%d essence)") % [defier.title(), mover.title(),
			deed.display_name, deed.price(defier)]
