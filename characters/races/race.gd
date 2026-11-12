class_name Race
extends Resource

# Where a Character comes from (SOURCE.md, Races): their story and culture, with no part in a
# fight; whether it can die (the Dreamer's cannot); the principium whose entry its people start
# on, on the tree (`principium`, none for the Dreamer, who starts at the centre); and the colour of
# its people's stars (`tint`; one that `shines` is drawn with rays), which a Character's own star
# takes with a tint of the attribute they lead with (Character.star_tint()). The colours are
# placeholders in the hues Roberto named.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var immortal: bool = false
@export var card_art: Texture2D = null
@export var tint: Color = Color.WHITE
@export var shines: bool = false
@export var principium: Principium = null
