class_name BattleArea
extends Node3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Team { ALLY, FOE }
enum Row { REAR, VAN, FLANK }
enum Highlight { NONE, LIT, HOVER }

# -------------------------------------------------------------------------------------------------

const EDGE_SHADER: Shader = preload("res://assets/shaders/area_edge.gdshader")
const LINE_TINT: Color = Color(1.0, 1.0, 1.0, 0.95)
const LIT_TINT: Color = Color(1.0, 0.93, 0.78, 1.0)
const HOVER_TINT: Color = Color(1.0, 0.97, 0.90, 1.0)
const THREAT_TINT: Color = Color(1.0, 0.36, 0.30, 1.0)
const TEXT_TINT: Color = Color(1.0, 0.95, 0.85)
const PLATE_HEIGHT: float = 0.1
const DRAPE_STEP: float = 0.5
const SHEET_STEP: float = 1.0
const EDGE_WIDE: float = 0.07
const EDGE_SOFT: float = 0.06
const EDGE_GAIN: float = 3.4
const HAZARD_SHARE: float = 0.6
const NOTE_LIFT: float = 0.1
const NOTE_SIZE: int = 48
const NOTE_INSET: float = 0.5
const THREAT_INSET: float = 0.3

# -------------------------------------------------------------------------------------------------

@export var display_name: String = ""
@export var camp: Team = Team.ALLY
@export var row: Row = Row.VAN
@export var capacity: int = 3
@export var neighbours: Array[Node3D] = []

# -------------------------------------------------------------------------------------------------

@export var spread: Vector3 = Vector3(0.0, 0.0, 1.3)
@export var size: Vector2 = Vector2(6.0, 6.0)

var hazard: Hazard = null
var hazard_left: int = 0
var hazard_source: Entity = null
var floor_level: float = 0.0
var threat: String = ""

var _glow: Highlight = Highlight.NONE
var _paint: ShaderMaterial = null
var _note: Label3D = null
var _blight: HazardVfx = null

# =================================================================================================
# METHODS
# =================================================================================================

# Which side of the field a team's areas sit on.
static func camp_of(team: Entity.Team) -> Team:
	return Team.ALLY if team == Entity.Team.ALLY else Team.FOE

# -------------------------------------------------------------------------------------------------

# Whether this area is on a team's side.
func belongs(team: Entity.Team) -> bool:
	return camp == BattleArea.camp_of(team)

# Whether another area borders this one.
func adjacent(other: BattleArea) -> bool:
	return neighbours.has(other)

# The areas bordering this one.
func near() -> Array[BattleArea]:
	var found: Array[BattleArea] = []
	for one: Node3D in neighbours:
		found.append(one as BattleArea)
	return found

# How this area is currently lit.
func glow() -> Highlight:
	return _glow

# Whether a world point falls inside this area's rectangle.
func contains(point: Vector3) -> bool:
	var local: Vector3 = global_transform.affine_inverse() * point
	return absf(local.x) <= size.x * 0.5 and absf(local.z) <= size.y * 0.5

# Where the nth of a count of bodies should stand, spread along the area.
func slot(index: int, count: int) -> Vector3:
	var centre: float = float(index) - float(count - 1) * 0.5
	return global_position + global_basis * (spread * centre)

# -------------------------------------------------------------------------------------------------

# Lays a hazard over the area for a number of rounds, or clears it, and repaints.
func set_hazard(what: Hazard, rounds: int, from: Entity = null) -> void:
	if what != hazard or what == null:
		hazard_source = from
	hazard = what
	hazard_left = rounds if what != null else 0
	_repaint()
	pass

# Marks the area as one a foe or the battleground means to strike, naming who, or clears it.
func set_threat(told: String) -> void:
	if told == threat:
		return
	threat = told
	_repaint()
	pass

# Lights or unlights the area's edge.
func set_highlight(shine: Highlight) -> void:
	if shine == _glow:
		return
	_glow = shine
	_repaint()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the edge plate and the floating name, then paints them.
func _ready() -> void:
	# The plate overhangs the area by half a line, so the line can sit centred on the boundary
	# rather than inside it. Without the overhang there is nothing to draw the outer half on.
	var plate_size: Vector2 = size + Vector2.ONE * (EDGE_WIDE + EDGE_SOFT) * 2.0
	_paint = ShaderMaterial.new()
	_paint.shader = EDGE_SHADER
	_paint.set_shader_parameter(&"span", size)
	_paint.set_shader_parameter(&"plate", plate_size)
	_paint.set_shader_parameter(&"wide", EDGE_WIDE)
	_paint.set_shader_parameter(&"soft", EDGE_SOFT)
	_paint.set_shader_parameter(&"gain", EDGE_GAIN)
	_paint.set_shader_parameter(&"threat_tint", THREAT_TINT)
	_paint.set_shader_parameter(&"inset", THREAT_INSET)
	var plate: MeshInstance3D = MeshInstance3D.new()
	plate.name = "Edge"
	plate.mesh = _drape(plate_size, DRAPE_STEP, PLATE_HEIGHT, true)
	plate.material_override = _paint
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plate)
	var half: Vector2 = size * 0.5
	var note_at: Vector3 = Vector3(0.0, 0.0, half.y - NOTE_INSET)
	_note = Label3D.new()
	_note.name = "Note"
	_note.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_note.font_size = NOTE_SIZE
	_note.modulate = TEXT_TINT
	_note.outline_size = 8
	_note.position = note_at + Vector3.UP * (_floor_under(note_at) + NOTE_LIFT)
	add_child(_note)
	_repaint()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Repaints the edge and the note by what lies here, what is coming, and how the area is lit.
func _repaint() -> void:
	if _paint == null:
		return
	var shade: Color = LINE_TINT
	if hazard != null:
		shade = LINE_TINT.lerp(Color(hazard.vfx_tint, LINE_TINT.a), HAZARD_SHARE)
	if _glow == Highlight.LIT:
		shade = LIT_TINT
	elif _glow == Highlight.HOVER:
		shade = HOVER_TINT
	_paint.set_shader_parameter(&"edge_tint", shade)
	_paint.set_shader_parameter(&"threat", 0.0 if threat.is_empty() else 1.0)
	_paint.set_shader_parameter(&"glow", 2.4 if _glow == Highlight.HOVER
			else (1.8 if _glow == Highlight.LIT
			else (1.3 if hazard != null else 1.0)))
	var lines: PackedStringArray = []
	if hazard != null:
		lines.append("%s  %d" % [hazard.display_name, hazard_left])
	if not threat.is_empty():
		lines.append("! %s" % threat)
	_note.text = "\n".join(lines)
	_dress_blight()
	pass

# Adds, updates or fades out the hazard's particle effect.
func _dress_blight() -> void:
	if hazard == null:
		if _blight != null:
			_blight.fade_out()
			_blight = null
		return
	if _blight == null:
		_blight = HazardVfx.of(size, _drape(size, SHEET_STEP, -floor_level, false))
		_blight.position = Vector3(0.0, floor_level, 0.0)
		add_child(_blight)
	_blight.show_hazard(hazard)
	pass

# The ground's height under a point in this area's frame, or the area's own level where there is
# no ground under it.
func _floor_under(local: Vector3) -> float:
	var point: Vector3 = to_global(Vector3(local.x, 0.0, local.z))
	return to_local(GroundRay.point_below(get_world_3d(), point)).y

# A sheet laid over the ground inside this area, its UVs running 0 to 1 across it the way a flat
# plane's do, so a shader drawn on a plane draws on it unchanged. The rim form keeps only the
# band of cells along the border, which is all a border line needs, and notes the area's mean
# floor on the way.
func _drape(across: Vector2, step: float, lift: float, rim: bool) -> ArrayMesh:
	var cells: Vector2i = Vector2i(maxi(ceili(across.x / step), 1), maxi(ceili(across.y / step), 1))
	var cell: Vector2 = across / Vector2(cells)
	var heights: Dictionary[Vector2i, float] = {}
	var total: float = 0.0
	var build: SurfaceTool = SurfaceTool.new()
	build.begin(Mesh.PRIMITIVE_TRIANGLES)
	for down: int in range(cells.y):
		for along: int in range(cells.x):
			var middle: Vector2 = (Vector2(along, down) + Vector2(0.5, 0.5)) * cell - across * 0.5
			var inward: Vector2 = size * 0.5 - middle.abs()
			if rim and absf(minf(inward.x, inward.y)) > step:
				continue
			var corners: Array[Vector2i] = [Vector2i(along, down), Vector2i(along + 1, down),
					Vector2i(along + 1, down + 1), Vector2i(along, down + 1)]
			for corner: Vector2i in corners:
				if not heights.has(corner):
					var spot: Vector2 = Vector2(corner) * cell - across * 0.5
					heights[corner] = _floor_under(Vector3(spot.x, 0.0, spot.y))
					total += heights[corner]
			for index: int in [0, 1, 2, 0, 2, 3]:
				var corner: Vector2i = corners[index]
				var spot: Vector2 = Vector2(corner) * cell - across * 0.5
				build.set_uv(Vector2(corner) / Vector2(cells))
				build.set_normal(Vector3.UP)
				build.add_vertex(Vector3(spot.x, heights[corner] + lift, spot.y))
	if rim:
		floor_level = total / float(maxi(heights.size(), 1))
	return build.commit()
