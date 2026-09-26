class_name Vocation
extends Resource

# A Character's one Class (GAME.md, Classes): the base attributes it adds, the attribute that
# drives its archetypes' abilities and the difficulty of what they force on others, the passive
# it grants, and the base Attack a Character of it has when their outfit gives none.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var tint: Color = Color(0.6, 0.6, 0.6)
@export var modifiers: Attributes = null
@export var attribute: Attributes.Kind = Attributes.Kind.STRENGTH

# -------------------------------------------------------------------------------------------------

@export var passive: Passive = null
@export var attack: Action = null
