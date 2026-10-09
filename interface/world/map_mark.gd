class_name MapMark
extends RefCounted

# One mark on the map, told by its shape alone and never by a name (Roberto, October 2026: no
# "The Party" or "The Tower" over the map): the party as an arrow pointing the way the leader
# faces, the Tower as a four-pointed star; and a plain dot for anything else.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Mark { DOT, ARROW, STAR }

# -------------------------------------------------------------------------------------------------

var at: Vector2 = Vector2.ZERO
var shape: Mark = Mark.DOT
var tint: Color = Color.WHITE
var wide: float = 5.0
var heading: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# One mark on the map: where, its shape, its colour and how big it draws, and, for an arrow, the
# way it points (an angle about the world's upright, as a body's turn is).
static func of(spot: Vector2, drawn_as: Mark, shade: Color, size: float = 5.0,
		facing: float = 0.0) -> MapMark:
	var made: MapMark = MapMark.new()
	made.at = spot
	made.shape = drawn_as
	made.tint = shade
	made.wide = size
	made.heading = facing
	return made

# The way an arrow points across the world, on the ground's plane (x across, z toward the eye).
func way() -> Vector2:
	return Vector2(-sin(heading), -cos(heading))
