class_name Vocation
extends Resource

# A Character's one Class (GAME.md, Classes): the base attributes it adds, the two Skills it
# gives, and three placeholder Actions (`stand_ins`, costing 1, 2 and 3 Power) that stand in for
# a Character's own until CHARACTERS.md gives them theirs.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SKILLS: int = 2

# -------------------------------------------------------------------------------------------------

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var tint: Color = Color(0.6, 0.6, 0.6)
@export var card_art: Texture2D = null
@export var modifiers: Attributes = null

# -------------------------------------------------------------------------------------------------

@export var skills: Array[Action] = []
@export var stand_ins: Array[Action] = []
