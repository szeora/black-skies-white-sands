class_name Pickup
extends Area3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal gathered(relic: Pickup)

# -------------------------------------------------------------------------------------------------

const BOB_HEIGHT: float = 0.25
const BOB_TIME: float = 1.25
const SPIN_TIME: float = 4.0
const TAKE_TIME: float = 0.5
const TAKE_RISE: float = 1.5
const SHINE: Color = Color(0.95, 0.82, 0.45)
const SHINE_GLOW: float = 2.5

# -------------------------------------------------------------------------------------------------

@export var key: StringName = &""
@export var article: Article = null

# -------------------------------------------------------------------------------------------------

@onready var gem: MeshInstance3D = %Gem
@onready var glow: OmniLight3D = %Glow

var _taken: bool = false
var _paint: StandardMaterial3D = null
var _bright: float = 1.0
var _faded: float = 1.0

# =================================================================================================
# METHODS
# =================================================================================================

# Plays the taken beat — the gem rises and fades — and frees itself at the end.
func vanish() -> void:
	_taken = true
	var lift: Tween = create_tween()
	lift.set_parallel(true)
	lift.tween_property(gem, "position:y", gem.position.y + TAKE_RISE, TAKE_TIME)
	lift.tween_method(set_alpha, _faded, 0.0, TAKE_TIME)
	lift.chain().tween_callback(queue_free)
	pass

# Fades the gem and its light together, switching the material to alpha only when needed.
func set_alpha(alpha: float) -> void:
	_faded = alpha
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if alpha < 1.0 \
			else BaseMaterial3D.TRANSPARENCY_DISABLED
	_paint.albedo_color = Color(SHINE, alpha)
	glow.light_energy = _bright * alpha
	pass

# How faded the gem currently is, 1.0 being solid.
func faded() -> float:
	return _faded

# Where a glance at it falls: the gem.
func gaze_point() -> Vector3:
	return gem.global_position

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the glowing material, starts the bob and spin loops, and draws the party's glances.
func _ready() -> void:
	add_to_group(Avatar.INTERESTS)
	_paint = StandardMaterial3D.new()
	_paint.albedo_color = SHINE
	_paint.emission_enabled = true
	_paint.emission = SHINE
	_paint.emission_energy_multiplier = SHINE_GLOW
	gem.material_override = _paint
	_bright = glow.light_energy
	body_entered.connect(_on_body)
	var bob: Tween = create_tween().set_loops()
	bob.tween_property(gem, "position:y", gem.position.y + BOB_HEIGHT, BOB_TIME) \
			.set_trans(Tween.TRANS_SINE)
	bob.tween_property(gem, "position:y", gem.position.y, BOB_TIME).set_trans(Tween.TRANS_SINE)
	var spin: Tween = create_tween().set_loops()
	spin.tween_property(gem, "rotation:y", TAU, SPIN_TIME).from(0.0)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Announces the pickup when the player walks into it, once.
func _on_body(other: Node3D) -> void:
	if not _taken and other is PlayerBody:
		gathered.emit(self)
	pass
