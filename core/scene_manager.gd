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
const LOADING: String = "Loading…"
const FAILED: String = "Could not load %s (%s). The Output panel says why."
const FAILED_HOLD: float = 3.0

# -------------------------------------------------------------------------------------------------

@onready var shade: ColorRect = %Shade
@onready var loading: Label = %Loading

var _busy: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Whether a fade is running, so callers do not stack scene changes.
func busy() -> bool:
	return _busy

# Fades out, changes to a scene, and fades back in. While it loads, the black says so (a first
# load can take a few seconds while the machine compiles what it draws); a scene that cannot be
# loaded says that instead, and the fade comes back to where it was. The scene's files load on a
# worker thread (the world's take about 0.7 s), so the window keeps drawing and answering
# meanwhile; only building the scene and its first frame hold the main thread.
func go_to(path: String) -> void:
	if _busy:
		return
	_busy = true
	await _dim(1.0)
	loading.text = tr(LOADING)
	loading.show()
	await get_tree().process_frame
	var error: Error = await _change_in_background(path)
	if error != OK:
		push_error("SceneManager could not load %s: %s" % [path, error_string(error)])
		loading.text = tr(FAILED) % [path.get_file(), error_string(error)]
		await get_tree().create_timer(FAILED_HOLD).timeout
	await get_tree().process_frame
	await get_tree().process_frame
	loading.hide()
	await _dim(0.0)
	_busy = false
	if error == OK:
		arrived.emit(path)
	pass

# Fades out, runs a callable that rearranges the current scene, and fades back in.
func swap(rearrange: Callable) -> void:
	while _busy:
		await get_tree().process_frame
	_busy = true
	await _dim(1.0)
	rearrange.call()
	await get_tree().process_frame
	await _dim(0.0)
	_busy = false
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Loads a scene's files on a worker thread, waiting a frame at a time, then changes to it; the
# error when it cannot be loaded or changed to.
func _change_in_background(path: String) -> Error:
	var asked: Error = ResourceLoader.load_threaded_request(path, "PackedScene")
	if asked != OK:
		return asked
	var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(path)
	while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
		status = ResourceLoader.load_threaded_get_status(path)
	var scene: PackedScene = ResourceLoader.load_threaded_get(path) as PackedScene
	if status != ResourceLoader.THREAD_LOAD_LOADED or scene == null:
		return ERR_CANT_OPEN
	return get_tree().change_scene_to_packed(scene)

# Tweens the black shade to an alpha and waits for it.
func _dim(to: float) -> void:
	var fade: Tween = create_tween()
	fade.tween_property(shade, "modulate:a", to, FADE_TIME)
	await fade.finished
	pass
