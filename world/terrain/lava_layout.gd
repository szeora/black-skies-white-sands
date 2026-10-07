@tool
class_name LavaLayout
extends Resource

# Where the volcano's lava lies, as the LavaField lights and stirs it: written by the placeholder
# world's script today (world/terrain/lava.tres), beside the lava map it paints (lava.png), and by
# Roberto's own tool once his terrain comes. The map covers `area` on the world's ground (x and z,
# a texel a metre); the lakes are their middles, radii and the level their surface stands at; the
# glows are points along the flows a light stands over, with how hot the lava runs there; the
# vents are where each flow wells up, and the mouths where one meets the sea.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var area: Rect2 = Rect2()
@export var lakes: PackedVector4Array = PackedVector4Array()
@export var glows: PackedVector4Array = PackedVector4Array()
@export var vents: PackedVector3Array = PackedVector3Array()
@export var mouths: PackedVector3Array = PackedVector3Array()
