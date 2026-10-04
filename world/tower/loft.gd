class_name TowerLoft
extends ExplorationArea

# =================================================================================================
# ELEMENTS
# =================================================================================================

const START: Vector3 = Vector3(16.0, 0.0, 0.0)
const UPPER_PLACE: String = "The Tower's Upper Floor"

# -------------------------------------------------------------------------------------------------

@onready var stair: TowerStation = %Stair

var _at_stair: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Where the party stands, the way a save names it.
func place() -> String:
	return tr(UPPER_PLACE)

# =================================================================================================
# HOOKS
# =================================================================================================

# Stands the party on the loft, wires the stair and the NPCs, and starts the hub music and bed.
func _ready() -> void:
	_take_run()
	save_data.in_world = false
	player.global_position = START
	player.rotation.y = PI * 0.5
	player.reset_physics_interpolation()
	_muster()
	camera.follow(player)
	player.interacted.connect(_on_interacted)
	stair.body_entered.connect(_on_neared)
	stair.body_exited.connect(_on_left)
	hud.map.hide()
	hud.setup(save_data)
	_host_npcs()
	AudioManager.play_music(&"hub")
	AudioManager.play_ambience(&"tower")
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Shows the stair prompt as the player walks up to it.
func _on_neared(body: Node3D) -> void:
	if body is not PlayerBody:
		return
	_at_stair = true
	hud.prompt(stair.cue())
	pass

# Clears the prompt as the player walks away.
func _on_left(body: Node3D) -> void:
	if body is not PlayerBody:
		return
	_at_stair = false
	hud.prompt("")
	pass

# Takes the stair back down to the hall, or talks to whoever the party stands by.
func _on_interacted() -> void:
	if player.is_frozen():
		return
	if not _at_stair:
		npcs.interact()
		return
	GameState.doorway = &"stair"
	GameState.cross_to(SceneManager.TOWER)
	pass
