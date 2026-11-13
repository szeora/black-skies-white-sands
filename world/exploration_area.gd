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

const HURT_JOLT: float = 0.05
const LAND_DIP_FROM: float = 8.0
const LAND_DIP_SHARE: float = 0.025
const DUST: PackedScene = preload("res://world/effects/library/dust.tscn")
const DUST_SIZE: Vector2 = Vector2(0.75, 1.5)
const DUST_FULL: float = 20.0
const DUST_LIGHTER: float = 0.2
const DUST_DARKER: float = 0.35
const DUST_PLAIN: Color = Color(0.8, 0.8, 0.84)

# -------------------------------------------------------------------------------------------------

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

# The Stamina of the walker a Character of the party walks this place as: the leader's, a
# follower's, or none for a Character who is not walking here.
func stamina_of(one: Character) -> Stamina:
	if save_data != null and one == save_data.leader():
		return player.stamina
	for walker: Follower in followers.walkers():
		if walker.record == one:
			return walker.stamina
	return null

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Takes the run being played, starting a fresh one when the area was opened on its own (from
# the editor), which is how each is tested.
func _take_run() -> void:
	if GameState.save_data == null:
		GameState.start_run(GameState.new_run())
	save_data = GameState.save_data
	if not save_data.party_changed.is_connected(_on_kit_changed):
		save_data.party_changed.connect(_on_kit_changed)
		save_data.spells_changed.connect(_on_kit_changed)
	pass

# The party, what it wears or the spells it has ready changed: the leader takes up their
# weapon, their charges and their four spells anew, and the HUD reads everyone again.
func _on_kit_changed() -> void:
	player.equip()
	player.spell_book.learn(save_data.leader(), save_data.equipped_spells())
	hud.refresh_party()
	pass

# Dresses the player as the party's leader and forms everyone else behind them, with what their
# skills and their own bring: their shapes, beasts and creatures everywhere, and their mounts out
# in the world (`afield`) only, kept outside while they are indoors; the HUD shows the party's
# vitals.
func _muster(afield: bool = false) -> void:
	var party: Array[Character] = save_data.party()
	if not party.is_empty():
		player.dress(party[0])
		player.indoors = not afield
		player.ways(party[0].ridden(), party[0].worn_shape())
		player.spell_book.learn(party[0], save_data.equipped_spells())
	followers.form(player, party, afield)
	var charges: Array[Stamina] = []
	for one: Character in party:
		charges.append(stamina_of(one))
	hud.show_party(party, charges)
	hud.watch_run(save_data)
	hud.watch_spells(player.spell_book)
	if not player.locked.is_connected(hud.mark_target):
		player.locked.connect(hud.mark_target)
	var marchers: Array[Walker] = [player]
	marchers.append_array(followers.walkers())
	for one: Walker in marchers:
		if not one.hurt.is_connected(_on_party_hurt):
			one.hurt.connect(_on_party_hurt)
			one.landed.connect(_on_party_landed)
			one.fell.connect(_on_party_fell)
			one.mended.connect(_on_party_mended)
	pass

# Someone of the party took a blow: their Life is read again on the HUD, and a blow on the
# leader shakes the camera.
func _on_party_hurt(one: Walker, _hit: HitBox) -> void:
	hud.refresh_party()
	if one == player:
		camera.jolt(HURT_JOLT)
	pass

# Someone of the party landed hard enough to be heard: the ground's own dust runs out from
# under them, more of it the harder they landed (not into water), and the leader landing dips
# the camera, by how hard.
func _on_party_landed(one: Walker, speed: float) -> void:
	if one == player:
		camera.dip(clampf((speed - LAND_DIP_FROM) * LAND_DIP_SHARE, 0.0, WorldCamera.DIP_MOST))
	if one.water.y > 0.0:
		return
	var dust: Effect = Effect.spawn(DUST, self, one.global_position)
	var ground: Color = dust_colour(one.global_position)
	dust.tint(ground.lightened(DUST_LIGHTER), ground, ground.darkened(DUST_DARKER), ground)
	dust.scale = Vector3.ONE * lerpf(DUST_SIZE.x, DUST_SIZE.y,
			clampf(speed / DUST_FULL, 0.0, 1.0))
	pass

# The colour of the dust the ground gives up at a point: a pale sand's, where the place has no
# ground of its own to ask.
func dust_colour(_at: Vector3) -> Color:
	return DUST_PLAIN

# Someone of the party was given Life back: it is read again on the HUD.
func _on_party_mended(_one: Walker) -> void:
	hud.refresh_party()
	pass

# Someone of the party fell; each place answers it its own way.
func _on_party_fell(_one: Walker) -> void:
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
