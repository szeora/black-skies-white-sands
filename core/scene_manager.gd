extends CanvasLayer

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal arrived(path: String)

# -------------------------------------------------------------------------------------------------

const TITLE: String = "res://interface/screens/title.tscn"
const WORLD: String = "res://world/overworld.tscn"
const TOWER: String = "res://world/tower/tower.tscn"
const LOFT: String = "res://world/tower/loft.tscn"

const FADE_TIME: float = 0.25

# -------------------------------------------------------------------------------------------------

@onready var shade: ColorRect = %Shade

var _busy: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Whether a fade is running, so callers do not stack scene changes.
func busy() -> bool:
	return _busy

# Fades out, changes to a scene, and fades back in.
func go_to(path: String) -> void:
	if _busy:
		return
	_busy = true
	await _dim(1.0)
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	await _dim(0.0)
	_busy = false
	arrived.emit(path)
	pass

# Fades out, runs a callable that rearranges the current scene, and fades back in.
func swap(swap: Callable) -> void:
	while _busy:
		await get_tree().process_frame
	_busy = true
	await _dim(1.0)
	swap.call()
	await get_tree().process_frame
	await _dim(0.0)
	_busy = false
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Tweens the black shade to an alpha and waits for it.
func _dim(to: float) -> void:
	var fade: Tween = create_tween()
	fade.tween_property(shade, "modulate:a", to, FADE_TIME)
	await fade.finished
	pass
