extends CanvasLayer

# =================================================================================================
# ELEMENTS
# =================================================================================================

const TITLE: String = "res://interface/screens/title.tscn"
const WORLD: String = "res://world/overworld.tscn"

const FADE_TIME: float = 0.25
const FAILED: String = "Could not load %s (%s). The Output panel says why."
const FAILED_HOLD: float = 3.0

# -------------------------------------------------------------------------------------------------

@onready var shade: ColorRect = %Shade
@onready var moons: TwinMoons = %Moons
@onready var failure: Label = %Failure

var _busy: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Whether a fade is running, so callers do not stack scene changes.
func busy() -> bool:
	return _busy

# Fades out to black over a time, changes to a scene, and fades back in. While it loads, the twin
# moons glow at the bottom right of the black (a first load can take a few seconds while the
# machine compiles what it draws; Roberto, October 2026: no word, the moons); a scene that cannot
# be loaded says so instead, and the fade comes back to where it was. The scene's files load on a
# worker thread (the world's take about 0.7 s), so the window keeps drawing and answering
# meanwhile; only building the scene and its first frame hold the main thread.
func go_to(path: String, fade: float = FADE_TIME) -> void:
	if _busy:
		return
	_busy = true
	await _dim(1.0, fade)
	moons.show()
	await get_tree().process_frame
	var error: Error = await _change_in_background(path)
	if error != OK:
		push_error("SceneManager could not load %s: %s" % [path, error_string(error)])
		moons.hide()
		failure.text = tr(FAILED) % [path.get_file(), error_string(error)]
		failure.show()
		await get_tree().create_timer(FAILED_HOLD).timeout
		failure.hide()
	await get_tree().process_frame
	await get_tree().process_frame
	moons.hide()
	await _dim(0.0, fade)
	_busy = false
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

# Tweens the black shade to an alpha over a time and waits for it.
func _dim(to: float, time: float = FADE_TIME) -> void:
	var fade: Tween = create_tween()
	fade.tween_property(shade, "modulate:a", to, time)
	await fade.finished
	pass
