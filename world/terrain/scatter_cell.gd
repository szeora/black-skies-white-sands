class_name ScatterCell
extends RefCounted

# One cell of one kind of the Scatter as a ScatterPlacer works it out: every instance it holds as
# records of ScatterPlacer.RECORD numbers (x and z on the map, its model, its size, its turn, its
# lean along x and z, its tone), the rows of one MultiMesh a model, and the trunks and boulders in
# it that stand solid (x, z, radius, height). While the world runs it is worked out on a worker
# thread (`task` names it in the WorkerThreadPool) and read only once that task is done; when
# everything is laid at once, it is worked out with the rest of the batch before any is read.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var key: Vector3i = Vector3i.ZERO
var task: int = -1
var records: PackedFloat32Array = PackedFloat32Array()
var buffers: Array[PackedFloat32Array] = []
var solid_spots: PackedVector4Array = PackedVector4Array()

# =================================================================================================
# METHODS
# =================================================================================================

# A cell not yet worked out: the square `key.x`, `key.y` of the kind numbered `key.z`.
static func of(at: Vector3i) -> ScatterCell:
	var made: ScatterCell = ScatterCell.new()
	made.key = at
	return made
