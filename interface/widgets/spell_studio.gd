class_name SpellStudio
extends SubViewport

# Where a spell's picture is drawn from the spell itself (Roberto, November 2026: a spell's
# icon is a snippet of its actual effects, as the faces are drawn from the models, and shows
# every modification made to it). It is built as PortraitStudio is: a small viewport with a
# world of its own and a lens. A picture is asked for by anyone (`SpellStudio.picture_of()`)
# and given at once, blank until a studio has drawn it, and it is the same picture for
# everyone who asks for the same plan, so nothing waits and whoever shows it is redrawn by the
# picture itself when it arrives.
#
# What it draws is the plan, staged in miniature with the looks the cast itself would use
# (SpellLookSet), in the plan's element with the heart left gold: every one of its first
# part where its shape stands it (`SpellShape.arrange()`, so three circles are three circles
# round a middle), as large as that part is, what flies shown a little way out; under each,
# the field of a part that stays and the vortex of one that draws foes in; on each, lesser,
# what the part ends in; and behind it, lesser, what it is made again as. A plan is known by
# its signature (`SpellPlan.signature()`), which is everything about it, so a ring put on or a
# step moved is another picture. What has no look of its own (a quicker spell, an even blow)
# changes the signature and not what is seen.
#
# **A picture takes a frame or two** (Roberto, November 2026: the pictures took too long to
# reach the HUD, 84 frames for its four): every effect staged is held still at a moment of its
# life (`Effect.hold_at()`, its particles run on to it at once) where a third of a second of it
# used to be waited out, and several studios draw at once (`POOL`), so the HUD's four arrive
# together. A short effect is held halfway through its life, where waiting had let it end
# before the picture was taken. The studios stand under the tree's root, made the first time a
# picture is asked for, and outlast every scene. With no screen to draw on (a headless run)
# they draw nothing and the pictures stay blank. The framing and the moment are placeholders
# for Roberto to set.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SCENE: String = "res://interface/widgets/spell_studio.tscn"
const LOOKS: SpellLookSet = preload("res://world/magic/looks/set.tres")
const SIDE: int = 192
const POOL: int = 4
const HELD_AGE: float = 0.35
const SHORT_SHARE: float = 0.5
const KEY: StringName = &"spell_picture"
const KEPT_MOST: int = 64
const AHEAD: float = 3.0
const AFTER_SHARE: float = 0.6
const AGAIN_BACK: float = 1.75
const ROOM: float = 1.1
const LEAST_REACH: float = 0.5
const EYE_WAY: Vector3 = Vector3(0.45, 0.8, 1.0)

# -------------------------------------------------------------------------------------------------

@onready var stage: Node3D = %Stage
@onready var camera: Camera3D = %Camera

static var _studios: Array[SpellStudio] = []
static var _pictures: Dictionary[String, ImageTexture] = {}
static var _asked: Array[String] = []
static var _queue: Array[SpellPlan] = []
static var _drawing: Dictionary[String, bool] = {}

var _busy: bool = false
var _least: Vector3 = Vector3.INF
var _most: Vector3 = -Vector3.INF

# =================================================================================================
# METHODS
# =================================================================================================

# The picture of a plan: at once, blank until it has been drawn; none for a plan that is not
# sound. The first picture asked for has the studios made.
static func picture_of(plan: SpellPlan) -> Texture2D:
	if plan == null or not plan.sound:
		return null
	SpellStudio.standing()
	var key: String = plan.signature()
	if not _pictures.has(key):
		var blank: ImageTexture = ImageTexture.create_from_image(
				Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8))
		blank.set_meta(KEY, key)
		_pictures[key] = blank
		_asked.append(key)
		_queue.append(plan)
		_drawing[key] = true
		if _asked.size() > KEPT_MOST:
			_pictures.erase(_asked.pop_front())
	return _pictures[key]

# The first of the studios, all of them made and stood under the root the first time any is
# wanted.
static func standing() -> SpellStudio:
	if _studios.is_empty() or not is_instance_valid(_studios[0]):
		_studios.clear()
		var root: Window = (Engine.get_main_loop() as SceneTree).root
		for index: int in range(POOL):
			var made: SpellStudio = (load(SCENE) as PackedScene).instantiate() as SpellStudio
			root.add_child.call_deferred(made)
			_studios.append(made)
	return _studios[0]

# How many pictures wait to be drawn or are being drawn.
static func waiting() -> int:
	return _drawing.size()

# Whether a picture the studio gave has been drawn into.
static func drawn(picture: Texture2D) -> bool:
	return picture != null and not _drawing.has(str(picture.get_meta(KEY, "")))

# Stages a plan as it is drawn, every effect held at its moment, and says how many effects that
# took: every one of its first part, what lies under each and what each ends in, the one the
# several become where they meet, and, behind, each making of it again.
func stage_plan(plan: SpellPlan) -> int:
	clear_stage()
	if plan == null or plan.root == null:
		return 0
	var from: Transform3D = Transform3D(Basis.IDENTITY, Vector3.UP * SpellBody.HIGH)
	_least = Vector3.INF
	_most = -Vector3.INF
	var staged: int = _stage_part(plan, plan.root, from, 1.0)
	for making: int in range(1, plan.root.again + 1):
		var back: Transform3D = from.translated(Vector3.BACK * AGAIN_BACK * float(making))
		staged += _stage_part(plan, plan.root, back, plan.root.again_strength(making))
	return staged

# Takes everything off the stage.
func clear_stage() -> void:
	for child: Node in stage.get_children():
		stage.remove_child(child)
		child.queue_free()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Draws through a pause, the Grimoire being where most pictures are asked for, and draws its
# lens and what it stages where they are set: nothing in it is moved by physics, and a lens
# eased between physics ticks would frame the picture before from where it stood for it.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pass

# Takes the next picture that waits, when this studio is free; none with no screen to draw on.
func _process(_delta: float) -> void:
	if _busy or _queue.is_empty() or DisplayServer.get_name() == "headless":
		return
	_busy = true
	_draw_plan(_queue.pop_front())
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Stages a plan held still, lets it be drawn once, and puts that frame into the plan's picture.
func _draw_plan(plan: SpellPlan) -> void:
	var key: String = plan.signature()
	render_target_update_mode = SubViewport.UPDATE_ONCE
	stage_plan(plan)
	_frame()
	await RenderingServer.frame_post_draw
	var drawn_now: Image = get_texture().get_image()
	if drawn_now != null and not drawn_now.is_empty() and _pictures.has(key):
		drawn_now.convert(Image.FORMAT_RGBA8)
		if drawn_now.get_size() != Vector2i(SIDE, SIDE):
			drawn_now.resize(SIDE, SIDE)
		_pictures[key].update(drawn_now)
	_drawing.erase(key)
	clear_stage()
	_busy = false
	pass

# Stages one part at a share of its size, from where the spell comes: each of it as the pieces
# its shape draws it as (a beam that bends, two), what flies a little way out, with what lies
# under it and what it ends in, unless it is one of several that join, which end in the one
# they become, staged where they meet (from the hand, for a held shape). How many effects that
# took.
func _stage_part(plan: SpellPlan, part: SpellPart, from: Transform3D, share: float) -> int:
	var staged: int = 0
	for index: int in range(part.count):
		var at: Transform3D = part.shape.arrange(part, index, from, null)
		if part.shape.speed > 0.0:
			at.origin -= at.basis.z * minf(part.span(), AHEAD)
		for piece: Transform3D in part.shape.pieces(part, index, from):
			var stood: Transform3D = Transform3D(piece.basis.orthonormalized(), piece.origin)
			if part.shape.speed > 0.0:
				stood.origin = at.origin
			var large: Vector3 = piece.basis.get_scale() * share
			staged += _show(plan, LOOKS.find(part.shape.look), stood, large)
			staged += _show(plan, plan.element.flourish, stood, large)
		if part.joins != null:
			continue
		if part.linger > 0.0 and not part.shape.stays_as_itself():
			staged += _show(plan, LOOKS.find(SpellBody.FIELD), at,
					Vector3.ONE * part.linger_radius() * share)
		if part.draw > 0.0:
			staged += _show(plan, LOOKS.find(SpellLook.VORTEX), at,
					Vector3.ONE * part.draw_reach * share)
		for next: SpellPart in part.after:
			for place: int in range(next.count):
				var then: Transform3D = next.shape.arrange(next, place, at, null)
				staged += _show(plan, LOOKS.find(next.shape.look), then,
						next.shape.form_size(next) * share * AFTER_SHARE)
	if part.joins != null:
		var meeting: Transform3D = from if part.joins.shape.held else Transform3D(from.basis,
				part.shape.meeting_point(part, from, null))
		staged += _stage_part(plan, part.joins, meeting, share)
	return staged

# Widens what the lens must hold to take in everything of an effect that is drawn as it is held:
# the box of each of its meshes, where it stands and as large as it is at that moment.
func _hold(made: Effect) -> void:
	for found: Node in made.find_children("*", "MeshInstance3D", true, false):
		var shown: MeshInstance3D = found as MeshInstance3D
		if shown.mesh == null or not shown.is_visible_in_tree():
			continue
		var box: AABB = shown.global_transform * shown.get_aabb()
		_least = _least.min(box.position)
		_most = _most.max(box.end)
	pass

# Puts one effect on the stage at a place and a size, in the plan's element with its heart
# left gold, on the ground if it is one that lies there, and holds it still at its moment: a
# third of a second into one that lasts, halfway through one that is soon over. Nothing for no
# scene; 1 for an effect staged.
func _show(plan: SpellPlan, scene: PackedScene, at: Transform3D, large: Vector3) -> int:
	if scene == null:
		return 0
	var made: Effect = scene.instantiate() as Effect
	stage.add_child(made)
	var stood: Transform3D = Transform3D(Basis.IDENTITY, Vector3(at.origin.x, 0.0,
			at.origin.z)) if made.grounded else at
	made.transform = stood
	made.scale = large
	var rune: SpellElement = SpellPlan.RUNE
	made.heart(rune.core, rune.body, rune.shade)
	made.tint(plan.element.core, plan.element.body, plan.element.shade, plan.element.light)
	made.hold_at(HELD_AGE if made.sustained else minf(HELD_AGE, made.time * SHORT_SHARE))
	_hold(made)
	return 1

# Sets the lens to hold everything staged, seen from above and a little to one side: as close
# as it can stand with every corner of what it must hold inside its view, a corner nearer the
# lens needing more room since it is drawn larger.
func _frame() -> void:
	if not _least.is_finite():
		_least = -Vector3.ONE * LEAST_REACH
		_most = Vector3.ONE * LEAST_REACH
	var middle: Vector3 = (_least + _most) * 0.5
	var way: Vector3 = EYE_WAY.normalized()
	var facing: Basis = Basis.looking_at(-way)
	var slope: float = tan(deg_to_rad(camera.fov) * 0.5)
	var back: float = LEAST_REACH / slope
	for corner: int in range(8):
		var off: Vector3 = Vector3(_most.x if (corner & 1) != 0 else _least.x,
				_most.y if (corner & 2) != 0 else _least.y,
				_most.z if (corner & 4) != 0 else _least.z) - middle
		var side: float = maxf(absf(off.dot(facing.x)), absf(off.dot(facing.y))) * ROOM
		back = maxf(back, off.dot(way) + side / slope)
	camera.look_at_from_position(middle + way * back, middle)
	camera.far = back + (_most - _least).length()
	pass
