@tool
class_name Block
extends StaticBody3D

# One block of the placeholder world (Roberto, November 2026: mountains, mesas and the city made
# "as if everything was made from LEGO or Minecraft building blocks"): a box standing on its
# own foot, as large as `size` (metres; its node is the middle of its underside), of a
# `ground` the footfalls hear and the eye reads by its flat colour (sand, stone, grass, wood).
# It is solid on the world's layer, which is what a walker stands on, kicks off, runs along
# and climbs over (Walker.FLOOR_MASK, WALL_MASK), so a block is a floor, a wall and a ledge
# at once and needs nothing more. A building is one block, or a few, never a grid of small
# cubes: no seams to catch a foot and few things to draw. It is a @tool, so it is moved and
# resized in the editor and seen as it is. Every block and colour is a placeholder of mine for
# Roberto's level layout.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const GROUNDS: Array[StringName] = [&"stone", &"sand", &"grass", &"wood"]
const PAINTS: Dictionary[StringName, String] = {
	&"stone": "res://world/blocks/stone.tres", &"sand": "res://world/blocks/sand.tres",
	&"grass": "res://world/blocks/grass.tres", &"wood": "res://world/blocks/wood.tres",
}
const HEARD: Dictionary[StringName, StringName] = {&"wood": &"stone"}

# -------------------------------------------------------------------------------------------------

@export var size: Vector3 = Vector3(4.0, 4.0, 4.0):
	set = set_size
@export_enum("stone", "sand", "grass", "wood") var ground: String = "stone":
	set = set_ground

# -------------------------------------------------------------------------------------------------

var _shown: MeshInstance3D = null
var _hull: CollisionShape3D = null

# =================================================================================================
# METHODS
# =================================================================================================

# Gives the block another size, and builds it again.
func set_size(value: Vector3) -> void:
	size = value.max(Vector3.ONE * 0.1)
	_build()
	pass

# Makes the block of another ground, and builds it again.
func set_ground(value: String) -> void:
	ground = value if GROUNDS.has(StringName(value)) else "stone"
	_build()
	pass

# What the footfalls hear on the block: its ground, or the nearest one they know.
func heard() -> StringName:
	return HEARD.get(StringName(ground), StringName(ground))

# The top of the block's middle, in the world.
func top() -> Vector3:
	return global_position + global_basis.y * size.y

# =================================================================================================
# HOOKS
# =================================================================================================

# Stands on the world's layer and builds its box.
func _ready() -> void:
	collision_layer = PhysicsLayers.WORLD
	collision_mask = 0
	_build()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Builds the block's box, seen and solid, raised so its underside stands on its node, and
# puts it in the group of the ground the footfalls hear.
func _build() -> void:
	if not is_inside_tree() and _shown == null:
		return
	if _shown == null:
		_shown = MeshInstance3D.new()
		_shown.name = "Shown"
		add_child(_shown, false, Node.INTERNAL_MODE_FRONT)
		_hull = CollisionShape3D.new()
		_hull.name = "Hull"
		add_child(_hull, false, Node.INTERNAL_MODE_FRONT)
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	box.material = load(PAINTS[StringName(ground)]) as Material
	_shown.mesh = box
	_shown.position = Vector3.UP * size.y * 0.5
	var solid: BoxShape3D = BoxShape3D.new()
	solid.size = size
	_hull.shape = solid
	_hull.position = Vector3.UP * size.y * 0.5
	for kind: StringName in GROUNDS:
		if is_in_group(kind):
			remove_from_group(kind)
	add_to_group(heard())
	pass
