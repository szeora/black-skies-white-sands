class_name Effect
extends Node3D

# An effect out in the world: a spell's bolt, a burst, a blow's sparks, the streak of a dash.
# It is a scene of a few simple layers in agreement (documents/EFFECTS.md §3): meshes with
# pictures sliding over them (EffectLayer), particles, a trail, a light (EffectLight). The
# effect gives them one clock and one set of colours, and is gone when it is over.
#
# One that is `grounded` is laid on the ground under where it happens (a burst's ring, a
# field's circle), which whoever sets it off sees to.
#
# An effect that is over by itself lasts its `time` and frees itself; one that is `sustained`
# (a bolt in flight, a field) stays until it is told to `stop()`, then dies over its `fade`.
# Its colours are three tones and a light (`tint()`): a core that goes past white, a body, and
# a contrast tone darker than the ground, which is what makes it show on the white sand. A
# layer never has a colour of its own, so the one scene is gold for Rún and anything else for
# whatever a modifier turns a spell into. Its clock is the game's, so it holds with the game
# and slows with a blow that holds time; nothing in it runs on a shader's TIME.
#
# What of it stands in the group `heart` keeps tones of its own once it is given them
# (`heart()`), whatever the rest is tinted: a spell's heart and its motes are the gold of Rún
# under any element (Roberto, November 2026: gold is the core of every magic).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal ended(effect: Effect)

# -------------------------------------------------------------------------------------------------

const GROUP: StringName = &"effects"
const HEART: StringName = &"heart"
const TONE_CORE: StringName = &"tone_core"
const TONE_BODY: StringName = &"tone_body"
const TONE_SHADE: StringName = &"tone_shade"
const SEED: StringName = &"seed"
const SEED_SPAN: float = 8.0

# -------------------------------------------------------------------------------------------------

@export var time: float = 1.0
@export var sustained: bool = false
@export var fade: float = 0.25
@export var grounded: bool = false
@export var core: Color = Color(1.0, 0.98, 0.94)
@export var body: Color = Color(0.9, 0.95, 1.0)
@export var shade: Color = Color(0.1, 0.1, 0.35)
@export var light: Color = Color(0.82, 0.88, 1.0)

# -------------------------------------------------------------------------------------------------

var age: float = 0.0

var _layers: Array[EffectLayer] = []
var _lights: Array[EffectLight] = []
var _drawn: Array[GeometryInstance3D] = []
var _dying: float = -1.0
var _linger: float = 0.0
var _hearted: bool = false
var _heart_core: Color = Color.WHITE
var _heart_body: Color = Color.WHITE
var _heart_shade: Color = Color.WHITE

# =================================================================================================
# METHODS
# =================================================================================================

# Makes an effect from its scene under a node, at a point of the world and facing a way.
static func spawn(scene: PackedScene, under: Node, at: Vector3,
		facing: Basis = Basis.IDENTITY) -> Effect:
	var made: Effect = scene.instantiate() as Effect
	under.add_child(made)
	made.global_transform = Transform3D(facing, at)
	made.reset_physics_interpolation()
	return made

# Gives the effect its colours: its core, its body, its contrast tone and the light it casts.
func tint(of_core: Color, of_body: Color, of_shade: Color, of_light: Color) -> void:
	core = of_core
	body = of_body
	shade = of_shade
	light = of_light
	_paint()
	pass

# Gives what of the effect stands in the group `heart` three tones of its own, kept whatever
# the effect is tinted afterwards.
func heart(of_core: Color, of_body: Color, of_shade: Color) -> void:
	_hearted = true
	_heart_core = of_core
	_heart_body = of_body
	_heart_shade = of_shade
	_paint()
	pass

# Has the effect die: its layers are eaten away over its `fade`, its particles stop being
# made and those out live their lives, and then it is gone.
func stop() -> void:
	if _dying >= 0.0:
		return
	_dying = 0.0
	for child: Node in find_children("*", "GPUParticles3D", true, false):
		(child as GPUParticles3D).emitting = false
	for child: Node in find_children("*", "Trail3D", true, false):
		child.set(&"emitting", false)
	pass

# Whether the effect has been told to stop and is dying.
func stopping() -> bool:
	return _dying >= 0.0

# Holds the effect still at a moment of its life, as a picture of it is taken (SpellStudio): its
# layers and lights shown as they stand then, its particles run on to it at once, and its clock
# stopped, so nothing of it moves or ends while the picture is drawn.
func hold_at(moment: float) -> void:
	age = moment
	_show()
	for child: Node in find_children("*", "GPUParticles3D", true, false):
		(child as GPUParticles3D).request_particles_process(moment)
	set_process(false)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Finds its layers, lights and everything of it that is drawn, gives each a seed of its own
# so two of the same effect never slide alike, and paints them.
func _ready() -> void:
	add_to_group(GROUP)
	for child: Node in find_children("*", "", true, false):
		if child is EffectLayer:
			_layers.append(child as EffectLayer)
		if child is EffectLight:
			_lights.append(child as EffectLight)
		if child is GeometryInstance3D:
			var shown: GeometryInstance3D = child as GeometryInstance3D
			shown.set_instance_shader_parameter(SEED, randf() * SEED_SPAN)
			_drawn.append(shown)
		if child is GPUParticles3D:
			_linger = maxf(_linger, (child as GPUParticles3D).lifetime)
	_paint()
	_show()
	pass

# Runs its clock on, shows every layer as it stands now, and ends when it is over: at its
# time, or, stopped, once it has faded and its last particles have lived out.
func _process(delta: float) -> void:
	age += delta
	if _dying >= 0.0:
		_dying += delta
	_show()
	var over: bool = _dying >= maxf(fade, _linger) if _dying >= 0.0 \
			else not sustained and age >= time
	if over:
		ended.emit(self)
		queue_free()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Shows every layer and light as it stands at this age, and how far gone if it is dying.
func _show() -> void:
	var dying: float = clampf(_dying / maxf(fade, 0.001), 0.0, 1.0) if _dying >= 0.0 else 0.0
	for layer: EffectLayer in _layers:
		layer.show_at(age, time, sustained, dying)
	for lamp: EffectLight in _lights:
		lamp.show_at(age, time, sustained, dying)
	pass

# Hands its colours to everything of it that is drawn, and its light's to its lights.
func _paint() -> void:
	for shown: GeometryInstance3D in _drawn:
		var own: bool = _hearted and shown.is_in_group(HEART)
		shown.set_instance_shader_parameter(TONE_CORE, _heart_core if own else core)
		shown.set_instance_shader_parameter(TONE_BODY, _heart_body if own else body)
		shown.set_instance_shader_parameter(TONE_SHADE, _heart_shade if own else shade)
	for lamp: EffectLight in _lights:
		lamp.light_color = light
	pass
