class_name TowerLoft
extends Node3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

const START: Vector3 = Vector3(16.0, 0.0, 0.0)

# -------------------------------------------------------------------------------------------------

@onready var player: PlayerBody = %Player
@onready var followers: FollowerGroup = %Followers
@onready var camera: WorldCamera = %Camera
@onready var hud: WorldHud = %Hud
@onready var stair: TowerStation = %Stair

var save_data: SaveData = null

var _at_stair: bool = false

# =================================================================================================
# HOOKS
# =================================================================================================

# Stands the party on the loft, wires the stair and starts the hub music and bed.
func _ready() -> void:
	if GameState.save_data == null:
		GameState.start_run(GameState.new_run())
	save_data = GameState.save_data
	save_data.in_world = false
	player.global_position = START
	player.rotation.y = PI * 0.5
	player.reset_physics_interpolation()
	var party: Array[Character] = save_data.party()
	if not party.is_empty():
		player.dress(party[0])
	followers.form(player, party)
	camera.follow(player)
	player.interacted.connect(_on_interacted)
	stair.body_entered.connect(_on_neared)
	stair.body_exited.connect(_on_left)
	hud.map.hide()
	hud.setup(save_data)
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

# Takes the stair back down to the hall.
func _on_interacted() -> void:
	if not _at_stair:
		return
	GameState.doorway = &"stair"
	SceneManager.go_to(SceneManager.TOWER)
	pass
