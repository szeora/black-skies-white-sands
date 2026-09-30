class_name Vocation
extends Resource

# A Character's one Class (GAME.md, Classes): the base attributes it adds, the attribute that
# drives its archetypes' Actions, the passive it grants, the basic Attack a Character of it has
# when their outfit gives none, and three placeholder Actions (`stand_ins`, costing 1, 2 and 3
# Power) that stand in for a Character's own until CHARACTERS.md gives them theirs.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var tint: Color = Color(0.6, 0.6, 0.6)
@export var card_art: Texture2D = null
@export var modifiers: Attributes = null
@export var attribute: Attributes.Kind = Attributes.Kind.STRENGTH

# -------------------------------------------------------------------------------------------------

@export var passive: Passive = null
@export var attack: Action = null
@export var stand_ins: Array[Action] = []
