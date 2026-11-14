class_name SpellStudio
extends SubViewport

# Where a spell's picture is drawn from the spell itself (Roberto, November 2026: a spell's
# icon is a snippet of its actual effects, as the faces are drawn from the models, and shows
# every modification made to it). It is built as PortraitStudio is: one small viewport with a
# world of its own and a lens. A picture is asked for by anyone (`SpellStudio.picture_of()`)
# and given at once, blank until the studio has drawn it a few frames later, and it is the
# same picture for everyone who asks for the same plan, so nothing waits and whoever shows it
# is redrawn by the picture itself when it arrives.
#
# What it draws is the plan, staged in miniature with the looks the cast itself would use
# (SpellLookSet), in the plan's element with the heart left gold: every one of its first
# part where its shape stands it (`SpellShape.arrange()`, so three circles are three circles
# round a middle), as large as that part is, what flies shown a little way out; under each,
# the field of a part that stays and the vortex of one that draws foes in; on each, lesser,
# what the part ends in; and behind it, lesser, what it is made again as. The effects run a
# moment and one frame of them is kept. A plan is known by its signature
# (`SpellPlan.signature()`), which is everything about it, so a ring put on or a step moved is
# another picture. What has no look of its own (a quicker spell, an even blow) changes the
# signature and not what is seen.
#
# The studio stands under the tree's root, made the first time a picture is asked for, and
# outlasts every scene. With no screen to draw on (a headless run) it draws nothing and the
# pictures stay blank. The framing is a placeholder for Roberto to set.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SCENE: String = "res://interface/widgets/spell_studio.tscn"
const LOOKS: SpellLookSet = preload("res://world/magic/looks/set.tres")
const SIDE: int = 192
const SETTLE: int = 20
const KEPT_MOST: int = 64
const AHEAD: float = 3.0
const AFTER_SHARE: float = 0.6
const ECHO_SHARE: float = 0.7
const ECHO_BACK: float = 1.75
const ROOM: float = 1.1
const LEAST_REACH: float = 0.5
const EYE_WAY: Vector3 = Vector3(0.45, 0.8, 1.0)

# -------------------------------------------------------------------------------------------------

@onready var stage: Node3D = %Stage
@onready var camera: Camera3D = %Camera

static var _studio: SpellStudio = null

var _pictures: Dictionary[String, ImageTexture] = {}
var _asked: Array[String] = []
var _queue: Array[SpellPlan] = []
var _busy: bool = false
var _least: Vector3 = Vector3.INF
var _most: Vector3 = -Vector3.INF

# =================================================================================================
# METHODS
# =================================================================================================

# The picture of a plan: at once, blank until it has been drawn; none for a plan that is not
# sound.
static func picture_of(plan: SpellPlan) -> Texture2D:
	return SpellStudio.standing().ask(plan) if plan != null and plan.sound else null

# The studio, made and stood under the root the first time it is wanted.
static func standing() -> SpellStudio:
	if not is_instance_valid(_studio):
		_studio = (load(SCENE) as PackedScene).instantiate() as SpellStudio
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_studio)
	return _studio

# Gives the picture a plan is drawn into, asking for it to be drawn when it is the first
# time; the oldest picture is let go when there are too many.
func ask(plan: SpellPlan) -> ImageTexture:
	var key: String = plan.signature()
	if not _pictures.has(key):
		var blank: Image = Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
		_pictures[key] = ImageTexture.create_from_image(blank)
		_asked.append(key)
		_queue.append(plan)
		if _asked.size() > KEPT_MOST:
			_pictures.erase(_asked.pop_front())
	return _pictures[key]

# How many pictures wait to be drawn.
func pending() -> int:
	return _queue.size()

# Stages a plan as it is drawn, and says how many effects that took: every one of its first
# part, what lies under each and what each ends in, and what it is made again as.
func stage_plan(plan: SpellPlan) -> int:
	clear_stage()
	if plan == null or plan.root == null:
		return 0
	var from: Transform3D = Transform3D(Basis.IDENTITY, Vector3.UP * SpellBody.HIGH)
	_least = Vector3.INF
	_most = -Vector3.INF
	var staged: int = _stage_part(plan, plan.root, from, 1.0)
	for index: int in range(plan.root.echoes.size()):
		var back: Transform3D = from.translated(Vector3.BACK * ECHO_BACK * float(index + 1))
		staged += _stage_part(plan, plan.root.echoes[index], back, ECHO_SHARE)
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

# Draws through a pause, the Grimoire being where most pictures are asked for.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pass

# Draws the next picture that waits, one at a time; none with no screen to draw on.
func _process(_delta: float) -> void:
	if _busy or _queue.is_empty() or DisplayServer.get_name() == "headless":
		return
	_busy = true
	_draw_plan(_queue.pop_front())
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Stages a plan, lets its effects run a moment, draws one frame of them and puts that frame
# into the plan's picture.
func _draw_plan(plan: SpellPlan) -> void:
	stage_plan(plan)
	_frame()
	for frame: int in range(SETTLE):
		await get_tree().process_frame
	render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var drawn: Image = get_texture().get_image()
	var key: String = plan.signature()
	if drawn != null and not drawn.is_empty() and _pictures.has(key):
		drawn.convert(Image.FORMAT_RGBA8)
		if drawn.get_size() != Vector2i(SIDE, SIDE):
			drawn.resize(SIDE, SIDE)
		_pictures[key].update(drawn)
	clear_stage()
	_busy = false
	pass

# Stages one part at a share of its size, from where the spell comes: each of it where its
# shape stands it, what flies a little way out, with what lies under it and what it ends in.
# How many effects that took.
func _stage_part(plan: SpellPlan, part: SpellPart, from: Transform3D, share: float) -> int:
	var staged: int = 0
	for index: int in range(part.count):
		var at: Transform3D = part.shape.arrange(part, index, from, null)
		if part.shape.speed > 0.0:
			at.origin -= at.basis.z * minf(part.span(), AHEAD)
		var large: Vector3 = part.shape.form_size(part) * share
		staged += _show(plan, LOOKS.find(part.shape.look), at, large)
		staged += _show(plan, plan.element.flourish, at, large)
		_hold(at * (part.shape.form_middle(part) * share), part.shape.form_reach(part) * share)
		if part.linger > 0.0:
			staged += _show(plan, LOOKS.find(SpellBody.FIELD), at,
					Vector3.ONE * part.linger_radius() * share)
			_hold(at.origin, Vector3.ONE * part.linger_radius() * share)
		if part.draw > 0.0:
			staged += _show(plan, LOOKS.find(SpellLook.VORTEX), at,
					Vector3.ONE * part.draw_reach * share)
			_hold(at.origin, Vector3.ONE * part.draw_reach * share)
		for next: SpellPart in part.after:
			for place: int in range(next.count):
				var then: Transform3D = next.shape.arrange(next, place, at, null)
				staged += _show(plan, LOOKS.find(next.shape.look), then,
						next.shape.form_size(next) * share * AFTER_SHARE)
				_hold(then.origin, next.shape.form_reach(next) * share * AFTER_SHARE)
	return staged

# Widens what the lens must hold to take in something that reaches so far from a point.
func _hold(middle: Vector3, reach: Vector3) -> void:
	var far: float = maxf(maxf(absf(reach.x), absf(reach.z)), LEAST_REACH)
	_least = _least.min(middle - Vector3(far, far * 0.25, far))
	_most = _most.max(middle + Vector3(far, far * 0.25, far))
	pass

# Puts one effect on the stage at a place and a size, in the plan's element with its heart
# left gold, on the ground if it is one that lies there. Nothing for no scene; 1 for an
# effect staged.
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
	return 1

# Sets the lens to hold everything staged, seen from above and a little to one side.
func _frame() -> void:
	var middle: Vector3 = (_least + _most) * 0.5
	var across: Vector3 = _most - _least
	var reach: float = maxf(maxf(across.x, across.z) * 0.5, LEAST_REACH) * ROOM
	var back: float = reach / tan(deg_to_rad(camera.fov) * 0.5)
	camera.look_at_from_position(middle + EYE_WAY.normalized() * back, middle)
	camera.far = back + reach * 2.0
	pass
