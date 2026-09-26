class_name PropMesh
extends RefCounted

# What a node that draws a model its own way needs from the model's scene (a glTF under
# assets/models/nature): its mesh, with the placing of the node that held it baked in, and the
# normal map its material came with. Each scene is opened once and kept.

# =================================================================================================
# ELEMENTS
# =================================================================================================

static var _meshes: Dictionary[String, Mesh] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# The first mesh a model's scene holds, placed as the scene placed it; null for a scene with none.
static func mesh_in(scene: PackedScene) -> Mesh:
	if scene == null:
		return null
	if _meshes.has(scene.resource_path):
		return _meshes[scene.resource_path]
	var root: Node = scene.instantiate()
	var found: MeshInstance3D = _first_mesh(root)
	var mesh: Mesh = null
	if found != null:
		mesh = found.mesh
		var placed: Transform3D = _placing(found, root)
		if not placed.is_equal_approx(Transform3D.IDENTITY):
			mesh = _baked(mesh, placed)
	root.free()
	_meshes[scene.resource_path] = mesh
	return mesh

# The normal map a mesh's first surface came with, or null.
static func normal_in(mesh: Mesh) -> Texture2D:
	if mesh == null or mesh.get_surface_count() == 0:
		return null
	var paint: BaseMaterial3D = mesh.surface_get_material(0) as BaseMaterial3D
	if paint == null or not paint.normal_enabled:
		return null
	return paint.normal_texture

# The texture a mesh surface's material draws its colour from, or null.
static func albedo_in(mesh: Mesh, surface: int) -> Texture2D:
	if mesh == null or surface >= mesh.get_surface_count():
		return null
	var paint: BaseMaterial3D = mesh.surface_get_material(surface) as BaseMaterial3D
	return paint.albedo_texture if paint != null else null

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The first MeshInstance3D under a node, depth first.
static func _first_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for child: Node in node.get_children():
		var found: MeshInstance3D = _first_mesh(child)
		if found != null:
			return found
	return null

# Where a node sits in its scene's root, every parent's placing folded in.
static func _placing(node: Node, root: Node) -> Transform3D:
	var placed: Transform3D = Transform3D.IDENTITY
	var at: Node = node
	while at != null and at != root:
		var spatial: Node3D = at as Node3D
		if spatial != null:
			placed = spatial.transform * placed
		at = at.get_parent()
	return placed

# A copy of a mesh with a placing baked into its vertices, its surfaces' materials kept.
static func _baked(mesh: Mesh, placed: Transform3D) -> ArrayMesh:
	var baked: ArrayMesh = ArrayMesh.new()
	for surface: int in range(mesh.get_surface_count()):
		var build: SurfaceTool = SurfaceTool.new()
		build.create_from(mesh, surface)
		var arrays: Array = build.commit_to_arrays()
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for index: int in range(points.size()):
			points[index] = placed * points[index]
		arrays[Mesh.ARRAY_VERTEX] = points
		if arrays[Mesh.ARRAY_NORMAL] != null:
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var turn: Basis = placed.basis.inverse().transposed()
			for index: int in range(normals.size()):
				normals[index] = (turn * normals[index]).normalized()
			arrays[Mesh.ARRAY_NORMAL] = normals
		baked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		baked.surface_set_material(surface, mesh.surface_get_material(surface))
	return baked
