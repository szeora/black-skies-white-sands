class_name ReactionOffer
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

var reactor: Entity = null
var deed: Action = null

# =================================================================================================
# METHODS
# =================================================================================================

# One offer of a reaction to a unit, for the runner to ask about.
static func of(who: Entity, what: Action) -> ReactionOffer:
	var made: ReactionOffer = ReactionOffer.new()
	made.reactor = who
	made.deed = what
	return made

# -------------------------------------------------------------------------------------------------

# The offer as the prompt reads it: who, what, and what it costs.
func line() -> String:
	return "%s: %s?  %d %s" % [reactor.title(), deed.display_name, deed.price(reactor),
			"power" if deed.spell else "energy"]
