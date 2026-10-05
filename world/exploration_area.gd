class_name ExplorationArea
extends Node3D

# What every place the party walks has in common (the world, the tower's hall, its upper floor):
# the leader and the party behind them, the camera on them, the HUD, the talk and the panel of an
# NPC's service, the NPCs among its actors, and its name in a save (`place()`, which GameState
# asks of whichever area is running). Each area sets these up through the steps here, in the
# order its own setting up needs, and keeps only what is its own.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@onready var actors: Node3D = %Actors
@onready var player: PlayerBody = %Player
@onready var followers: FollowerGroup = %Followers
@onready var camera: WorldCamera = %Camera
@onready var hud: WorldHud = %Hud
@onready var conversation: Conversation = %Conversation
@onready var service: ServicePanel = %Service

var save_data: SaveData = null
var npcs: NpcHost = null

# =================================================================================================
# METHODS
# =================================================================================================

# Where the party stands, the way a save names it; each area gives its own.
func place() -> String:
	return ""

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Takes the run being played, starting a fresh one when the area was opened on its own (from
# the editor), which is how each is tested.
func _take_run() -> void:
	if GameState.save_data == null:
		GameState.start_run(GameState.new_run())
	save_data = GameState.save_data
	pass

# Dresses the player as the party's leader and forms everyone else behind them. Out in the world
# (`afield`) the leader takes their mount or shape and the party what its archetypes bring;
# indoors everyone is on foot and out of any shape, their mounts kept for when they come out.
func _muster(afield: bool = false) -> void:
	var party: Array[Character] = save_data.party()
	if not party.is_empty():
		player.dress(party[0])
		player.indoors = not afield
		player.ways(party[0].ridden(), party[0].worn_shape())
		if not afield:
			player.take_shape(null)
	followers.form(player, party, afield)
	pass

# Hosts the area's NPCs: one host that offers their talks and their services, and, unless the
# area adopts them itself among its other actors (`adopt_all` false), every NPC standing there.
func _host_npcs(adopt_all: bool = true) -> void:
	npcs = NpcHost.new()
	npcs.name = "Npcs"
	add_child(npcs)
	npcs.setup(save_data, player, hud, conversation, service)
	if not adopt_all:
		return
	for child: Node in actors.get_children():
		if child is Npc:
			npcs.adopt(child as Npc)
	pass
