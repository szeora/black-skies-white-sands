class_name MapMark
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

var at: Vector2 = Vector2.ZERO
var called: String = ""
var tint: Color = Color.WHITE
var wide: float = 5.0

# =================================================================================================
# METHODS
# =================================================================================================

# One mark on the map: where, what it is called, its colour and how big it draws.
static func of(spot: Vector2, name_shown: String, shade: Color, size: float = 5.0) -> MapMark:
	var made: MapMark = MapMark.new()
	made.at = spot
	made.called = name_shown
	made.tint = shade
	made.wide = size
	return made
