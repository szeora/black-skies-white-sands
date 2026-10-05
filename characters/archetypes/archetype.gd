class_name Archetype
extends Resource

# One of a Class's six callings (GAME.md, Archetypes): an attribute bonus, one Passive and one
# Skill. A Character starts with one, of their Class's or of another's (Idris is a Rogue and a
# Bard, a Cleric's calling), and takes any second one at level 5.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var vocation: Vocation = null
@export var card_art: Texture2D = null
@export var bonus: Attributes = null

# -------------------------------------------------------------------------------------------------

@export var passive: Passive = null
@export var skill: Action = null
