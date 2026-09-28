@tool
class_name Outcrops
extends Node3D

# Rock formations standing on the ground as meshes: the desert's buttes and cliffs, the mountains'
# crags on their steep faces, the forest's white rock and the rocks at the foot of the sea cliffs,
# each where a layout says (OutcropLayout, written today by the placeholder world's script). Each
# is one of a few scanned rock meshes (assets/models/nature/scans), turned, sized to the radius and
# height the layout asks, and sunk into the lowest ground under it so no edge floats. It wears the
# project's own stone (assets/shaders/rock.gdshader), violet or pale as the layout says, with the
# scan's normal map for its detail. A scan is an open shell (one face of a rock, with no back or
# bottom), so it is sealed: every hole in it is closed by caps (PropMesh.caps_of()) drawn in the
# same stone, and it is drawn from both sides, so from no angle does it read as a hollow sheet. It
# stands as a body of its own on the World layer, its collision the closed convex hull of its
# mesh, so no walker gets in: walkers go round it, the camera's see-through opens through it when
# it hides most of the party, and a fight staged over it hides it like any prop. Far ones are not
# drawn. It runs in the editor too, its pieces never saved.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SHOWN_TO: float = 360.0
const SHADER: Shader = preload("res://assets/shaders/rock.gdshader")
const LIMESTONE_MAP: Texture2D = preload(
		"res://assets/textures/limestone/marble_cliff_04_diff.jpg")
const LIMESTONE_NORMAL: Texture2D = preload(
		"res://assets/textures/limestone/marble_cliff_04_nor_gl.jpg")
const FOOT_SAMPLES: int = 8
const FOOT_REACH: float = 0.75
const STRETCH_MOST: float = 2.0

# -------------------------------------------------------------------------------------------------

@export var terrain: Terrain = null
@export var layout: OutcropLayout = null:
	set = set_layout
@export var kinds: Array[PackedScene] = []

# -------------------------------------------------------------------------------------------------

var standing: Array[StaticBody3D] = []

var _parts: Array[Node] = []
var _meshes: Array[Mesh] = []
var _hulls: Array[Shape3D] = []
var _bounds: Array[AABB] = []
var _paints: Dictionary[int, ShaderMaterial] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# A material of the formations' stone for rock standing on the ground as meshes, carrying
# whatever rock the ground's own material was tuned to, so a boulder or a crag stays the stone of
# the ground round it; `facets` is how far its joints tilt its faces.
static func stone_paint(ground: ShaderMaterial, facets: float) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter(&"facet_share", facets)
	lay_limestone(paint)
	if ground == null:
		return paint
	for uniform: Dictionary in SHADER.get_shader_uniform_list():
		var key: StringName = StringName(uniform["name"])
		var tuned: Variant = ground.get_shader_parameter(key)
		if str(key).begins_with("rock_") and tuned != null:
			paint.set_shader_parameter(key, tuned)
	return paint

# Hands a material of the stone the limestone photograph its pale rock is laid from (the ground's
# and every rock mesh's alike), unless it already has one.
static func lay_limestone(paint: ShaderMaterial) -> void:
	if paint.get_shader_parameter(&"rock_limestone_map") != null:
		return
	paint.set_shader_parameter(&"rock_limestone_map", LIMESTONE_MAP)
	paint.set_shader_parameter(&"rock_limestone_normal", LIMESTONE_NORMAL)
	paint.set_shader_parameter(&"rock_limestone_on", true)
	pass

# Stands every outcrop of the layout again.
func rebuild() -> void:
	for part: Node in _parts:
		if is_instance_valid(part):
			remove_child(part)
			part.queue_free()
	_parts.clear()
	standing.clear()
	_paints.clear()
	if terrain == null or layout == null or kinds.is_empty():
		return
	_load_kinds()
	for index: int in range(layout.count()):
		_stand(index)
	pass

# Takes a new layout and stands it.
func set_layout(value: OutcropLayout) -> void:
	layout = value
	if is_inside_tree():
		rebuild()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Stands the outcrops once the terrain they stand on is built.
func _ready() -> void:
	rebuild()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Opens every kind's mesh once: its shape for walkers to collide with, its bounds, and nothing for
# a kind whose scene holds no mesh.
func _load_kinds() -> void:
	_meshes.clear()
	_hulls.clear()
	_bounds.clear()
	for scene: PackedScene in kinds:
		var mesh: Mesh = PropMesh.mesh_in(scene)
		_meshes.append(mesh)
		_hulls.append(mesh.create_convex_shape(true, false) if mesh != null else null)
		_bounds.append(mesh.get_aabb() if mesh != null else AABB())
	pass

# The stone one kind is drawn in, violet or pale, made once and shared by every outcrop of that
# kind and stone: the ground's own rock, and the kind's normal map.
func _paint_for(kind: int, pale: bool) -> ShaderMaterial:
	var key: int = kind * 2 + (1 if pale else 0)
	if _paints.has(key):
		return _paints[key]
	var paint: ShaderMaterial = stone_paint(terrain.paint, 0.35)
	paint.set_shader_parameter(&"pale", 1.0 if pale else 0.0)
	var normal: Texture2D = PropMesh.normal_in(_meshes[kind])
	paint.set_shader_parameter(&"surface_on", normal != null)
	paint.set_shader_parameter(&"surface_normal", normal)
	_paints[key] = paint
	return paint

# The stone a kind's caps are drawn in: the kind's own, without the scan's normal map, which the
# caps have no place on.
func _cap_paint_for(kind: int, pale: bool) -> ShaderMaterial:
	var key: int = -1 - (kind * 2 + (1 if pale else 0))
	if not _paints.has(key):
		var paint: ShaderMaterial = _paint_for(kind, pale).duplicate() as ShaderMaterial
		paint.set_shader_parameter(&"surface_on", false)
		_paints[key] = paint
	return _paints[key]

# Stands one outcrop: its mesh sized to the radius and height asked (never stretched more than
# twice one way against the other), its middle over the spot, turned, and sunk into the lowest
# ground under its foot, with its shape for walkers; nothing where the kind is missing. It is
# placed before it enters the tree: moved after, the physics would hold it at the origin until
# the next step, and anything asking the ground there that frame would stand on it.
func _stand(index: int) -> void:
	var spot: Vector4 = layout.spots[index]
	var shape: Vector4 = layout.shapes[index]
	var kind: int = int(spot.w)
	if kind < 0 or kind >= _meshes.size() or _meshes[kind] == null:
		return
	var box: AABB = _bounds[kind]
	var wide: float = shape.x * 2.0 / maxf(maxf(box.size.x, box.size.z), 0.01)
	var tall: float = clampf(shape.y / maxf(box.size.y, 0.01), wide / STRETCH_MOST,
			wide * STRETCH_MOST)
	var placed: Basis = Basis(Vector3.UP, spot.z).scaled(Vector3(wide, tall, wide))
	var middle: Vector3 = box.get_center()
	var centred: Transform3D = Transform3D(placed, placed * Vector3(-middle.x, 0.0, -middle.z))
	var low: float = terrain.height_at(spot.x, spot.y)
	for step: int in range(FOOT_SAMPLES):
		var way: Vector2 = Vector2.from_angle(TAU * float(step) / float(FOOT_SAMPLES)) \
				* shape.x * FOOT_REACH
		low = minf(low, terrain.height_at(spot.x + way.x, spot.y + way.y))
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Outcrop%d" % index
	body.add_to_group(&"stone")
	body.collision_layer = PhysicsLayers.WORLD
	body.collision_mask = 0
	var hull: CollisionShape3D = CollisionShape3D.new()
	hull.shape = _hulls[kind]
	hull.transform = centred
	body.add_child(hull)
	var seen: MeshInstance3D = MeshInstance3D.new()
	seen.mesh = _meshes[kind]
	seen.material_override = _paint_for(kind, shape.z > 0.5)
	seen.transform = centred
	seen.visibility_range_end = SHOWN_TO + shape.x
	body.add_child(seen)
	var caps: ArrayMesh = PropMesh.caps_of(_meshes[kind])
	if caps != null:
		var sealed: MeshInstance3D = MeshInstance3D.new()
		sealed.name = "Caps"
		sealed.mesh = caps
		sealed.material_override = _cap_paint_for(kind, shape.z > 0.5)
		sealed.transform = centred
		sealed.visibility_range_end = seen.visibility_range_end
		body.add_child(sealed)
	body.position = Vector3(spot.x, low - shape.w - box.position.y * tall, spot.y) \
			- global_position
	add_child(body, false, Node.INTERNAL_MODE_BACK)
	_parts.append(body)
	standing.append(body)
	pass
