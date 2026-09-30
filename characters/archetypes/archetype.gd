class_name Archetype
extends Resource

# One of a Class's six callings (GAME.md, Archetypes): an attribute bonus, an Action costing 2
# Power, and a passive. A Character starts with one of their Class's and takes any second one at
# level 5. Only the Oracle's passive, Foresight, is written yet.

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
@export var action: Action = null
