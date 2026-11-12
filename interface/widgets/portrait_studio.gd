class_name PortraitStudio
extends SubViewport

# Where a Character's face is drawn from their model (Roberto, November 2026: faces rendered
# from the models, on the roster and on the HUD, so that they follow whatever the model
# becomes): one small viewport with a world of its own, a body standing in it and a lens on
# its head. A face is asked for by anyone (`PortraitStudio.face_of()`) and given at once as a
# picture that is blank until the studio has drawn it, a face a few frames, and is the same
# picture for everyone who asks: so nothing waits, and whoever shows it is redrawn by the
# picture itself when it arrives. A Character whose look changes (`Character.look_changed`)
# is drawn again into the picture already given out.
#
# The studio stands under the tree's root, made the first time a face is asked for, and
# outlasts every scene. With no screen to draw on (a headless run) it draws nothing, and the
# faces stay blank. The framing and the light are placeholders for Roberto to set.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SCENE: String = "res://interface/widgets/portrait_studio.tscn"
const SIDE: int = 192
const SETTLE: int = 3
const TURN: float = 14.0

# -------------------------------------------------------------------------------------------------

@export var eye: Vector3 = Vector3(0.0, 1.6, 1.0)
@export var aim: Vector3 = Vector3(0.0, 1.57, 0.0)

# -------------------------------------------------------------------------------------------------

@onready var avatar: Avatar = %Avatar
@onready var camera: Camera3D = %Camera

static var _studio: PortraitStudio = null

var _faces: Dictionary[String, ImageTexture] = {}
var _queue: Array[Character] = []
var _busy: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# A Character's face: a picture at once, blank until it has been drawn.
static func face_of(one: Character) -> Texture2D:
	return PortraitStudio.standing().ask(one) if one != null else null

# The studio, made and stood under the root the first time it is wanted.
static func standing() -> PortraitStudio:
	if not is_instance_valid(_studio):
		_studio = (load(SCENE) as PackedScene).instantiate() as PortraitStudio
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_studio)
	return _studio

# Gives the picture a Character's face is drawn into, asking for it to be drawn when it is
# the first time.
func ask(one: Character) -> ImageTexture:
	var key: String = key_of(one)
	if not _faces.has(key):
		var blank: Image = Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
		_faces[key] = ImageTexture.create_from_image(blank)
		_queue.append(one)
	if not one.look_changed.is_connected(redraw):
		one.look_changed.connect(redraw.bind(one))
	return _faces[key]

# Asks for a Character's face to be drawn again, into the picture already given out.
func redraw(one: Character) -> void:
	if one != null and not _queue.has(one):
		_queue.append(one)
	pass

# What a face is kept under: who they are and the model they are drawn with.
func key_of(one: Character) -> String:
	var model: PackedScene = Avatar.model_for(one)
	return "%s|%s|%s" % [one.id, model.resource_path if model != null else "", one.tint()]

# How many faces wait to be drawn.
func pending() -> int:
	return _queue.size()

# =================================================================================================
# HOOKS
# =================================================================================================

# Draws through a pause, the menus being where most faces are asked for; and keeps the body
# still until there is a face to draw.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	avatar.process_mode = Node.PROCESS_MODE_DISABLED
	camera.look_at_from_position(eye, aim)
	pass

# Draws the next face that waits, one at a time; none with no screen to draw on.
func _process(_delta: float) -> void:
	if _busy or _queue.is_empty() or DisplayServer.get_name() == "headless":
		return
	_busy = true
	_draw_face(_queue.pop_front())
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Dresses the body as a Character, lets its pose settle, draws one frame of it and puts that
# frame into the Character's picture.
func _draw_face(one: Character) -> void:
	avatar.process_mode = Node.PROCESS_MODE_INHERIT
	avatar.dress(one)
	avatar.rotation.y = PI + deg_to_rad(TURN)
	for frame: int in range(SETTLE):
		await get_tree().process_frame
	render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var drawn: Image = get_texture().get_image()
	var key: String = key_of(one)
	if drawn != null and not drawn.is_empty() and _faces.has(key):
		drawn.convert(Image.FORMAT_RGBA8)
		if drawn.get_size() != Vector2i(SIDE, SIDE):
			drawn.resize(SIDE, SIDE)
		_faces[key].update(drawn)
	avatar.process_mode = Node.PROCESS_MODE_DISABLED
	_busy = false
	pass
