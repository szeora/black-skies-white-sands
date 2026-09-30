class_name Race
extends Resource

# Where a Character comes from (GAME.md, Races): one Action of its own, costing 1 Power.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var immortal: bool = false
@export var card_art: Texture2D = null

# -------------------------------------------------------------------------------------------------

@export var action: Action = null
