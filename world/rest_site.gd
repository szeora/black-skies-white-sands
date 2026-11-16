class_name RestSite
extends Node3D

# A place to rest out in the world (Roberto, November 2026, after Elden Ring's Sites of Grace): a
# placeholder stone with a light over it. The leader finds it the first time they come within
# `reach` of it, and rests at it on the interact key (the Rest page: everyone mended, every band
# beaten brought back but the bosses, the journey saved). Once rested at, it is where a fall
# wakes the party; once found, the Map travels to it. The Tower is one too
# (`SaveData.TOWER_SITE`), rested at in its Berth, and has no node. A save keeps the site's key;
# the player reads its name, a placeholder of mine for Roberto to rename.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const GROUP: StringName = &"rest_sites"
const ARRIVAL_GAP: float = 2.0

# -------------------------------------------------------------------------------------------------

@export var key: StringName = &""
@export var display_name: String = ""
@export var reach: float = 2.5

# =================================================================================================
# METHODS
# =================================================================================================

# Where the site stands on the map.
func spot() -> Vector2:
	return Vector2(global_position.x, global_position.z)

# Where the party stands on arriving at the site: before the stone, the way it faces.
func arrival() -> Vector2:
	var before: Vector3 = global_position + global_basis.z.normalized() * ARRIVAL_GAP
	return Vector2(before.x, before.z)

# Whether a point stands within reach of the site.
func within(at: Vector3) -> bool:
	return Walker.flat(at - global_position).length() <= reach

# What the interact prompt offers by the site.
func cue() -> String:
	return tr("Rest at %s") % tr(display_name)

# =================================================================================================
# HOOKS
# =================================================================================================

# Stands where the world and the Map can find it.
func _ready() -> void:
	add_to_group(GROUP)
	pass
