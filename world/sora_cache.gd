class_name SoraCache
extends Area3D

# The Sora a fall left behind (Roberto, November 2026: defeat as a soulslike has it), standing
# where the leader fell until they walk back into it, which takes it. A light and a mote are
# all it is: a placeholder for Roberto's own mark.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal taken(amount: int)

# -------------------------------------------------------------------------------------------------

const TAKE_TIME: float = 0.5

# -------------------------------------------------------------------------------------------------

@onready var glow: OmniLight3D = %Glow
@onready var mote: MeshInstance3D = %Mote

var _save_data: SaveData = null

# =================================================================================================
# METHODS
# =================================================================================================

# Stands for what a run left behind.
func setup(save_data: SaveData) -> void:
	_save_data = save_data
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Waits for the leader to walk into it.
func _ready() -> void:
	body_entered.connect(_on_body_entered)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The leader walked into it: the Sora goes back to the purse, and the mark goes out.
func _on_body_entered(other: Node3D) -> void:
	if other is not PlayerBody or _save_data == null or _save_data.dropped_sora <= 0:
		return
	set_deferred(&"monitoring", false)
	taken.emit(_save_data.reclaim())
	AudioManager.play_sound(&"gather")
	var fading: Tween = create_tween()
	fading.set_parallel(true)
	fading.tween_property(glow, "light_energy", 0.0, TAKE_TIME)
	fading.tween_property(mote, "scale", Vector3.ZERO, TAKE_TIME)
	fading.chain().tween_callback(queue_free)
	pass
