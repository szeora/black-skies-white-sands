class_name EntityView
extends Node

# How one combatant looks on the field, apart from what it is: the body and its poses, the ring
# under it, the plate over it (the name, the Life line, under it a line with one icon for every
# element stack in the order they burst, and under that a line with a chip per Condition, each
# line kept to `PLATE_ROOM` however much is carried, MarkLine), the words it means to act on, the
# numbers that float off it, its flash, its fall, and turning and walking it. The
# Entity it belongs to holds the rules and the pools, hands itself over in setup(), and says when
# anything changed, which repaints the plate; nothing here changes the fight.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Glow { NONE, LIT, HOVER }

# -------------------------------------------------------------------------------------------------

const FLASH_TIME: float = 0.25
const SINK_TIME: float = 0.5
const POP_TIME: float = 0.75
const POP_RISE: float = 48.0
const POP_SIZE: int = 32
const POP_WIDE: float = 320.0
const PLATE_GAP: float = 12.0
const TURN_TIME: float = 0.3
const HOP_SHARE: float = 0.15
const HOP_LEAST: float = 0.5
const HOP_MOST: float = 1.5
const CHEST_SHARE: float = 0.6
const HEAD_SHARE: float = 0.9
const LAID_ALPHA: float = 0.45
const ICON_SIZE: float = 16.0
const DOT_SIZE: float = 10.0
const STACK_SIDES: Array[float] = [16.0, 12.0, 10.0, 8.0, 6.0]
const LETTER_LEAST: float = 12.0
const WIDE_GAP: int = 2
const TIGHT_GAP: int = 1
const TIGHT_UNDER: float = 10.0
const PLATE_ROOM: float = 184.0
const CHIP_HIGH: float = 22.0
const READY_POSES: Dictionary[Action.Pose, StringName] = {
	Action.Pose.AUTO: &"poise", Action.Pose.STRIKE: &"poise", Action.Pose.CAST: &"aim",
}
const ITEM_POSE: StringName = &"lantern"

const HURT_TINT: Color = Color(1.0, 0.4, 0.4)
const POP_TINT: Color = Color(1.0, 0.85, 0.4)
const CRIT_TINT: Color = Color(1.0, 0.55, 0.2)
const FELL_TINT: Color = Color(1.0, 0.35, 0.3)
const HEAL_TINT: Color = Color(0.5, 1.0, 0.6)
const ACT_TINT: Color = Color(1.0, 1.0, 1.0, 0.9)
const LIT_TINT: Color = Color(Palette.SORA, 0.55)
const HOVER_TINT: Color = Palette.SORA
const STATE_TINT: Color = Palette.DUSK
const UNHORSE_TIME: float = 1.0

# -------------------------------------------------------------------------------------------------

@onready var body: Avatar = %Body
@onready var ring: MeshInstance3D = %Ring
@onready var plate: VBoxContainer = %Plate
@onready var head: VBoxContainer = %Head
@onready var called: Label = %Called
@onready var health: ProgressBar = %Health
@onready var tally: Label = %Tally
@onready var intent: Label = %Intent
@onready var stacks: MarkLine = %Stacks
@onready var chips: MarkLine = %Chips

var entity: Entity = null
var quiet: bool = false

var _stride: Tween = null
var _turning: Tween = null
var _glow: Glow = Glow.NONE
var _acting: bool = false
var _halo: StandardMaterial3D = null
var _mark: TargetMark = null

# =================================================================================================
# METHODS
# =================================================================================================

# Takes the Entity this view draws: puts a Character's model on the body (a Nightmare's, in
# black), builds the ring's
# material and the target mark, gives the plate's two lines of marks the room they keep to,
# wires the plate as a target picker, and repaints on every change.
func setup(owner_entity: Entity) -> void:
	entity = owner_entity
	_wear()
	_halo = StandardMaterial3D.new()
	_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = _halo
	_mark = TargetMark.new()
	_mark.name = "Mark"
	add_child(_mark)
	stacks.room = PLATE_ROOM
	chips.room = PLATE_ROOM
	plate.mouse_entered.connect(func() -> void: entity.pointed.emit(entity))
	plate.gui_input.connect(_on_plate_input)
	entity.changed.connect(dress)
	_ring()
	pass

# Fits the body to what it now stands for: its model, facing its enemies' side, sized by its
# stature, the plate shown for a foe only, and repainted.
func refit() -> void:
	entity.rotation.y = -PI * 0.5 if entity.team == Entity.Team.ALLY else PI * 0.5
	_wear()
	body.scale = Vector3.ONE * entity.stature()
	ring.scale = Vector3(entity.stature(), 0.1, entity.stature())
	plate.visible = entity.team == Entity.Team.FOE
	dress()
	pass

# Eases the body around to face a point, doing nothing if it already does.
func turn_to(point: Vector3, time: float = TURN_TIME) -> void:
	var stage: Node3D = entity.get_parent_node_3d()
	var there: Vector3 = stage.to_local(point) if stage != null else point
	var here: Vector3 = stage.to_local(entity.global_position) if stage != null \
			else entity.global_position
	var way: Vector3 = Vector3(there.x - here.x, 0.0, there.z - here.z)
	if way.length() < 0.01:
		return
	var step: float = angle_difference(entity.rotation.y, atan2(-way.x, -way.z))
	if absf(step) < 0.01:
		return
	if _turning != null:
		_turning.kill()
	_turning = create_tween()
	_turning.tween_property(entity, "rotation:y", entity.rotation.y + step, time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_turning.tween_callback(_settle_ring)
	pass

# How the body is currently lit.
func glow() -> Glow:
	return _glow

# Whether the target mark is showing over the body's chest.
func marked() -> bool:
	return _mark != null and _mark.visible

# Walks the body to a point over a time, or puts it there at once when the time is zero, keeping
# its feet on whatever ground lies under it on the way, and does what it is asked to on arriving
# (`then`). A run it cuts short stops sprinting.
func stand_at(point: Vector3, time: float, then: Callable = Callable()) -> void:
	if _stride != null:
		_stride.kill()
		body.set_motion(Avatar.Motion.GROUND)
	if time <= 0.0:
		entity.global_position = point
		_settle_ring()
		if then.is_valid():
			then.call()
		return
	turn_to(point, minf(time, TURN_TIME))
	_stride = create_tween()
	_stride.tween_method(_stride_step.bind(entity.global_position, point), 0.0, 1.0, time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_stride.tween_callback(_settle_ring)
	if then.is_valid():
		_stride.tween_callback(then)
	pass

# -------------------------------------------------------------------------------------------------

# Runs the body to a point at an even pace over a time, sprinting and turned the way it goes,
# its feet on the ground all the way; a time of zero puts it there at once. An even pace, not
# stand_at()'s eased one, so a long run never outruns what the body takes for a teleport.
func run_to(point: Vector3, time: float) -> void:
	if time <= 0.0:
		stand_at(point, 0.0)
		return
	if _stride != null:
		_stride.kill()
	turn_to(point, minf(time, TURN_TIME))
	body.set_motion(Avatar.Motion.SPRINT)
	_stride = create_tween()
	_stride.tween_method(_stride_step.bind(entity.global_position, point), 0.0, 1.0, time)
	_stride.tween_callback(body.set_motion.bind(Avatar.Motion.GROUND))
	_stride.tween_callback(_settle_ring)
	pass

# Jumps the body to a point over a time without turning it, so one who jumps back from a blow
# keeps facing whom they struck: an arc `HOP_SHARE` of the way high, in the air's pose, landing on
# the ground there. A time of zero puts it there at once.
func hop_to(point: Vector3, time: float) -> void:
	if time <= 0.0:
		stand_at(point, 0.0)
		return
	if _stride != null:
		_stride.kill()
	var from: Vector3 = entity.global_position
	var high: float = clampf(Walker.flat(point - from).length() * HOP_SHARE, HOP_LEAST, HOP_MOST)
	body.set_motion(Avatar.Motion.AIR)
	_stride = create_tween()
	_stride.tween_method(_hop_step.bind(from, point, high), 0.0, 1.0, time)
	_stride.tween_callback(body.set_motion.bind(Avatar.Motion.GROUND))
	_stride.tween_callback(_settle_ring)
	pass

# Where the middle of the body is in the world, which is where what is thrown leaves it and lands.
func chest() -> Vector3:
	return entity.global_position + Vector3.UP * entity.height() * CHEST_SHARE

# -------------------------------------------------------------------------------------------------

# Plays the body's animation for an action and returns how long it runs.
func play_action(action: Action, order: Order = null) -> float:
	if action == null or not entity.alive():
		return 0.0
	return body.play_mood(Entity.mood_of(action, order))

# Plays the body's strike, whatever the action calls for, and returns how long it runs: a blow
# struck where the body already stands beside its target.
func strike() -> float:
	if not entity.alive():
		return 0.0
	return body.play_mood(&"strike")

# How long the body's animation for an action runs, playing nothing.
func action_time(action: Action, order: Order = null) -> float:
	if action == null or not entity.alive():
		return 0.0
	return body.mood_time(Entity.mood_of(action, order))

# Holds the body in the pose it readies an action with while the player aims it, looping —
# crouched to spring for a blow, a hand held out for a cast, the item held up for the Item — or
# lets it stand again with none.
func ready_for(action: Action) -> void:
	var pose: StringName = &""
	if action != null:
		pose = ITEM_POSE if action is Use else READY_POSES.get(action.pose, &"")
	body.rest(pose)
	pass

# Lights or unlights the ring under the body and the name on its plate.
func set_highlight(shine: Glow) -> void:
	if shine == _glow:
		return
	_glow = shine
	_ring()
	pass

# Marks this one as the one acting, which shows a white ring.
func act(on: bool) -> void:
	_acting = on
	_ring()
	pass

# Blinks the body a colour.
func flash(shade: Color) -> void:
	body.flash(shade)
	pass

# Floats a word or a number up off the body and fades it out.
func show_popup(text: String, shade: Color) -> void:
	var note: Label = Label.new()
	note.text = text
	note.modulate = shade
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.theme_type_variation = &"FloatingText"
	note.size = Vector2(POP_WIDE, float(POP_SIZE) * 1.5)
	note.position = _head() - Vector2(POP_WIDE * 0.5, note.size.y + PLATE_GAP)
	add_child(note)
	var drift: Tween = create_tween()
	drift.set_parallel(true)
	drift.tween_property(note, "position:y", note.position.y - POP_RISE, POP_TIME)
	drift.tween_property(note, "modulate:a", 0.0, POP_TIME)
	drift.chain().tween_callback(note.queue_free)
	pass

# The fall of a Nightmare or an enemy Character: a flash, a DOWN, and the body fading away.
func sink() -> void:
	flash(FELL_TINT)
	show_popup(tr("DOWN"), FELL_TINT)
	_lay_down_marks()
	var fall: Tween = create_tween()
	fall.tween_interval(FLASH_TIME)
	fall.tween_method(body.set_alpha, 1.0, 0.0, SINK_TIME)
	fall.tween_callback(entity.hide)
	pass

# A fallen body back on its feet and whole to the eye again: a creature called back, an ally
# raised.
func rise() -> void:
	entity.show()
	body.set_alpha(1.0)
	body.get_up(SINK_TIME)
	flash(HEAL_TINT)
	show_popup(tr("RETURNS"), HEAL_TINT)
	pass

# The fall of a companion: a flash, an UNCONSCIOUS, and the body toppling but staying.
func collapse() -> void:
	flash(FELL_TINT)
	show_popup(tr("UNCONSCIOUS"), FELL_TINT)
	_lay_down_marks()
	var fall: Tween = create_tween()
	fall.tween_interval(FLASH_TIME)
	fall.tween_callback(body.topple.bind(SINK_TIME))
	fall.tween_method(body.set_alpha, 1.0, LAID_ALPHA, SINK_TIME)
	pass

# Shows what this one means to do on its next turn over its plate, red when it means harm.
func intend(text: String, harmful: bool = false) -> void:
	intent.text = text
	intent.visible = not text.is_empty() and plate.visible
	intent.theme_type_variation = &"IntentHarm" if harmful else &"IntentAid"
	pass

# Strikes and holds the victory pose, for a fight won.
func cheer() -> void:
	body.celebrate()
	pass

# Repaints the plate: the name, the Life line, a line of one icon for every element stack, and
# under it a line of a chip per Condition, with its level when it is worn at one.
func dress() -> void:
	if body == null or entity == null:
		return
	body.set_tint(entity.tint())
	_show_states()
	called.text = entity.title()
	if entity.team == Entity.Team.ALLY:
		return
	health.max_value = maxi(entity.vitals().life, 1)
	health.value = entity.life
	tally.text = "%d / %d" % [entity.life, entity.vitals().life]
	Widgets.clear(stacks)
	Widgets.clear(chips)
	stacks.hide()
	chips.hide()
	if not entity.alive():
		return
	EntityView.mark_stacks(stacks, entity)
	EntityView.mark_conditions(chips, entity)
	pass

# Fills a line with a unit's element stacks: one icon a stack, never grouped, the stacks of one
# element together and the elements in the order they burst (GAME.md, Elements), all at the
# largest size, from `largest` down, at which they fit the line's room.
static func mark_stacks(line: MarkLine, unit: Entity, largest: float = ICON_SIZE) -> void:
	Widgets.clear(line)
	var count: int = 0
	for key: StringName in unit.stacks:
		count += unit.stacks[key]
	var side: float = largest
	for tried: float in STACK_SIDES:
		if tried > largest:
			continue
		side = tried
		line.gap = WIDE_GAP if tried >= TIGHT_UNDER else TIGHT_GAP
		if line.room <= 0.0 or count * tried + maxi(count - 1, 0) * line.gap <= line.room:
			break
	for key: StringName in unit.stacks:
		var kind: Element = Element.of(key)
		for index: int in range(unit.stacks[key]):
			line.add_child(EntityView.stack_icon(kind, unit.stacks[key], side))
	line.visible = count > 0
	pass

# Fills a line with what a unit wears: a chip for each state its archetype keeps (its mount's
# Life, its shape, whom its companion is set on), then one for every Condition, by name with its
# level; or, when those would not fit the line's room, every Condition in little (token()).
static func mark_conditions(line: MarkLine, unit: Entity) -> void:
	line.gap = WIDE_GAP
	for small: bool in [false, true]:
		Widgets.clear(line)
		for state: String in unit.states():
			line.add_child(EntityView.chip(state, STATE_TINT, ""))
		for one: Condition in unit.worn():
			var level: int = unit.level_of(one)
			var named: String = TranslationServer.translate(one.display_name)
			var worded: String = named if level <= 0 else "%s %d" % [named, level]
			var meaning: String = TranslationServer.translate(one.blurb)
			if small:
				line.add_child(EntityView.token(one, level, "%s: %s" % [worded, meaning]))
			else:
				line.add_child(EntityView.chip(worded, one.tint, meaning))
		if line.fits():
			break
	line.visible = line.get_child_count() > 0
	pass

# Fills a line with a unit's Conditions as bare discs of a side, each one's name and meaning on
# hover: the turn order's glance at them.
static func dot_conditions(line: MarkLine, unit: Entity, side: float) -> void:
	Widgets.clear(line)
	line.gap = WIDE_GAP
	for one: Condition in unit.worn():
		var level: int = unit.level_of(one)
		var named: String = TranslationServer.translate(one.display_name)
		line.add_child(Badge.of(one.tint, side, "", one.icon, "%s: %s" % [named if level <= 0
				else "%s %d" % [named, level], TranslationServer.translate(one.blurb)]))
	line.visible = line.get_child_count() > 0
	pass

# One stack's icon at a side: a disc in the element's colour, with its initial while there is
# room for one, a placeholder until the element's own icon is drawn (`Element.icon`), the
# element and its stacks on hover.
static func stack_icon(kind: Element, count: int, side: float = ICON_SIZE) -> Badge:
	var named: String = TranslationServer.translate(kind.display_name)
	return Badge.of(kind.tint, side, named.left(1) if side >= LETTER_LEAST else "", kind.icon,
			"%s %d: %s" % [named, count, TranslationServer.translate(kind.blurb)])

# One Condition in little, for a line too short for its chip: a badge of its colour with its
# initial (its own picture once `Condition.icon` is drawn), its level beside it, and its name and
# meaning on hover.
static func token(condition: Condition, level: int, meaning: String) -> HBoxContainer:
	var made: HBoxContainer = HBoxContainer.new()
	made.tooltip_text = meaning
	made.add_theme_constant_override(&"separation", TIGHT_GAP)
	var badge: Badge = Badge.of(condition.tint, ICON_SIZE,
			TranslationServer.translate(condition.display_name).left(1), condition.icon)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.add_child(badge)
	if level > 0:
		made.add_child(Widgets.text_in(str(level), &"Tally"))
	return made

# One small chip: a dot in a colour and a word, with its meaning on hover: a Condition, or a
# state an archetype keeps.
static func chip(text: String, shade: Color, meaning: String) -> PanelContainer:
	var made: PanelContainer = PanelContainer.new()
	made.theme_type_variation = &"Chip"
	made.tooltip_text = meaning
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 4)
	made.add_child(row)
	var dot: Badge = Badge.of(shade, DOT_SIZE)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(dot)
	row.add_child(Widgets.text_in(text, &"Tag"))
	return made

# =================================================================================================
# HOOKS
# =================================================================================================

# Keeps the plate and the intent over the body's head and the target mark on its
# chest, and hides them off-camera; and keeps the head turned toward what matters on the field.
func _process(_delta: float) -> void:
	if entity == null:
		return
	body.look_toward(_gaze_target())
	var camera: Camera3D = entity.get_viewport().get_camera_3d()
	var shown: bool = camera != null and entity.visible \
			and not camera.is_position_behind(entity.global_position)
	var mine: bool = entity.team == Entity.Team.FOE and entity.alive() and not quiet
	plate.visible = shown and mine
	intent.visible = shown and mine and not intent.text.is_empty()
	_mark.visible = shown and entity.alive() and _glow == Glow.HOVER
	if not shown:
		return
	if _mark.visible:
		_mark.position = camera.unproject_position(entity.global_position + Vector3.UP
				* entity.height() * CHEST_SHARE)
		_mark.hostile = entity.battle != null and entity.battle.controller.unit != null \
				and entity.hostile(entity.battle.controller.unit)
	var at: Vector2 = _head(camera)
	plate.size.y = 0.0
	plate.position = at - Vector2(plate.size.x * 0.5, plate.size.y + PLATE_GAP)
	intent.size = Vector2.ZERO
	intent.position = Vector2(at.x - intent.size.x * 0.5, plate.position.y - intent.size.y)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# What this body looks at on the field: whoever is acting, when it is not them; while they act,
# whomever they aim at; otherwise the nearest enemy standing. INF for nothing, or once fallen.
func _gaze_target() -> Vector3:
	var field: Battle = entity.battle
	if field == null or not entity.alive():
		return Vector3.INF
	var acting: Entity = field.cycle.current
	var seen: Entity = null
	if acting != null and acting != entity and acting.alive():
		seen = acting
	elif acting == entity and field.controller.unit == entity and field.controller.aimed != null \
			and field.controller.aimed != entity:
		seen = field.controller.aimed
	else:
		var nearest: float = INF
		for one: Entity in field.units():
			var gap: float = one.global_position.distance_to(entity.global_position)
			if one.alive() and one.hostile(entity) and gap < nearest:
				nearest = gap
				seen = one
	return seen.global_position + Vector3.UP * seen.height() * HEAD_SHARE if seen != null \
			else Vector3.INF

# A click on the plate picks this one as the target.
func _on_plate_input(event: InputEvent) -> void:
	var press: InputEventMouseButton = event as InputEventMouseButton
	if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
		entity.picked.emit(entity)
	pass

# Where the top of the body sits on screen. Callers already holding the camera pass it, since
# _process asks for it once a frame per body and looking it up again there is wasted.
func _head(camera: Camera3D = null) -> Vector2:
	var seat: Camera3D = camera if camera != null else entity.get_viewport().get_camera_3d()
	if seat == null:
		return Vector2.ZERO
	return seat.unproject_position(entity.global_position + Vector3.UP * entity.height())

# How far above the head the plate and the intent stand on screen, and how wide the wider of them
# is, in the interface's pixels; nothing for an ally, whose plate is not shown. The plate is
# counted with both its lines of marks, at their full room, whether it shows them or not: the
# camera frames by this, and so holds its shot as stacks and Conditions come and go.
func label_extent() -> Vector2:
	if entity == null or entity.team != Entity.Team.FOE:
		return Vector2.ZERO
	var between: float = float(plate.get_theme_constant(&"separation"))
	var high: float = head.size.y + ICON_SIZE + CHIP_HIGH + between * 2.0 + PLATE_GAP
	if not intent.text.is_empty():
		high += intent.size.y
	return Vector2(maxf(maxf(head.size.x, PLATE_ROOM), intent.size.x), high)

# One step of a walk: along the straight line between two points, and up or down with the ground
# under it.
func _stride_step(share: float, from: Vector3, to: Vector3) -> void:
	entity.global_position = GroundRay.point_below(entity.get_world_3d(), from.lerp(to, share))
	pass

# One step of a jump: along the straight line between two points, over the ground under it by
# an arc that is highest half way.
func _hop_step(share: float, from: Vector3, to: Vector3, high: float) -> void:
	var under: Vector3 = GroundRay.point_below(entity.get_world_3d(), from.lerp(to, share))
	entity.global_position = under + Vector3.UP * high * 4.0 * share * (1.0 - share)
	pass

# Tilts the ring under the body to lie on the ground it stands on, in the body's own frame.
func _settle_ring() -> void:
	if ring == null or not entity.is_inside_tree():
		return
	var facing: Vector3 = GroundRay.normal_below(entity.get_world_3d(), entity.global_position)
	var local: Vector3 = (entity.global_basis.inverse() * facing).normalized()
	ring.basis = Basis(Quaternion(Vector3.UP, local)) \
			* Basis.from_scale(Vector3(entity.stature(), 0.1, entity.stature()))
	pass

# Puts on the body the model of whatever the Entity stands for: a Character's, a Nightmare's (in
# black), or a summoned creature's (the characters' mannequin in the creature's own colour).
func _wear() -> void:
	body.shadowed = entity.nightmare != null
	body.flat = entity.summon != null
	if entity.character != null:
		body.wear(Avatar.model_for(entity.character))
	elif entity.summon != null:
		body.wear(load(Avatar.FEMALE_MODEL) as PackedScene)
	elif entity.nightmare != null:
		body.dress_nightmare(entity.nightmare)
	body.set_tint(entity.tint())
	pass

# Shows on the body what the Entity's archetype keeps: on its mount while it rides (the mount
# falling away when it is thrown), and in its beast's shape while it is shifted, never both: a
# shape gets down first.
func _show_states() -> void:
	var steed: Beast = entity.mount()
	if entity.astride() and steed != null:
		body.ride(steed)
	elif body.riding():
		if steed != null and entity.alive() and not entity.mounted:
			body.unhorse(UNHORSE_TIME)
		else:
			body.dismount()
	var worn: Shape = entity.shape()
	body.shift(worn.beast if entity.shifted and worn != null else null)
	pass

# Hides everything that marks a combatant on the field, once it has fallen.
func _lay_down_marks() -> void:
	set_highlight(Glow.NONE)
	act(false)
	intend("")
	pass

# Paints the ring under the body by what it is: hovered, lit, acting, or off; and the name on its
# plate with it.
func _ring() -> void:
	if _halo == null:
		return
	ring.visible = _acting or _glow != Glow.NONE
	if _glow == Glow.HOVER:
		_halo.albedo_color = HOVER_TINT
	elif _glow == Glow.LIT:
		_halo.albedo_color = LIT_TINT
	else:
		_halo.albedo_color = ACT_TINT
	called.theme_type_variation = &"PlateNameAimed" if _glow == Glow.HOVER \
			else (&"PlateNameLit" if _glow == Glow.LIT else &"PlateName")
	pass
