class_name Archetype
extends Resource

# One of a Class's six callings (GAME.md, Archetypes): an attribute bonus, and an Action, a Spell
# and a Defiance costing 2 of their pools. A Character starts with one of their Class's and takes
# any second one at level 5. Only the Oracle carries a passive, Foresight.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var vocation: Vocation = null
@export var bonus: Attributes = null

# -------------------------------------------------------------------------------------------------

@export var passive: Passive = null
@export var action: Action = null
@export var spell: Action = null
@export var defiance: Action = null
