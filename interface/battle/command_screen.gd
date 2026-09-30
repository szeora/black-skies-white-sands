class_name CommandScreen
extends Control

# The battle's commands as a screen standing in the scene just right of the acting ally, the way
# Expedition 33 stands its menus: the commands, a command's cards, the preview and the keyword
# boxes are laid out on a board drawn off screen (`board`, a SubViewport), and that board is a
# flat panel in the world where the camera's room shot stands it (BattleCamera.board_frame(),
# which keeps every enemy and their plate clear of it), sized so a board pixel spans what the
# shot says (board_metres()). It is seen through the camera every frame and eases after where it
# should stand rather than riding the lens, so it holds its place in the world while the camera
# moves, shakes or pushes in. It is drawn in the interface, not in the 3D pass, so its text keeps
# the screen's full resolution rather than the 3D's lowered one, and no fog, tone mapping or
# bloom reaches it. The pointer is carried onto the board through the panel's plane, and keys and
# buttons are offered to it first: whatever the board uses goes no further.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const GRID: Vector2i = Vector2i(8, 8)
const EASE: float = 6.0
const BASE_HEIGHT: float = 1080.0
const SHARPEST: float = 3.0
const OFF_BOARD: Vector2 = Vector2(-64.0, -64.0)

# -------------------------------------------------------------------------------------------------

@export var board: SubViewport = null
@export var board_size: Vector2i = Vector2i(896, 820)

var camera: BattleCamera = null
var subject: Entity = null
var frame: Transform3D = Transform3D.IDENTITY

var _placed: bool = false
var _pointed: bool = false
var _metres: float = 0.005

# =================================================================================================
# METHODS
# =================================================================================================

# Stands the screen beside a unit, cutting there at once rather than easing in from elsewhere.
func stand_by(unit: Entity) -> void:
	subject = unit
	_placed = false
	pass

# Where a point on the board, in its own pixels, is drawn on the screen; INF where the camera
# cannot see it.
func to_screen(point: Vector2) -> Vector2:
	var lens: Camera3D = get_viewport().get_camera_3d()
	var spot: Vector3 = _spot(point / Vector2(board_size))
	if lens == null or not _placed or lens.is_position_behind(spot):
		return Vector2.INF
	return lens.unproject_position(spot)

# The point on the board, in its own pixels, that a point on the screen falls on, through the
# panel's plane; INF where that line never meets it.
func to_board(point: Vector2) -> Vector2:
	var lens: Camera3D = get_viewport().get_camera_3d()
	if lens == null or not _placed:
		return Vector2.INF
	var from: Vector3 = lens.project_ray_origin(point)
	var way: Vector3 = lens.project_ray_normal(point)
	var facing: Vector3 = frame.basis.z
	var meeting: float = way.dot(facing)
	if absf(meeting) < 0.0001:
		return Vector2.INF
	var reach: float = (frame.origin - from).dot(facing) / meeting
	if reach <= 0.0:
		return Vector2.INF
	var across: Vector3 = from + way * reach - frame.origin
	return Vector2(across.dot(frame.basis.x), -across.dot(frame.basis.y)) / _metres

# =================================================================================================
# HOOKS
# =================================================================================================

# Draws the board at the screen's own sharpness, and again whenever the window changes size.
func _ready() -> void:
	get_viewport().size_changed.connect(_fit_board)
	_fit_board()
	pass

# Eases the board after where the camera's room shot stands it, and redraws it.
func _process(delta: float) -> void:
	if not visible or not is_instance_valid(subject) or camera == null:
		return
	var goal: Transform3D = camera.board_frame()
	var span: float = camera.board_metres()
	if not _placed:
		frame = goal
		_metres = span
		_placed = true
	else:
		var glide: float = 1.0 - exp(-EASE * delta)
		frame = frame.interpolate_with(goal, glide)
		_metres = lerpf(_metres, span, glide)
	queue_redraw()
	pass

# Draws the board through the camera as a grid of small cells, fine enough that the texture
# follows the panel's perspective with no visible bend.
func _draw() -> void:
	var lens: Camera3D = get_viewport().get_camera_3d()
	if board == null or lens == null or not _placed:
		return
	var points: PackedVector2Array = []
	var marks: PackedVector2Array = []
	var tints: PackedColorArray = []
	for row: int in range(GRID.y + 1):
		for column: int in range(GRID.x + 1):
			var share: Vector2 = Vector2(float(column) / GRID.x, float(row) / GRID.y)
			var spot: Vector3 = _spot(share)
			if lens.is_position_behind(spot):
				return
			points.append(lens.unproject_position(spot))
			marks.append(share)
			tints.append(Color.WHITE)
	var corners: PackedInt32Array = []
	for row: int in range(GRID.y):
		for column: int in range(GRID.x):
			var top_left: int = row * (GRID.x + 1) + column
			var bottom_left: int = top_left + GRID.x + 1
			corners.append_array([top_left, top_left + 1, bottom_left + 1,
					top_left, bottom_left + 1, bottom_left])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), corners, points, tints,
			marks, PackedInt32Array(), PackedFloat32Array(), board.get_texture().get_rid())
	pass

# Carries the pointer onto the board where it falls on the panel, and offers the board every key
# and button first; whatever the board uses goes no further.
func _input(event: InputEvent) -> void:
	if not visible or not _placed or board == null:
		return
	var pointer: InputEventMouse = event as InputEventMouse
	if pointer == null:
		if event is InputEventKey or event is InputEventJoypadButton \
				or event is InputEventJoypadMotion or event is InputEventAction:
			board.push_input(event, true)
			if board.is_input_handled():
				get_viewport().set_input_as_handled()
		return
	var at: Vector2 = to_board(pointer.position)
	var on_board: bool = at.is_finite() and Rect2(Vector2.ZERO, board_size).has_point(at)
	if not on_board and not _pointed:
		return
	var carried: InputEventMouse = pointer.duplicate() as InputEventMouse
	carried.position = at if on_board else OFF_BOARD
	carried.global_position = carried.position
	_pointed = on_board
	board.push_input(carried, true)
	if on_board and board.is_input_handled():
		get_viewport().set_input_as_handled()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The point in the world a share of the way across and down the board stands at.
func _spot(share: Vector2) -> Vector3:
	var wide: Vector2 = Vector2(board_size) * _metres
	return frame.origin + frame.basis.x * share.x * wide.x - frame.basis.y * share.y * wide.y

# Renders the board at the window's own scale over the layout's, so a Retina or 4K screen draws
# its text as sharp as the rest of the interface; it is still laid out at `board_size`.
func _fit_board() -> void:
	if board == null:
		return
	var window: Window = get_window()
	var tall: float = float(window.size.y) if window != null else BASE_HEIGHT
	var sharpness: float = clampf(tall / BASE_HEIGHT, 1.0, SHARPEST)
	board.size = Vector2i(Vector2(board_size) * sharpness)
	board.size_2d_override = board_size
	board.size_2d_override_stretch = true
	pass
