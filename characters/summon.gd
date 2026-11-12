class_name Summon
extends Resource

# The creature a Character's Trait calls to their side: neither a Character nor a Nightmare, it
# wears the characters' model in its own colour and walks with its owner (FollowerGroup). A
# placeholder until each Character has a creature of their own.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var portrait: Texture2D = null
@export var tint: Color = Color(1.0, 0.0, 1.0)
@export var stature: float = 1.0
