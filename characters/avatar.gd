class_name Avatar
extends Node3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Motion { GROUND, SPRINT, DASH, AIR, SLIDE, SWIM, CROUCH }

# -------------------------------------------------------------------------------------------------

const GROUP: StringName = &"avatars"
const INTERESTS: StringName = &"gaze_interests"
const INTEREST_HEIGHT: float = 1.5
const FEET: Array[StringName] = [&"LeftFoot", &"LeftToes", &"RightFoot", &"RightToes"]
const SHOULDERS: Array[StringName] = [&"LeftUpperArm", &"RightUpperArm"]
const LIMBS: Array[StringName] = [&"LeftFoot", &"RightFoot", &"LeftLowerLeg", &"RightLowerLeg",
		&"Hips", &"LeftHand", &"RightHand"]
const FLASH_TIME: float = 0.25
const LIE_HEIGHT: float = 0.4
const STAND_HEIGHT: float = 0.9
const REACT_TIME: float = 0.25
const HOP: float = 0.2
const NOD: float = 0.2
const SHUDDER: float = 0.12
const LUNGE_TIME: float = 0.75
const CAST_TIME: float = 1.0
const ACT_TIME: float = 0.5
const STEP_TIME: float = 0.25
const LUNGE: float = 0.6
const RISE: float = 0.5
const FLASH_GLOW: float = 2.0
const SADDLE_ASIDE: float = 1.4
const RIM: ShaderMaterial = preload("res://characters/rim.tres")
const WET: ShaderMaterial = preload("res://characters/wet.tres")
const MIST: PackedScene = preload("res://world/effects/mist_puff.tscn")
const MIST_HEIGHT: float = 0.5

# -------------------------------------------------------------------------------------------------

const FEMALE_MODEL: String = "res://assets/models/mixamo/xbot.glb"
const MALE_MODEL: String = "res://assets/models/mixamo/ybot.fbx"
const MOVES_FROM: String = FEMALE_MODEL
const MOVES_FOLDER: String = "res://assets/models/mixamo/moves/"
const LIBRARIES: Array[String] = ["res://assets/models/moves/universal_animation_library.glb",
		"res://assets/models/moves/universal_animation_library_2.glb"]
const MOVES: StringName = &"moves"
const CLIPS: Dictionary[StringName, StringName] = {
	&"jump_start": &"Jump_Start", &"jump": &"Jump", &"jump_land": &"Jump_Land",
	&"slide_start": &"Slide_Start", &"slide": &"Slide", &"slide_end": &"Slide_Exit",
	&"swim": &"Swim_Fwd", &"tread": &"Swim_Idle", &"wait": &"Idle_FoldArms",
	&"squat": &"Crouch_Idle", &"guard": &"Sword_Idle", &"shield": &"Idle_Shield",
	&"poise": &"Sword_Block", &"channel": &"Spell_Simple_Idle", &"lantern": &"Idle_Lantern",
	&"kneel": &"Fixing_Kneeling", &"torch": &"Idle_Torch", &"strike": &"Sword_Attack",
	&"cast": &"Spell_Simple_Shoot", &"fall": &"Death01", &"aim": &"Pistol_Aim_Neutral",
	&"dash": &"Shield_Dash_RM", &"sprint": &"Sprint", &"ride": &"Driving",
	&"victory": &"Dance", &"mount": &"Sitting_Enter", &"dismount": &"Sitting_Exit",
	&"air_jump": &"NinjaJump_Start", &"wall_kick": &"NinjaJump_Start", &"air_dash": &"Roll",
	&"dash_jump": &"Jump_Start", &"combo_1": &"Sword_Regular_A", &"combo_2": &"Sword_Regular_B",
	&"combo_3": &"Sword_Regular_C", &"lunge": &"Sword_Dash_RM", &"jump_attack": &"Sword_Attack",
	&"run_attack": &"Sword_Regular_C", &"slide_attack": &"Sword_Regular_A", &"hit": &"Hit_Chest",
	&"punch_jab": &"Punch_Jab", &"punch_cross": &"Punch_Cross", &"punch_hook": &"Melee_Hook",
	&"creep": &"Crouch_Fwd", &"mantle": &"NinjaJump_Land",
}
const BLEND_TIME: float = 0.2
const WALK_FROM: float = 0.3
const RUN_FROM: float = 3.2
const WALK_PACE: float = 1.4
const RUN_PACE: float = 4.2
const SPRINT_PACE: float = 5.25
const DASH_RATE: float = 1.5
const PACE_EASE: float = 8.0
const LEAP: float = 40.0
const LYING: float = 0.25
const STEEL: Color = Color(0.8, 0.82, 0.86)
const STEEL_TINT: float = 0.45
const STEEL_METAL: float = 0.85
const STEEL_GLOSS: float = 0.36
const LEATHER_SHADE: float = 0.3
const LEATHER_ROUGH: float = 0.75
const JOINTS_UNDER: float = 0.2
const SHADOW: Color = Color(0.03, 0.03, 0.04)
const SHADOW_HUE: float = 0.05
const SHADOW_JOINTS: float = 0.5
const FLAT_JOINTS: float = 0.55
const HIPS: StringName = &"Hips"
const HAND: StringName = &"RightHand"
const FLOAT_EASE: float = 4.0
const SWIM_PITCH: float = 1.3
const SWIM_TIP: float = 0.4
const SWIM_BOB: float = 0.05
const SWIM_BOB_RATE: float = 2.2
const SWIM_STROKE: float = 0.7
const STROKE_SINK: float = 0.7
const TREAD_SINK: float = 1.2
const SHOULDER_CLEAR: float = 0.16
const LAND_RATE: float = 1.8
const CLIMB_LEAN: float = 0.35
const DESCENT_LEAN: float = -0.2
const LEAN_EASE: float = 6.0
const RESTING: Array[StringName] = [&"wait", &"squat", &"guard", &"shield", &"poise", &"channel",
		&"lantern", &"kneel", &"torch", &"aim"]
const REACT_CLIPS: Dictionary[StringName, StringName] = {
	&"glad": &"cheer", &"grim": &"headShake",
}

# -------------------------------------------------------------------------------------------------

@export var tint: Color = Color(0.6, 0.6, 0.6)
@export var shadowed: bool = false
@export var flat: bool = false

# -------------------------------------------------------------------------------------------------

@onready var shape: MeshInstance3D = %Shape
@onready var nose: MeshInstance3D = %Nose

var model: Node3D = null
var steed: Creature = null
var form: Creature = null
var wetness: float = 0.0
var surface: float = -INF
var wet_line: float = 0.0
var motion: Motion = Motion.GROUND
var grade: float = 0.0

var _worn: PackedScene = null
var _wanted: PackedScene = null
var _skin: StandardMaterial3D = null
var _overlay: ShaderMaterial = null
var _wet: ShaderMaterial = null
var _faded: float = 1.0
var _paints: Array[BaseMaterial3D] = []
var _colours: Array[Color] = []
var _meshes: Array[GeometryInstance3D] = []
var _player: AnimationPlayer = null
var _pace: float = 0.0
var _last: Vector3 = Vector3.INF
var _busy: bool = false
var _flare: Color = Color.BLACK
var _mannequin: bool = false
var _swimming: bool = false
var _skeleton: Skeleton3D = null
var _feet: PackedInt32Array = PackedInt32Array()
var _limbs: PackedInt32Array = PackedInt32Array()
var _shoulders: PackedInt32Array = PackedInt32Array()
var _bob: float = 0.0
var _lean: LeanModifier = null
var _gaze: GazeModifier = null
var _astride: RideModifier = null
var _alighting: Creature = null
var _climb: float = 1.0
var _hips: int = -1
var _gazing_at: Vector3 = Vector3.INF
var _sunk: float = 0.0
var _settling: bool = false
var _gestures: int = 0
var _act: int = -1
var _action: ActionModifier = null
var _hand: BoneAttachment3D = null
var _held_scene: PackedScene = null
var _held_size: float = 1.0
var _held_turn: Vector3 = Vector3.ZERO
var _resting: StringName = &""

static var _moves: AnimationLibrary = null

# =================================================================================================
# METHODS
# =================================================================================================

# The model a Character is drawn with: their own once they have one, otherwise the Mixamo
# mannequin for their gender, X Bot standing in for Y Bot until its file is dropped in.
static func model_for(one: Character) -> PackedScene:
	if one == null:
		return null
	if one.model != null:
		return one.model
	var path: String = MALE_MODEL if one.gender == Character.Gender.MALE \
			and ResourceLoader.exists(MALE_MODEL) else FEMALE_MODEL
	return load(path) as PackedScene

# Turns the head toward a point in the world, as far as a neck will go, easing there; INF lets it
# settle back to straight ahead.
func look_toward(point: Vector3) -> void:
	_gazing_at = point
	if _gaze != null:
		_gaze.target = point
	pass

# Where others look when they glance at this body: about its eyes, by its size.
func gaze_point() -> Vector3:
	return global_position + Vector3.UP * INTEREST_HEIGHT * scale.y

# The model a Nightmare is drawn with: its own once it has one, otherwise Y Bot (X Bot until Y
# Bot's file is dropped in), which is drawn in black.
static func model_for_nightmare(beast: Nightmare) -> PackedScene:
	if beast == null:
		return null
	if beast.model != null:
		return beast.model
	return load(MALE_MODEL if ResourceLoader.exists(MALE_MODEL) else FEMALE_MODEL) as PackedScene

# Dresses the body as a Nightmare: its model, a mannequin drawn in black with only a breath of
# its own colour. (The night's smoke that rose off it is gone: Roberto, November 2026.)
func dress_nightmare(beast: Nightmare) -> void:
	shadowed = true
	wear(Avatar.model_for_nightmare(beast))
	set_tint(beast.tint if beast != null else tint)
	pass

# Dresses the body as a Character: their model, painted their colour.
func dress(one: Character) -> void:
	wear(Avatar.model_for(one))
	set_tint(one.tint() if one != null else tint)
	pass

# Puts a model on the body in place of the capsule, or takes it off again with none.
func wear(scene: PackedScene) -> void:
	if not is_node_ready():
		_wanted = scene
		return
	if scene == _worn:
		return
	_worn = scene
	if model != null:
		remove_child(model)
		model.queue_free()
		model = null
	_paints.clear()
	_colours.clear()
	_meshes.clear()
	_player = null
	_skeleton = null
	_lean = null
	_gaze = null
	_action = null
	_astride = null
	_hips = -1
	_feet = PackedInt32Array()
	_limbs = PackedInt32Array()
	_shoulders = PackedInt32Array()
	_busy = false
	shape.visible = scene == null
	if scene == null:
		return
	_mannequin = scene.resource_path in [FEMALE_MODEL, MALE_MODEL]
	var figure: Node3D = scene.instantiate() as Node3D
	figure.rotation.y = PI
	model = Node3D.new()
	model.name = "Model"
	model.add_child(figure)
	add_child(model)
	_take_materials(figure)
	_player = _animator(figure)
	_find_feet(figure)
	if _skeleton != null:
		_action = ActionModifier.new()
		_action.name = "Action"
		_skeleton.add_child(_action)
		_lean = LeanModifier.new()
		_lean.name = "Lean"
		_skeleton.add_child(_lean)
		_gaze = GazeModifier.new()
		_gaze.name = "Gaze"
		_gaze.target = _gazing_at
		_skeleton.add_child(_gaze)
	_apply_colours()
	set_alpha(_faded)
	_hand = null
	hold(_held_scene, _held_size, _held_turn)
	_pace = 0.0
	_last = Vector3.INF
	if steed != null:
		_saddle()
	model.visible = form == null
	_stride()
	pass

# Puts the body on a mount, or takes it off one with none: the mount stands under it, walking and
# galloping by its own pace, and the body sits astride it, reins in hand, riding its gait.
func ride(kind: Beast) -> void:
	if kind == null:
		dismount()
		return
	if steed != null and steed.beast == kind:
		return
	dismount()
	steed = Creature.new()
	steed.name = "Steed"
	add_child(steed)
	steed.wear(kind)
	steed.set_alpha(_faded)
	_saddle()
	pass

# Takes the body off its mount, which goes, and stands it on its own feet again.
func dismount() -> void:
	if steed == null:
		return
	remove_child(steed)
	steed.queue_free()
	steed = null
	if _astride != null:
		_astride.queue_free()
		_astride = null
	if model != null:
		model.position = Vector3.ZERO
	pass

# Throws the body from its mount: the mount falls where it stood, staying there whatever the
# body does next, and fades over a time, and the body stands on its own feet.
func unhorse(time: float) -> void:
	if steed == null:
		return
	var fallen: Creature = steed
	steed = null
	if _astride != null:
		_astride.queue_free()
		_astride = null
	if model != null:
		model.position = Vector3.ZERO
	var where: Transform3D = fallen.global_transform
	fallen.top_level = true
	fallen.global_transform = where
	fallen.fall()
	var fade: Tween = fallen.create_tween()
	fade.tween_interval(time)
	fade.tween_method(fallen.set_alpha, _faded, 0.0, time)
	fade.tween_callback(fallen.queue_free)
	pass

# Climbs the body down from its mount over a time, the mount stepping out from under it to its
# side, and lets the mount go into the world for its owner to keep or dismiss. The rider ends
# on their own feet. Returns the mount, or null when the body was not on one.
func alight(time: float) -> Creature:
	if steed == null:
		return null
	var horse: Creature = steed
	steed = null
	_alighting = horse
	_mount_gesture(&"dismount", time)
	var where: Transform3D = horse.global_transform
	horse.top_level = true
	horse.global_transform = where
	_climb = 1.0
	var aside: Vector3 = global_basis.x.normalized() * SADDLE_ASIDE
	var climb: Tween = create_tween()
	climb.tween_property(self, "_climb", 0.0, time).set_trans(Tween.TRANS_SINE)
	climb.tween_callback(_on_alighted)
	horse.create_tween().tween_property(horse, "global_position", where.origin + aside, time) \
			.set_trans(Tween.TRANS_SINE)
	return horse

# Climbs the body up onto a mount standing beside it over a time: the mount comes in under it and
# the body rises into the saddle and sits astride.
func board(horse: Creature, time: float) -> void:
	if horse == null:
		return
	if steed != null:
		dismount()
	_alighting = null
	steed = horse
	horse.top_level = false
	horse.reparent(self)
	horse.set_alpha(_faded)
	_climb = 0.0
	_saddle()
	_mount_gesture(&"mount", time)
	var under: Tween = horse.create_tween().set_parallel()
	under.tween_property(horse, "position", Vector3.ZERO, time * 0.6) \
			.set_trans(Tween.TRANS_SINE)
	under.tween_property(horse, "quaternion", Quaternion.IDENTITY, time * 0.6)
	create_tween().tween_property(self, "_climb", 1.0, time).set_trans(Tween.TRANS_SINE) \
			.set_ease(Tween.EASE_IN)
	pass

# Whether the body is on a mount.
func riding() -> bool:
	return steed != null

# How far over the ground a mounted body's own feet are carried: nothing on foot.
func lift() -> float:
	return model.position.y if steed != null and model != null else 0.0

# Changes the body into a beast's shape, or back into its own with none: the beast stands in its
# place and moves, strikes and falls for it.
func shift(kind: Beast) -> void:
	if kind == null:
		unshift()
		return
	if form != null and form.beast == kind:
		return
	unshift()
	form = Creature.new()
	form.name = "Form"
	add_child(form)
	form.wear(kind)
	form.set_alpha(_faded)
	if model != null:
		model.hide()
	shape.hide()
	pass

# Changes the body back into its own shape.
func unshift() -> void:
	if form == null:
		return
	remove_child(form)
	form.queue_free()
	form = null
	if model != null:
		model.show()
	shape.visible = model == null
	pass

# Whether the body wears a beast's shape.
func shifted() -> bool:
	return form != null

# Starts or stops swimming: the swimming clips while it lasts (a stroke under way, the body sunk
# to lie along the surface; treading water at rest, sunk to the shoulders), or, for a model
# without them, the body laid along the water, tipping over a moment. A mounted body keeps its
# seat while its mount swims under it, and one in a beast's shape swims as the beast
# (`_float()`).
func set_swimming(on: bool) -> void:
	if on == _swimming:
		return
	_swimming = on
	set_motion(Motion.SWIM if on else Motion.GROUND)
	if steed != null or form != null:
		return
	var puppet: Node3D = _puppet()
	var tip: Tween = create_tween()
	var laid: bool = on and _clip(&"swim").is_empty()
	tip.tween_property(puppet, ^"rotation:x", -SWIM_PITCH if laid else 0.0, SWIM_TIP)
	if not on:
		_sunk = 0.0
		tip.parallel().tween_property(puppet, ^"position:y", _rest_height(), SWIM_TIP)
	pass

# Tells the body how it is moving, so it plays the clip for it: `GROUND` (standing, walking or
# running, leaning into a slope by its `slope`, rise over run along the way it goes), `SPRINT`
# (running flat out), `DASH` (a burst, on the ground or in the air), `AIR` (a jump or a fall),
# `SLIDE` or `SWIM`. Starting a slide and landing from a jump or a slide play their own short
# clips, but never over a move's own clip still playing (`play_motion()`: a swing that lands is
# seen through); a dash cuts through whatever was playing.
func set_motion(state: Motion, slope: float = 0.0) -> void:
	grade = slope
	if state == motion:
		return
	var was: Motion = motion
	motion = state
	if state == Motion.DASH:
		_busy = false
		_gestures += 1
	elif state == Motion.SLIDE:
		_gesture(&"slide_start")
	elif _busy and _gestures == _act:
		return
	elif was == Motion.SLIDE and state == Motion.GROUND:
		_gesture(&"slide_end", false, true)
	elif was == Motion.AIR and state == Motion.GROUND:
		_gesture(&"jump_land", false, true, LAND_RATE)
	pass

# Springs into a jump: the take-off, then the jump's own loop until the body lands. A mounted
# body keeps its seat while its mount jumps.
func leap() -> void:
	motion = Motion.AIR
	if steed == null and form == null:
		_gesture(&"jump_start", false, false, LAND_RATE)
	pass

# Puts a weapon's model in the right hand, at a size and turned so many degrees to sit in the
# fist, or empties the hand with none: it rides the hand's bone (a BoneAttachment3D), so it
# swings with every clip. Kept as what is wanted, and set again when the body wears a new model.
func hold(scene: PackedScene, size: float = 1.0, turn: Vector3 = Vector3.ZERO) -> void:
	_held_scene = scene
	_held_size = size
	_held_turn = turn
	if _hand != null:
		_hand.queue_free()
		_hand = null
	if scene == null or _skeleton == null or _skeleton.find_bone(HAND) < 0:
		return
	_hand = BoneAttachment3D.new()
	_hand.name = "Hand"
	_skeleton.add_child(_hand)
	_hand.bone_name = HAND
	var held: Node3D = scene.instantiate() as Node3D
	held.scale = Vector3.ONE * size
	held.rotation_degrees = turn
	_hand.add_child(held)
	pass

# Whether the body holds something in its hand.
func holding() -> bool:
	return _hand != null

# Plays an action's clip, by the game's name for it (`CLIPS`), on the upper body alone and over
# a time, or over and over until it is let go (`looping`), the legs keeping the clip of the way
# the body moves (ActionModifier); returns how long it lasts once, nothing for a model without
# the clip or a skeleton, or for a body on a mount or in a beast's shape.
func play_action(called: StringName, over: float = 0.0, looping: bool = false) -> float:
	var playing: StringName = _clip(called)
	if playing.is_empty() or _action == null or steed != null or form != null:
		return 0.0
	var clip: Animation = _player.get_animation(playing)
	return _action.play(clip, clip.length / over if over > 0.0 else 1.0, looping)

# Lets the upper body go back to what the whole body plays.
func stop_action() -> void:
	if _action != null:
		_action.stop()
	pass

# Whether the upper body is playing an action's clip.
func acting() -> bool:
	return _action != null and _action.playing()

# Plays a move's own one-off clip, by the game's name for it (`CLIPS`), over whatever the body
# was doing, and returns how long it lasts: nothing for a model without it, or for a body on a
# mount or in a beast's shape, which keeps to that creature's motion.
func play_motion(called: StringName, rate: float = 1.0) -> float:
	if steed != null or form != null:
		return 0.0
	var length: float = _gesture(called, false, false, rate)
	if length > 0.0:
		_act = _gestures
	return length

# Holds a pose while the body stands still, for a party waiting on its leader or a fighter readying
# an action: `wait` (arms folded), `squat`, `guard` (a fighter's ready stance), `shield` (a shield
# held up), `poise` (low and ready to spring), `channel` (a spell held in the hands), `lantern` or
# `torch` (a light held up), `kneel` or `aim` (a hand held out); none, empty, stands idle as usual.
# Each loops.
func rest(pose: StringName) -> void:
	_resting = pose
	pass

# The pose the body holds while standing still, empty for none.
func resting() -> StringName:
	return _resting

# Whether the body is swimming.
func is_swimming() -> bool:
	return _swimming

# Where the model's feet are in the world, heel then toe of the left foot and of the right; empty
# for the capsule, or a model without feet on the humanoid skeleton.
func feet() -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array()
	if _skeleton == null or _feet.size() < FEET.size() or steed != null or form != null:
		return found
	for bone: int in _feet:
		found.append(_skeleton.global_transform * _skeleton.get_bone_global_pose(bone).origin)
	return found

# Where the parts of the body that move water are in the world: the feet, the knees, the hips and
# the hands, in that order; empty for the capsule, or a model without them on the humanoid
# skeleton.
func limbs() -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array()
	if _skeleton == null or _limbs.size() < LIMBS.size() or steed != null or form != null:
		return found
	for bone: int in _limbs:
		found.append(_skeleton.global_transform * _skeleton.get_bone_global_pose(bone).origin)
	return found

# Paints the body, keeping whatever fade it already has.
func set_tint(color: Color) -> void:
	tint = color
	if _skin != null:
		_skin.albedo_color = Color(color, _faded)
	_apply_colours()
	pass

# Fades the body, switching its materials to alpha only while it is needed, and its rim with it.
func set_alpha(alpha: float) -> void:
	_faded = alpha
	if steed != null:
		steed.set_alpha(alpha)
	if form != null:
		form.set_alpha(alpha)
	if _skin == null:
		return
	shape.set_instance_shader_parameter(&"fade", alpha)
	nose.set_instance_shader_parameter(&"fade", alpha)
	_skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if alpha < 1.0 \
			else BaseMaterial3D.TRANSPARENCY_DISABLED
	_skin.albedo_color = Color(_skin.albedo_color, alpha)
	for mesh: GeometryInstance3D in _meshes:
		mesh.set_instance_shader_parameter(&"fade", alpha)
	_wet.set_shader_parameter(&"fade", alpha)
	for paint: BaseMaterial3D in _paints:
		paint.transparency = _skin.transparency
		paint.albedo_color = Color(paint.albedo_color, alpha)
	pass

# Soaks the body up to a height over its feet, as wet as asked (0 dry to 1 just out of the
# water): darker and glossier below that line (the rim's wet pass, assets/shaders/wet.gdshader),
# and it leaves wet prints on the sand while it lasts (SandMarks).
func set_wet(line: float, amount: float) -> void:
	wet_line = line
	wetness = amount
	if _wet != null:
		_wet.set_shader_parameter(&"wet_top", global_position.y + line)
		_wet.set_shader_parameter(&"wet_amount", amount)
	pass

# Goes to mist (Roberto, November 2026: a fallen foe, and whoever leaves for the Tower): the
# body fades away over a time while a puff of painted smoke rises from where it stands, in
# its colour (MistPuff, a placeholder). The puff is the world's, so it outlasts the body.
func vanish(time: float) -> void:
	var puff: MistPuff = MIST.instantiate() as MistPuff
	var room: Node = get_tree().current_scene if get_tree().current_scene != null \
			else get_tree().root
	room.add_child(puff)
	puff.rise(global_position + Vector3.UP * MIST_HEIGHT * scale.y, scale.y, tint, time)
	var going: Tween = create_tween()
	going.tween_method(set_alpha, _faded, 0.0, time)
	pass

# How faded the body currently is, 1.0 being solid.
func faded() -> float:
	return _faded

# Blinks the body a colour and back, glowing past the bloom threshold, for a hit or a heal.
func flash(color: Color) -> void:
	if form != null:
		form.flash(color)
	if _skin == null:
		return
	var beat: Tween = create_tween()
	beat.tween_property(_skin, "albedo_color", Color(color, _faded), FLASH_TIME * 0.5)
	beat.tween_property(_skin, "albedo_color", Color(tint, _faded), FLASH_TIME * 0.5)
	_flare = color
	var glow: Tween = create_tween()
	glow.tween_method(_glow, 0.0, 1.0, FLASH_TIME * 0.5)
	glow.tween_method(_glow, 1.0, 0.0, FLASH_TIME * 0.5)
	pass

# A small gesture in a conversation: a hop for glad, a shudder for grim, a nod otherwise, or the
# model's own clip for it where it has one, which the body drops the moment it walks on (a pack
# that shakes its head at the party and then runs at them runs, it does not glide).
func react(mood: StringName) -> void:
	if form != null:
		return
	if _gesture(REACT_CLIPS.get(mood, &"agree"), false, true) > 0.0:
		return
	var puppet: Node3D = _puppet()
	var rest_height: float = _rest_height()
	var beat: Tween = create_tween()
	match mood:
		&"glad":
			beat.tween_property(puppet, "position:y", rest_height + HOP, REACT_TIME * 0.5)
			beat.tween_property(puppet, "position:y", rest_height, REACT_TIME * 0.5)
		&"grim":
			for side: float in [SHUDDER, -SHUDDER, 0.0]:
				beat.tween_property(puppet, "rotation:z", side, REACT_TIME / 3.0)
		_:
			beat.tween_property(puppet, "rotation:x", -NOD, REACT_TIME * 0.5)
			beat.tween_property(puppet, "rotation:x", 0.0, REACT_TIME * 0.5)
	pass

# Strikes the pose a fight won is ended in, and holds it: the model's own `victory` clip, or the
# library's placeholder (a dance), or a hop where there is neither. A creature or a shape does
# nothing.
func celebrate() -> void:
	if form != null:
		return
	if _gesture(&"victory", true) <= 0.0:
		react(&"glad")
	pass

# How long the animation for an action lasts, playing nothing: the model's own clip where it has
# one, the placeholder motion's time otherwise.
func mood_time(mood: StringName) -> float:
	if mood == &"stride":
		return STEP_TIME
	if form != null:
		return LUNGE_TIME if mood == &"strike" else ACT_TIME
	if mood == &"strike" or mood == &"cast":
		var playing: StringName = _clip(mood)
		if not playing.is_empty():
			return _player.get_animation(playing).length
		return LUNGE_TIME if mood == &"strike" else CAST_TIME
	return ACT_TIME

# Plays the animation for an action and returns how long it lasts: the model's own clip named for
# it where it has one, the placeholder motion otherwise.
func play_mood(mood: StringName) -> float:
	if mood == &"stride":
		return STEP_TIME
	if form != null:
		form.act(&"strike")
		return LUNGE_TIME if mood == &"strike" else ACT_TIME
	if mood == &"strike" or mood == &"cast":
		var length: float = _gesture(mood)
		if length > 0.0:
			return length
	var puppet: Node3D = _puppet()
	var rest_height: float = _rest_height()
	var beat: Tween = create_tween()
	match mood:
		&"strike":
			beat.tween_property(puppet, "position:z", -LUNGE, LUNGE_TIME * 0.35) \
					.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			beat.tween_property(puppet, "position:z", 0.0, LUNGE_TIME * 0.65) \
					.set_trans(Tween.TRANS_SINE)
			return LUNGE_TIME
		&"cast":
			beat.tween_property(puppet, "position:y", rest_height + RISE, CAST_TIME * 0.4) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			beat.tween_property(puppet, "position:y", rest_height, CAST_TIME * 0.6) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			return CAST_TIME
	beat.tween_property(puppet, "rotation:x", -NOD, ACT_TIME * 0.4)
	beat.tween_property(puppet, "rotation:x", 0.0, ACT_TIME * 0.6)
	return ACT_TIME

# Lays the body on its side over a time, for a fall: the model's fall clip where it has one, held
# at its end.
func topple(time: float) -> void:
	if form != null:
		form.fall()
		return
	if steed != null:
		steed.fall()
	if _gesture(&"fall", true) > 0.0:
		return
	var fall: Tween = create_tween()
	fall.set_parallel(true)
	fall.tween_property(_puppet(), "rotation:z", PI * 0.5, time)
	fall.tween_property(_puppet(), "position:y", LIE_HEIGHT if model == null else LYING, time)
	pass

# Stands a toppled body back up over a time, for one raised from a fall: what it was doing is let
# go, so its own clips take up again.
func get_up(time: float) -> void:
	_busy = false
	_gestures += 1
	var rise: Tween = create_tween()
	rise.set_parallel(true)
	rise.tween_property(_puppet(), "rotation:z", 0.0, time)
	rise.tween_property(_puppet(), "position:y", _rest_height(), time)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the placeholder material, with an emission that only a flash lights, puts it on both
# meshes, lays the painted rim of light over them (the body's own copy of it, carrying its own
# wet pass), and puts on any model asked for early.
func _ready() -> void:
	add_to_group(GROUP)
	_skin = StandardMaterial3D.new()
	_skin.albedo_color = Color(tint, _faded)
	_skin.emission_enabled = true
	_skin.emission = Color.BLACK
	_skin.emission_energy_multiplier = FLASH_GLOW
	shape.material_override = _skin
	nose.material_override = _skin
	_wet = WET.duplicate() as ShaderMaterial
	_overlay = RIM.duplicate() as ShaderMaterial
	_overlay.next_pass = _wet
	shape.material_overlay = _overlay
	nose.material_overlay = _overlay
	if _wanted != null:
		wear(_wanted)
		_wanted = null
	pass

# Measures how fast the body is going, as drawn, and walks, runs or stands the model to match,
# leaning into a steep slope; bobs it on the water while it swims, never so low that its shoulders
# go under the surface; and cuts a landing short once it walks on.
func _process(delta: float) -> void:
	if steed != null:
		_float(steed, delta)
	elif form != null:
		_float(form, delta)
	elif _swimming:
		_bob += delta * SWIM_BOB_RATE
		var sink: float = 0.0
		if not _clip(&"swim").is_empty():
			sink = minf(STROKE_SINK if _pace > WALK_FROM else TREAD_SINK, _deepest_sink())
		_sunk = lerpf(_sunk, sink, 1.0 - exp(-PACE_EASE * delta * 0.5))
		_puppet().position.y = _rest_height() + sin(_bob) * SWIM_BOB - _sunk
	if _player == null or delta <= 0.0:
		return
	var at: Vector3 = get_global_transform_interpolated().origin
	if _last.is_finite():
		var travelled: Vector3 = at - _last
		var speed: float = Vector2(travelled.x, travelled.z).length() / delta
		_pace = 0.0 if speed > LEAP else lerpf(_pace, speed, 1.0 - exp(-PACE_EASE * delta))
	_last = at
	if _busy and _settling and _pace > WALK_FROM:
		_busy = false
	if _lean != null:
		var walking: bool = (motion == Motion.GROUND or motion == Motion.SPRINT) and _pace > WALK_FROM
		var goal: float = 0.0
		if walking:
			goal = CLIMB_LEAN * smoothstep(0.15, 0.5, grade) \
					+ DESCENT_LEAN * smoothstep(0.15, 0.5, -grade)
		_lean.lean = lerpf(_lean.lean, goal, 1.0 - exp(-LEAN_EASE * delta))
	if not _busy:
		_stride()
	if steed != null:
		_sit(steed)
	elif _alighting != null and is_instance_valid(_alighting):
		_sit(_alighting)
	if form != null:
		form.airborne = motion == Motion.AIR
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Floats the mount under the body, or the beast it has become, while it swims: its feet as deep
# under the surface as that creature swims, paddling; and on its feet again on land.
func _float(creature: Creature, delta: float) -> void:
	creature.afloat = _swimming
	var sunk: float = 0.0
	if _swimming and is_finite(surface):
		sunk = minf(surface - creature.swim_depth() - global_position.y, 0.0)
	creature.position.y = lerpf(creature.position.y, sunk, minf(FLOAT_EASE * delta, 1.0))
	pass

# Keeps a mounted body in its saddle: its hips over the bone of the mount that carries the seat,
# as the gait moves it, the mount in the air while the body is; part of the way down to its own
# feet while it climbs on or off (`_climb`).
func _sit(under: Creature) -> void:
	under.airborne = motion == Motion.AIR and under == steed
	if model == null:
		return
	var seat: Vector3 = under.seat_point()
	var seated: Vector3 = seat
	if _skeleton != null and _hips >= 0:
		var hips: Vector3 = _skeleton.global_transform \
				* _skeleton.get_bone_global_pose(_hips).origin
		seated = model.global_position + seat - hips
	model.global_position = global_position.lerp(seated, _climb)
	pass

# The body is down from its mount: it stands on its own feet and lets the mount be.
func _on_alighted() -> void:
	_alighting = null
	if _astride != null and steed == null:
		_astride.queue_free()
		_astride = null
	if model != null and steed == null:
		model.position = Vector3.ZERO
	_climb = 1.0
	pass

# Sits the model astride: the modifier that turns its legs round the mount.
func _saddle() -> void:
	if _skeleton == null or _astride != null:
		return
	_astride = RideModifier.new()
	_astride.name = "Astride"
	_skeleton.add_child(_astride)
	pass

# Finds the model's humanoid skeleton and the bones of its feet, if it has them.
func _find_feet(figure: Node3D) -> void:
	_skeleton = figure.find_child("GeneralSkeleton", true, false) as Skeleton3D
	if _skeleton == null:
		return
	_hips = _skeleton.find_bone(HIPS)
	for called: StringName in LIMBS:
		var limb: int = _skeleton.find_bone(called)
		if limb < 0:
			_limbs = PackedInt32Array()
			break
		_limbs.append(limb)
	for called: StringName in SHOULDERS:
		var joint: int = _skeleton.find_bone(called)
		if joint >= 0:
			_shoulders.append(joint)
	for called: StringName in FEET:
		var bone: int = _skeleton.find_bone(called)
		if bone < 0:
			_feet = PackedInt32Array()
			return
		_feet.append(bone)
	pass

# The most the swimming body may sink before its shoulders go under the surface, as it is posed
# now: the height of the shoulders over the model's own feet, set against how far the surface
# stands over the body's origin. Unbounded without a surface or shoulders to measure.
func _deepest_sink() -> float:
	if model == null or _skeleton == null or _shoulders.is_empty() or not is_finite(surface):
		return INF
	var high: float = 0.0
	for joint: int in _shoulders:
		high += (_skeleton.global_transform * _skeleton.get_bone_global_pose(joint).origin).y
	var over_feet: float = high / float(_shoulders.size()) - model.global_position.y
	return over_feet + sin(_bob) * SWIM_BOB - (surface - global_position.y) - SHOULDER_CLEAR

# What moves for a placeholder motion: the model's own node, or the capsule.
func _puppet() -> Node3D:
	return model if model != null else shape

# Where the moving part stands at rest: a model stands on its feet, the capsule on its middle.
func _rest_height() -> float:
	return 0.0 if model != null else STAND_HEIGHT

# Copies every material of a model so this body alone can tint, fade and flash them, and lays
# the painted rim over every mesh. A mannequin is dressed as a knight of the old Arthurian films:
# its plates polished steel that catches the moon and blooms, its joints dark leather.
func _take_materials(figure: Node3D) -> void:
	for node: Node in figure.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		mesh.material_overlay = _overlay if _overlay != null else RIM
		_meshes.append(mesh)
		for index: int in range(mesh.get_surface_override_material_count()):
			var own: BaseMaterial3D = mesh.get_active_material(index) as BaseMaterial3D
			if own == null:
				continue
			var copy: BaseMaterial3D = own.duplicate() as BaseMaterial3D
			copy.emission_enabled = true
			copy.emission = Color.BLACK
			copy.emission_energy_multiplier = FLASH_GLOW
			if _mannequin:
				var plate: bool = own.albedo_color.get_luminance() >= JOINTS_UNDER
				copy.metallic = STEEL_METAL if plate else 0.0
				copy.roughness = STEEL_GLOSS if plate else LEATHER_ROUGH
				copy.metallic_specular = 0.5
			mesh.set_surface_override_material(index, copy)
			_paints.append(copy)
			_colours.append(own.albedo_color)
	pass

# Paints a mannequin's materials in the tint, so each Character's stands apart: its plates steel
# washed with the tint, its joints the tint darkened to leather; a Nightmare's (`shadowed`) black,
# its plates touched with a little of the tint and its joints darker still; a summoned one's
# (`flat`) the tint outright, its joints a shade darker. A model of its own keeps its own colours.
# The fade is kept.
func _apply_colours() -> void:
	for index: int in range(_paints.size()):
		var own: Color = _colours[index]
		var shown: Color = own
		if _mannequin and shadowed:
			var black: Color = SHADOW.lerp(tint, SHADOW_HUE)
			shown = black if own.get_luminance() >= JOINTS_UNDER else black * SHADOW_JOINTS
		elif _mannequin and flat:
			shown = tint if own.get_luminance() >= JOINTS_UNDER else tint * FLAT_JOINTS
		elif _mannequin:
			shown = STEEL.lerp(tint, STEEL_TINT) if own.get_luminance() >= JOINTS_UNDER \
					else tint * LEATHER_SHADE
		_paints[index].albedo_color = Color(shown, _faded)
	pass

# Lights every material of the body with the flash colour, by a share from 0 to 1.
func _glow(share: float) -> void:
	_skin.emission = _flare * share
	for paint: BaseMaterial3D in _paints:
		paint.emission = _flare * share
	pass

# The model's animation player, made if it has none, with the shared moves added beside its own:
# every model on the humanoid skeleton plays every shared clip.
func _animator(figure: Node3D) -> AnimationPlayer:
	var found: Array[Node] = figure.find_children("*", "AnimationPlayer", true, false)
	var player: AnimationPlayer = found[0] as AnimationPlayer if not found.is_empty() else null
	if player == null:
		player = AnimationPlayer.new()
		figure.add_child(player)
		player.root_node = NodePath("..")
	if not player.has_animation_library(MOVES):
		player.add_animation_library(MOVES, Avatar._shared_moves())
	return player

# The clips every model can borrow, gathered once: X Bot's own, every clip of the animation
# libraries under its own name (the resting poses made to loop, on copies of their own), then one
# from every file in the moves folder, under that file's name.
static func _shared_moves() -> AnimationLibrary:
	if _moves != null:
		return _moves
	_moves = AnimationLibrary.new()
	Avatar._borrow_clips(load(MOVES_FROM) as PackedScene, &"")
	for library: String in LIBRARIES:
		if ResourceLoader.exists(library):
			Avatar._borrow_clips(load(library) as PackedScene, &"")
	for pose: StringName in RESTING:
		var clip: StringName = CLIPS.get(pose, pose)
		if _moves.has_animation(clip):
			var looped: Animation = _moves.get_animation(clip).duplicate() as Animation
			looped.loop_mode = Animation.LOOP_LINEAR
			_moves.remove_animation(clip)
			_moves.add_animation(clip, looped)
	if DirAccess.dir_exists_absolute(MOVES_FOLDER):
		for file: String in ResourceLoader.list_directory(MOVES_FOLDER):
			if ResourceLoader.exists(MOVES_FOLDER + file, "PackedScene"):
				Avatar._borrow_clips(load(MOVES_FOLDER + file) as PackedScene,
						StringName(file.get_basename()))
	return _moves

# Adds an imported model's clips to the shared moves: all of them under their own names, or, when
# a name is given, its first clip under that name, in place of any clip already called so.
static func _borrow_clips(scene: PackedScene, clip_name: StringName) -> void:
	var figure: Node = scene.instantiate() if scene != null else null
	if figure == null:
		return
	for node: Node in figure.find_children("*", "AnimationPlayer", true, false):
		var player: AnimationPlayer = node as AnimationPlayer
		var clips: PackedStringArray = player.get_animation_list()
		if not clip_name.is_empty() and not clips.is_empty():
			if _moves.has_animation(clip_name):
				_moves.remove_animation(clip_name)
			_moves.add_animation(clip_name, player.get_animation(clips[0]))
			break
		for called: String in clips:
			if not _moves.has_animation(StringName(called.get_file())):
				_moves.add_animation(StringName(called.get_file()), player.get_animation(called))
	figure.free()
	pass

# The name a clip plays under on this model: the game's shared one first, since every humanoid
# plays the same set (by the game's name for it, then the library's, `CLIPS`), then the model's
# own, or empty without any.
func _clip(called: StringName) -> StringName:
	if _player == null:
		return &""
	var shared: StringName = StringName("%s/%s" % [MOVES, called])
	if _player.has_animation(shared):
		return shared
	if CLIPS.has(called):
		var borrowed: StringName = StringName("%s/%s" % [MOVES, CLIPS[called]])
		if _player.has_animation(borrowed):
			return borrowed
	return called if _player.has_animation(called) else &""

# Plays the clip for how the body is moving: dashing the dash's burst, in the air the jump's loop,
# sliding the slide's; in the water a stroke under way or treading water at rest (the walk, for a
# model without them); running flat out the sprint; on the ground a run, a walk or standing by
# its pace, its step matched to its pace, and standing still the pose it rests in, if any.
func _stride() -> void:
	var clip: StringName = &"idle"
	var rate: float = 1.0
	if steed != null and not _clip(&"ride").is_empty():
		var seated: StringName = _clip(&"ride")
		if _player.current_animation != seated:
			_player.play(seated, BLEND_TIME)
		_player.speed_scale = 1.0
		return
	match motion:
		Motion.DASH:
			clip = &"dash"
			rate = DASH_RATE
		Motion.AIR:
			clip = &"jump"
		Motion.SLIDE:
			clip = &"slide"
		Motion.CROUCH:
			clip = &"creep" if _pace > WALK_FROM else &"squat"
			rate = maxf(_pace / WALK_PACE, 0.5) if _pace > WALK_FROM else 1.0
		Motion.SPRINT:
			clip = &"sprint" if _pace > WALK_FROM else &"idle"
			rate = _pace / SPRINT_PACE
		Motion.SWIM:
			clip = &"swim" if _pace > WALK_FROM or _clip(&"tread").is_empty() else &"tread"
			if _clip(clip).is_empty():
				clip = &"walk"
			rate = SWIM_STROKE + _pace / WALK_PACE * 0.3
		_:
			if _pace > RUN_FROM:
				clip = &"run"
				rate = _pace / RUN_PACE
			elif _pace > WALK_FROM:
				clip = &"walk"
				rate = _pace / WALK_PACE
			elif not _resting.is_empty():
				clip = _resting
	var playing: StringName = _clip(clip)
	if playing.is_empty():
		playing = _clip(&"idle")
	if playing.is_empty():
		return
	if _player.current_animation != playing:
		_player.play(playing, BLEND_TIME)
	_player.speed_scale = clampf(rate, 0.5, 2.0)
	pass

# Fits the existing seated entry or exit animation to the saddle transition.
func _mount_gesture(called: StringName, time: float) -> void:
	var clip: StringName = _clip(called)
	if not clip.is_empty() and time > 0.0:
		_gesture(called, false, false, _player.get_animation(clip).length / time)
	pass

# Plays a one-off clip if the model has it, holding off the walking until it ends (or for good,
# when held, or until the body walks on, when `settling`), at a rate, and returns how long it
# lasts: nothing without the clip. Asked for again while it plays, it starts over: a second
# swing is seen as one.
func _gesture(called: StringName, held: bool = false, settling: bool = false,
		rate: float = 1.0) -> float:
	var playing: StringName = _clip(called)
	if playing.is_empty():
		return 0.0
	var length: float = _player.get_animation(playing).length / rate
	_busy = true
	_settling = settling
	_gestures += 1
	var mine: int = _gestures
	_player.speed_scale = rate
	var again: bool = _player.current_animation == playing
	_player.play(playing, BLEND_TIME)
	if again:
		_player.seek(0.0, true)
	if not held:
		var wait: Tween = create_tween()
		wait.tween_interval(length)
		wait.tween_callback(func() -> void:
				if _gestures == mine:
					_busy = false)
	return length
