class_name Race
extends Resource

# Where a Character comes from (GAME.md, Races): two Passives of its own, whether it can die, and
# the colour of its people's stars (`tint`; one that `shines` is drawn with rays), which a
# Character's own star takes with a tint of the class they began as (Character.star_tint()). The
# colours are placeholders in the hues Roberto named.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const PASSIVES: int = 2

# -------------------------------------------------------------------------------------------------

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var immortal: bool = false
@export var card_art: Texture2D = null
@export var tint: Color = Color.WHITE
@export var shines: bool = false

# -------------------------------------------------------------------------------------------------

@export var passives: Array[Passive] = []
