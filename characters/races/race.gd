class_name Race
extends Resource

# Where a Character comes from (GAME.md, Races): two Passives of its own, and whether it can die.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const PASSIVES: int = 2

# -------------------------------------------------------------------------------------------------

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var immortal: bool = false
@export var card_art: Texture2D = null

# -------------------------------------------------------------------------------------------------

@export var passives: Array[Passive] = []
