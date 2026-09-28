@tool
class_name OutcropLayout
extends Resource

# Where the rock outcrops stand on the map, as the Outcrops node stands them: written by the
# placeholder world's script today, and by hand (or Roberto's own tool) once his meshes and his
# terrain come. Every outcrop is one entry in both arrays.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var spots: PackedVector4Array = PackedVector4Array()
@export var shapes: PackedVector4Array = PackedVector4Array()

# =================================================================================================
# METHODS
# =================================================================================================

# How many outcrops the layout holds.
func count() -> int:
	return mini(spots.size(), shapes.size())
