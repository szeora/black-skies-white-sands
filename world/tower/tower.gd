class_name Tower
extends Node3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

const RESIDENT: PackedScene = preload("res://world/tower/resident.tscn")
const ROAM_ODDS: float = 0.4
const UPPER_LEVEL: int = 2

# -------------------------------------------------------------------------------------------------

@onready var actors: Node3D = %Actors
@onready var player: PlayerBody = %Player
@onready var followers: FollowerGroup = %Followers
@onready var folk: Node3D = %Folk
@onready var camera: WorldCamera = %Camera
@onready var hud: WorldHud = %Hud
@onready var tooltip: Tooltip = %Tooltip
@onready var party_panel: PartyPanel = %Muster
@onready var tower_panel: TowerPanel = %Forge
@onready var rest_panel: RestPanel = %Berth
@onready var conversation: Conversation = %Conversation
@onready var stair: TowerStation = %Stair
@onready var service: ServicePanel = %Service

var save_data: SaveData = null
var npcs: NpcHost = null

var _station: TowerStation = null
var _guest: Resident = null
var _open: Control = null
var _talking: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Where the party stands, the way a save names it.
func place() -> String:
	return tr(GameState.TOWER_PLACE)

# =================================================================================================
# HOOKS
# =================================================================================================

# Stands the party in the hall, wires the stations and the residents, and starts the hub bed.
func _ready() -> void:
	if GameState.save_data == null:
		GameState.start_run(GameState.new_run())
	save_data = GameState.save_data
	save_data.in_world = false
	get_viewport().physics_object_picking = true
	player.interacted.connect(_on_interacted)
	var party: Array[Character] = save_data.party()
	if not party.is_empty():
		player.dress(party[0])
	followers.form(player, party)
	camera.follow(player)
	for station: TowerStation in _stations():
		station.body_entered.connect(_on_neared.bind(station))
		station.body_exited.connect(_on_left.bind(station))
	if GameState.doorway == &"stair":
		player.global_position = stair.global_position + Vector3(-3.0, 0.0, 0.0)
		player.rotation.y = -PI * 0.5
		player.reset_physics_interpolation()
	GameState.doorway = &""
	party_panel.closed.connect(_shut)
	tower_panel.closed.connect(_shut)
	rest_panel.closed.connect(_shut)
	party_panel.changed.connect(_on_party_changed)
	tower_panel.raised.connect(_open_floors)
	stair.kind = TowerStation.Kind.STAIR
	rest_panel.rested.connect(_on_rested)
	conversation.closed.connect(_on_talked)
	npcs = NpcHost.new()
	npcs.name = "Npcs"
	add_child(npcs)
	npcs.setup(save_data, player, hud, conversation, service)
	for child: Node in actors.get_children():
		if child is Npc:
			npcs.adopt(child as Npc)
	_settle_folk()
	_open_floors()
	hud.map.hide()
	AudioManager.play_music(&"hub")
	AudioManager.play_ambience(&"tower")
	hud.setup(save_data)
	pass

# Turns mouse picking back off, since only the hall wants it.
func _exit_tree() -> void:
	get_viewport().physics_object_picking = false
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Repaints the stair's sign with whether the floor above is open yet.
func _open_floors() -> void:
	stair.display_name = tr("Climb to the second floor") if _upstairs_open() \
			else tr("Raise the tower to open the floor above")
	stair.refresh()
	pass

# Whether the tower is raised high enough to climb.
func _upstairs_open() -> bool:
	return save_data.tower_level >= UPPER_LEVEL

# Where every station and NPC stands, so residents are seated clear of them.
func _plinths() -> Array[Vector3]:
	var found: Array[Vector3] = []
	for station: TowerStation in _stations():
		found.append(station.global_position)
	for child: Node in actors.get_children():
		if child is Npc:
			found.append((child as Npc).global_position)
	return found

# The stations standing in the hall.
func _stations() -> Array[TowerStation]:
	var found: Array[TowerStation] = []
	for child: Node in actors.get_children():
		var station: TowerStation = child as TowerStation
		if station != null:
			found.append(station)
	return found

# Re-forms the trail and re-seats the folk after the marching party changed.
func _on_party_changed() -> void:
	followers.form(player, save_data.party())
	_settle_folk()
	pass

# Rebuilds the residents: everyone off the party, seated on free grid posts, seeded by who is on
# the roster, so the same tower stands the same way.
func _settle_folk() -> void:
	_guest = null
	Widgets.clear(folk)
	var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
	rolls.seed = save_data.roster.size()
	var posts: Array[Vector3] = TowerGrid.posts(_plinths())
	var index: int = 0
	for one: Character in save_data.roster:
		if one.in_party:
			continue
		var body: Resident = RESIDENT.instantiate() as Resident
		folk.add_child(body)
		var post: Vector3 = posts[index % posts.size()] if not posts.is_empty() else Vector3.ZERO
		index += 1
		body.setup(one, post, rolls.randi(), rolls.randf() < ROAM_ODDS)
		body.glanced.connect(tooltip.show_record)
		body.approached.connect(_on_approached)
		body.departed.connect(_on_departed)
	pass

# Shows whichever prompt fits: a station, an NPC or a resident to talk to, or nothing.
func _cue() -> void:
	if _station != null:
		hud.prompt(_station.cue())
	elif npcs != null and npcs.guest != null and is_instance_valid(npcs.guest):
		hud.prompt(npcs.guest.cue())
	elif _guest != null:
		hud.prompt(tr("Talk to %s") % _guest.record.display_name)
	else:
		hud.prompt("")
	pass

# -------------------------------------------------------------------------------------------------

# Remembers the station the party walked up to.
func _on_neared(body: Node3D, station: TowerStation) -> void:
	if body is not PlayerBody:
		return
	_station = station
	_cue()
	pass

# Forgets the station the party walked away from.
func _on_left(body: Node3D, station: TowerStation) -> void:
	if body is not PlayerBody or _station != station:
		return
	_station = null
	_cue()
	pass

# Remembers the resident the party walked up to.
func _on_approached(one: Resident) -> void:
	_guest = one
	_cue()
	pass

# Forgets the resident the party walked away from.
func _on_departed(one: Resident) -> void:
	if _guest != one:
		return
	_guest = null
	_cue()
	pass

# Opens whatever the party is standing at: a panel, the gate, the stair, or a talk with a
# resident or an NPC.
func _on_interacted() -> void:
	if player.is_frozen():
		return
	if _station == null:
		if npcs.interact():
			return
		if _guest != null:
			_converse(_guest)
		return
	match _station.kind:
		TowerStation.Kind.MUSTER:
			_show(party_panel)
			party_panel.open(save_data)
		TowerStation.Kind.FORGE:
			_show(tower_panel)
			tower_panel.open(save_data)
		TowerStation.Kind.BERTH:
			_show(rest_panel)
			rest_panel.open(save_data)
		TowerStation.Kind.GATE:
			GameState.cross_to(SceneManager.WORLD)
		TowerStation.Kind.STAIR:
			if _upstairs_open():
				GameState.doorway = &"stair"
				GameState.cross_to(SceneManager.LOFT)
			else:
				hud.prompt(tr("The stair is dark.  Raise the tower first."), false)
	pass

# Re-seats the folk and repaints the HUD after a night's rest.
func _on_rested() -> void:
	_settle_folk()
	hud.refresh()
	pass

# -------------------------------------------------------------------------------------------------

# Opens a panel and holds the party still behind it.
func _show(panel: Control) -> void:
	_open = panel
	player.freeze(PlayerBody.Hold.PANEL)
	hud.prompt("")
	pass

# Closes the open panel and hands the party back their feet.
func _shut() -> void:
	if _open != null:
		_open.hide()
	_open = null
	player.thaw(PlayerBody.Hold.PANEL)
	hud.refresh()
	_cue()
	pass

# Starts a conversation: holds both sides still and turns the resident to face the Dreamer.
func _converse(one: Resident) -> void:
	player.freeze(PlayerBody.Hold.RESIDENT)
	hud.prompt("")
	tooltip.drop()
	one.hold(true, player.global_position)
	_talking = true
	conversation.open(save_data.leader(), one.record, one.record.talk())
	pass

# Ends a conversation with a resident and frees everyone; an NPC's talk is its host's.
func _on_talked() -> void:
	if not _talking:
		return
	_talking = false
	if _guest != null:
		_guest.hold(false)
	player.thaw(PlayerBody.Hold.RESIDENT)
	_cue()
	pass
