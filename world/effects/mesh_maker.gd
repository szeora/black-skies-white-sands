class_name EffectMeshMaker
extends SceneTree

# Builds the meshes effects are laid on. In an effect the mesh carries the shape and a texture
# sliding over it carries the motion, so each of these is unwrapped for that: U runs along the
# way the texture is to travel, V across it, both from 0 to 1, and the mesh fades at its ends
# by its vertices' alpha where it should not end on a hard line.
#
#   band    an upright strip round a circle of radius 1, 1 high: U round, V up
#   arc     a crescent in the level plane, radius 1: U along the sweep, V from inside out
#   dome    half a ball of radius 1: U round, V from the rim to the top
#   orb     a ball of radius 1: U round, V from the foot to the top
#   cone    a cone opening from a point along -Z to radius 1, 1 long: U round, V along
#   helix   a ribbon winding up round a circle of radius 1, 1 high: U along, V across
#
# Labelled placeholders: a mesh of Roberto's from Blender replaces one file for file, keeping
# how it is unwrapped. Run it after changing anything here, then import the project:
#
#   Godot --headless --path . --script res://world/effects/mesh_maker.gd

# =================================================================================================
# ELEMENTS
# =================================================================================================

const FOLDER: String = "res://world/effects/meshes/"
const ROUND: int = 48
const RISE: int = 12
const ARC_SWEEP: float = 2.75
const ARC_STEPS: int = 32
const ARC_WIDE: float = 0.4
const HELIX_TURNS: float = 2.0
const HELIX_STEPS: int = 64
const HELIX_WIDE: float = 0.25

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds every mesh and quits.
func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	_save(_band(), "band")
	_save(_arc(), "arc")
	_save(_ball(0.0, 0.5 * PI), "dome")
	_save(_ball(-0.5 * PI, 0.5 * PI), "orb")
	_save(_cone(), "cone")
	_save(_helix(), "helix")
	quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Writes a mesh under its name.
func _save(mesh: ArrayMesh, called: String) -> void:
	mesh.resource_name = called.capitalize()
	ResourceSaver.save(mesh, FOLDER + called + ".res")
	print("EffectMeshMaker wrote %s%s.res" % [FOLDER, called])
	pass

# A grid of points as a mesh: `across` by `along` quads over points given row by row, each
# with where it stands, where its texture is read and how solid it is.
func _sheet(points: PackedVector3Array, reads: PackedVector2Array, solid: PackedFloat32Array,
		across: int, along: int) -> ArrayMesh:
	var builder: SurfaceTool = SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in range(points.size()):
		builder.set_uv(reads[index])
		builder.set_color(Color(1.0, 1.0, 1.0, solid[index]))
		builder.add_vertex(points[index])
	var wide: int = across + 1
	for row: int in range(along):
		for column: int in range(across):
			var corner: int = row * wide + column
			builder.add_index(corner)
			builder.add_index(corner + 1)
			builder.add_index(corner + wide)
			builder.add_index(corner + 1)
			builder.add_index(corner + wide + 1)
			builder.add_index(corner + wide)
	builder.generate_normals()
	return builder.commit()

# The upright strip round a circle.
func _band() -> ArrayMesh:
	var points: PackedVector3Array = PackedVector3Array()
	var reads: PackedVector2Array = PackedVector2Array()
	var solid: PackedFloat32Array = PackedFloat32Array()
	for row: int in range(2):
		for column: int in range(ROUND + 1):
			var turn: float = TAU * float(column) / float(ROUND)
			points.append(Vector3(cos(turn), float(row), sin(turn)))
			reads.append(Vector2(float(column) / float(ROUND), float(row)))
			solid.append(1.0)
	return _sheet(points, reads, solid, ROUND, 1)

# The crescent: widest in its middle, drawn to a point and to nothing at both ends.
func _arc() -> ArrayMesh:
	var points: PackedVector3Array = PackedVector3Array()
	var reads: PackedVector2Array = PackedVector2Array()
	var solid: PackedFloat32Array = PackedFloat32Array()
	for row: int in range(2):
		for column: int in range(ARC_STEPS + 1):
			var share: float = float(column) / float(ARC_STEPS)
			var turn: float = (share - 0.5) * ARC_SWEEP
			var full: float = sin(share * PI)
			var reach: float = 1.0 - ARC_WIDE * full * float(1 - row)
			points.append(Vector3(sin(turn) * reach, 0.0, -cos(turn) * reach))
			reads.append(Vector2(share, float(row)))
			solid.append(full)
	return _sheet(points, reads, solid, ARC_STEPS, 1)

# A ball between two heights given as angles from the level: the dome, or the whole orb.
func _ball(from: float, to: float) -> ArrayMesh:
	var points: PackedVector3Array = PackedVector3Array()
	var reads: PackedVector2Array = PackedVector2Array()
	var solid: PackedFloat32Array = PackedFloat32Array()
	for row: int in range(RISE + 1):
		var share: float = float(row) / float(RISE)
		var lift: float = lerpf(from, to, share)
		for column: int in range(ROUND + 1):
			var turn: float = TAU * float(column) / float(ROUND)
			points.append(Vector3(cos(turn) * cos(lift), sin(lift), sin(turn) * cos(lift)))
			reads.append(Vector2(float(column) / float(ROUND), share))
			solid.append(1.0)
	return _sheet(points, reads, solid, ROUND, RISE)

# The cone, from its point at the origin out along -Z.
func _cone() -> ArrayMesh:
	var points: PackedVector3Array = PackedVector3Array()
	var reads: PackedVector2Array = PackedVector2Array()
	var solid: PackedFloat32Array = PackedFloat32Array()
	for row: int in range(RISE + 1):
		var share: float = float(row) / float(RISE)
		for column: int in range(ROUND + 1):
			var turn: float = TAU * float(column) / float(ROUND)
			points.append(Vector3(cos(turn) * share, sin(turn) * share, -share))
			reads.append(Vector2(float(column) / float(ROUND), share))
			solid.append(1.0 - share)
	return _sheet(points, reads, solid, ROUND, RISE)

# The winding ribbon, thinning to nothing at both ends.
func _helix() -> ArrayMesh:
	var points: PackedVector3Array = PackedVector3Array()
	var reads: PackedVector2Array = PackedVector2Array()
	var solid: PackedFloat32Array = PackedFloat32Array()
	for row: int in range(2):
		for column: int in range(HELIX_STEPS + 1):
			var share: float = float(column) / float(HELIX_STEPS)
			var turn: float = TAU * HELIX_TURNS * share
			var height: float = share + HELIX_WIDE * (float(row) - 0.5)
			points.append(Vector3(cos(turn), height, sin(turn)))
			reads.append(Vector2(share, float(row)))
			solid.append(sin(share * PI))
	return _sheet(points, reads, solid, HELIX_STEPS, 1)
