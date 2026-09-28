class_name PropMesh
extends RefCounted

# What a node that draws a model its own way needs from the model's scene (a glTF under
# assets/models/nature): its mesh, with the placing of the node that held it baked in, and the
# normal map its material came with. Each scene is opened once and kept.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const WELD: float = 10000.0
const CAP_RINGS: Array[float] = [0.2, 0.4, 0.6, 0.8, 0.9]
const CAP_SMOOTHING: float = 0.25
const CAP_SAMPLES: int = 96
const CAP_DOME: float = 0.35
const CAP_LUMP: float = 0.06
const CAP_WAVES: Vector3 = Vector3(3.0, 5.0, 8.0)

# -------------------------------------------------------------------------------------------------

static var _meshes: Dictionary[String, Mesh] = {}
static var _caps: Dictionary[Mesh, ArrayMesh] = {}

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

# What seals a mesh that is an open shell, as a scan of one face of a rock is: every hole in its
# surface (every loop of edges only one triangle uses) closed by a cap wound to face out the way
# the shell's own faces do, domed out away from the mesh's middle (`CAP_DOME` of the hole's
# breadth) in rings swelling in and out in a few slow lumps round the hole (`CAP_LUMP`,
# `CAP_WAVES`) that settle toward the peak, and shaded smooth, so the back of a rock reads as a
# weathered hump of it rather than a flat sheet or a fan of facets. Drawn with the shell, the rock
# reads solid from any side instead of hollow; null for a mesh with no holes. Worked out once a
# mesh, from its first surface.
static func caps_of(mesh: Mesh) -> ArrayMesh:
	if mesh == null or mesh.get_surface_count() == 0:
		return null
	if _caps.has(mesh):
		return _caps[mesh]
	var arrays: Array = mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var spots: PackedVector3Array = PackedVector3Array()
	var ids: PackedInt32Array = PackedInt32Array()
	var welded: Dictionary[Vector3i, int] = {}
	for point: Vector3 in points:
		var key: Vector3i = Vector3i((point * WELD).round())
		if not welded.has(key):
			welded[key] = spots.size()
			spots.append(point)
		ids.append(welded[key])
	var used: Dictionary[Vector2i, int] = {}
	for corner: int in range(indices.size()):
		var edge: Vector2i = PropMesh._edge_of(ids, indices, corner)
		var either: Vector2i = Vector2i(mini(edge.x, edge.y), maxi(edge.x, edge.y))
		used[either] = used.get(either, 0) + 1
	var onward: Dictionary[int, int] = {}
	for corner: int in range(indices.size()):
		var edge: Vector2i = PropMesh._edge_of(ids, indices, corner)
		if used[Vector2i(mini(edge.x, edge.y), maxi(edge.x, edge.y))] == 1:
			onward[edge.x] = edge.y
	var centre: Vector3 = mesh.get_aabb().get_center()
	var capped: PackedVector3Array = PackedVector3Array()
	var walked: Dictionary[int, bool] = {}
	for start: int in onward:
		if walked.has(start):
			continue
		var loop: PackedVector3Array = PackedVector3Array()
		var at: int = start
		while onward.has(at) and not walked.has(at):
			walked[at] = true
			loop.append(spots[at])
			at = onward[at]
		if at == start and loop.size() >= 3:
			capped.append_array(PropMesh._dome(loop, centre))
	var made: ArrayMesh = null
	if not capped.is_empty():
		var faces: SurfaceTool = SurfaceTool.new()
		faces.begin(Mesh.PRIMITIVE_TRIANGLES)
		for point: Vector3 in capped:
			faces.set_uv(Vector2.ZERO)
			faces.add_vertex(point)
		faces.index()
		faces.generate_normals()
		made = faces.commit()
	_caps[mesh] = made
	return made

# The texture a mesh surface's material draws its colour from, or null.
static func albedo_in(mesh: Mesh, surface: int) -> Texture2D:
	if mesh == null or surface >= mesh.get_surface_count():
		return null
	var paint: BaseMaterial3D = mesh.surface_get_material(surface) as BaseMaterial3D
	return paint.albedo_texture if paint != null else null

# =================================================================================================
# OPERATIONS
# =================================================================================================

# A dome of triangles closing one hole, a loop of points wound as the shell leaves it: rings drawn
# in from the loop to a peak over the loop's middle, pushed out away from the mesh's `centre`,
# swelling in and out in slow waves round the loop, and wound so every triangle faces the way the
# shell's do. Each ring follows the loop smoothed the more the nearer it lies to the middle, so the
# rim's jags fade into a round hump instead of running to the peak as ridges, and a rim twisted
# out of its plane untwists toward the peak rather than pinching it; the smoothing goes by length
# along the loop, not by its points, which a scan crowds where its rim is jagged.
static func _dome(loop: PackedVector3Array, centre: Vector3) -> PackedVector3Array:
	var along: PackedFloat32Array = PropMesh._lengths_along(loop)
	var even: PackedVector3Array = PropMesh._evenly(loop, along, CAP_SAMPLES)
	var middle: Vector3 = Vector3.ZERO
	var breadth: float = 0.0
	for point: Vector3 in even:
		middle += point
	middle /= float(even.size())
	for point: Vector3 in even:
		breadth += middle.distance_to(point) / float(even.size())
	var facing: Vector3 = Vector3.ZERO
	for step: int in range(loop.size()):
		facing += (loop[(step + 1) % loop.size()] - middle).cross(loop[step] - middle)
	var out: Vector3 = facing.normalized() if facing.length() > 0.0001 \
			else (middle - centre).normalized()
	if out.dot(middle - centre) < 0.0:
		out = -out
	var rings: Array[PackedVector3Array] = []
	for share: float in CAP_RINGS:
		var rounded: PackedVector3Array = PropMesh._smoothed(even,
				roundi(float(CAP_SAMPLES) * (1.0 - share) * CAP_SMOOTHING))
		var ring: PackedVector3Array = PackedVector3Array()
		for step: int in range(loop.size()):
			var round_at: float = along[step] / along[loop.size()]
			var turn: float = TAU * round_at
			var lump: float = (sin(turn * CAP_WAVES.x + share * 2.0) * 0.5
					+ sin(turn * CAP_WAVES.y + 1.3 - share * 3.0) * 0.3
					+ sin(turn * CAP_WAVES.z + 4.1 + share * 5.0) * 0.2) \
					* CAP_LUMP * breadth * share * share * (1.0 - share) * 6.75
			var offset: Vector3 = PropMesh._on_loop(rounded, round_at) - middle
			var rise: float = offset.dot(out)
			ring.append(middle + (offset - out * rise) * share + out * (rise * share * share
					* share + CAP_DOME * breadth * (1.0 - share * share) + lump))
		rings.append(ring)
	rings.append(loop)
	var made: PackedVector3Array = PackedVector3Array()
	var peak: Vector3 = middle + out * CAP_DOME * breadth
	for step: int in range(loop.size()):
		var next: int = (step + 1) % loop.size()
		made.append_array([peak, rings[0][next], rings[0][step]])
		for ring: int in range(rings.size() - 1):
			var inner: PackedVector3Array = rings[ring]
			var outer: PackedVector3Array = rings[ring + 1]
			made.append_array([inner[step], outer[next], outer[step]])
			made.append_array([inner[step], inner[next], outer[next]])
	return made

# How far along a closed loop each of its points lies from the first, with the whole length round
# it last.
static func _lengths_along(loop: PackedVector3Array) -> PackedFloat32Array:
	var along: PackedFloat32Array = PackedFloat32Array([0.0])
	for step: int in range(loop.size()):
		along.append(along[step] + loop[step].distance_to(loop[(step + 1) % loop.size()]))
	return along

# A closed loop drawn again as `count` points spaced evenly along its length.
static func _evenly(loop: PackedVector3Array, along: PackedFloat32Array,
		count: int) -> PackedVector3Array:
	var whole: float = maxf(along[loop.size()], 0.0001)
	var even: PackedVector3Array = PackedVector3Array()
	var step: int = 0
	for index: int in range(count):
		var goal: float = whole * float(index) / float(count)
		while step < loop.size() - 1 and along[step + 1] < goal:
			step += 1
		var span: float = maxf(along[step + 1] - along[step], 0.0001)
		even.append(loop[step].lerp(loop[(step + 1) % loop.size()],
				clampf((goal - along[step]) / span, 0.0, 1.0)))
	return even

# The point a share of the way round a closed loop of evenly spaced points.
static func _on_loop(even: PackedVector3Array, share: float) -> Vector3:
	var at: float = fposmod(share, 1.0) * float(even.size())
	var first: int = int(at) % even.size()
	return even[first].lerp(even[(first + 1) % even.size()], at - floorf(at))

# A closed loop of points with each one moved to the average of those within `half` steps of it
# either way round, the loop itself for none.
static func _smoothed(loop: PackedVector3Array, half: int) -> PackedVector3Array:
	var size: int = loop.size()
	@warning_ignore("integer_division")
	var reach: int = mini(half, (size - 1) / 2)
	if reach <= 0:
		return loop
	var running: Vector3 = Vector3.ZERO
	for offset: int in range(-reach, reach + 1):
		running += loop[posmod(offset, size)]
	var smooth: PackedVector3Array = PackedVector3Array()
	smooth.resize(size)
	for step: int in range(size):
		smooth[step] = running / float(reach * 2 + 1)
		running += loop[posmod(step + reach + 1, size)] - loop[posmod(step - reach, size)]
	return smooth

# The edge a corner of a triangle list starts, from that corner to the next of its triangle, as
# welded vertex ids.
static func _edge_of(ids: PackedInt32Array, indices: PackedInt32Array, corner: int) -> Vector2i:
	var first: int = corner - corner % 3
	return Vector2i(ids[indices[corner]], ids[indices[first + (corner - first + 1) % 3]])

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
