class_name JumpRing
extends RefCounted

# The ring a jump in the air leaves under the walker's feet, where the air was pushed off: an
# effect of the kit (world/effects/library/leap.tscn) set off where the walker stood as it
# jumped again, which stays there, opens out and is gone in a third of a second. A look of
# Roberto's to restyle.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const GROUP: StringName = &"motion_effects"
const LOOK: PackedScene = preload("res://world/effects/library/leap.tscn")

# =================================================================================================
# METHODS
# =================================================================================================

# Leaves a ring at a point of the world, as a child of a node there.
static func leave(under: Node, at: Vector3) -> Effect:
	var made: Effect = Effect.spawn(LOOK, under, at)
	made.add_to_group(GROUP)
	return made
