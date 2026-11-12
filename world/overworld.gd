class_name Overworld
extends ExplorationArea

# =================================================================================================
# ELEMENTS
# =================================================================================================

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
const FADE_BAND: float = 8.0
const FADE_STEP: float = 0.05
const RESPITE: float = 2.0
const WADE_LIMIT: float = 0.2
const PACK_STEEP: float = 40.0
const SEA_FLOOR: Vector3 = Vector3(96.0, 1.0, 96.0)
const ASHORE_STEP: float = 1.0
const ASHORE_DEPTH: float = 0.3
const BED_CHECK: float = 0.5
const BEDS: Array[StringName] = [&"forest", &"mountains", &"sands"]
const PLACES: Array[String] = ["The Forest", "The Mountains", "The White Desert"]
const TALK_REACH: float = 2.5
const ARRIVAL_LIFT: float = 0.1
const STAND_PROBE: float = 3.0
const SIGHT_BODY: Vector4 = Vector4(4.0, 1.0, 0.25, 0.5)
const BOARD_WAIT: float = 6.0
const DEFEAT_STAY: float = 2.5
const LIFT_TALKS: Array[String] = ["res://dialogue/library/lift_small_talk.tres",
		"res://dialogue/library/lift_silence.tres"]
const BANTERS: Array[String] = ["res://dialogue/library/banter_road.tres",
		"res://dialogue/library/banter_rest.tres"]

# -------------------------------------------------------------------------------------------------

@export var turn_based: bool = false:
	set = set_turn_based

# -------------------------------------------------------------------------------------------------

@onready var tower: Tower = %Tower
@onready var party_panel: PartyPanel = %Muster
@onready var tower_panel: TowerPanel = %Forge
@onready var rest_panel: RestPanel = %Berth
@onready var lift_panel: LiftPanel = %Lift
@onready var terrain: Terrain = %Terrain
@onready var sea: WaterBody = %Sea
@onready var ripples: WaterRipples = %Ripples
@onready var deep_guard: DeepSeaGuard = %DeepSeaGuard
@onready var sand_marks: SandMarks = %SandMarks
@onready var grass_bend: GrassBend = %GrassBend
@onready var scatter: Scatter = %Scatter
@onready var night_calls: NightCalls = %NightCalls
@onready var wildlife: Wildlife = %Wildlife

var riding: PartyRiding = null

var battle: Battle = null
var site: BattleSite = null
var sight_eye: Vector3 = Vector3.ZERO

var _engaged: bool = false
var _indoors: bool = false
var _open: Control = null
var _resident: Resident = null
var _foe: EnemyGroup = null
var _arena: Vector3 = Vector3.ZERO
var _bearing: float = 0.0
var _hidden: Array[Node3D] = []
var _groups: Array[EnemyGroup] = []
var _shards: Array[Pickup] = []
var _relic: Pickup = null
var _sea_floor: StaticBody3D = null
var _bed: StringName = &""
var _bed_clock: float = 0.0
var _company: Follower = null
var _bantering: bool = false
var _banters_told: int = 0
var _lift_talks_told: int = 0
var _bound_for: int = -1
var _boarding: float = 0.0
var _site_ms: float = 0.0
var _beacons: Node3D = null
var _fallen: Dictionary[Character, Array] = {}
var _rolls: RandomNumberGenerator = RandomNumberGenerator.new()

# =================================================================================================
# METHODS
# =================================================================================================

# Where the party stands, the way a save names it: the Tower while they are inside it, the volcano
# on its ground, otherwise the region whose ambience plays (PLACES holds placeholder names, one per
# region, in BEDS' order; VOLCANO_PLACE is a placeholder too).
func place() -> String:
	if _indoors:
		return tr(GameState.TOWER_PLACE)
	var region: int = BEDS.find(_bed)
	return tr(PLACES[region]) if region >= 0 else tr(PLACES[BEDS.size() - 1])

# The active world has one shared sea.
func waters() -> Array[WaterBody]:
	return [sea]

# Chooses how the packs are fought: off (the game's way since November 2026), with the Base
# Attack where they stand, the turn-based battle left unstaged; on, a touch stages that battle
# as it always did, which is how it is still run and tested.
func set_turn_based(on: bool) -> void:
	turn_based = on
	for group: EnemyGroup in _groups:
		if is_instance_valid(group):
			group.set_hittable(not on)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Sets everything down on the ground, stands the party where they left off (inside the Tower by
# its south door for a run not yet out, or come home), adopts the packs, the relics and the Tower's
# NPCs, wires the Tower's stations, lift and residents, and starts the music and the bed.
func _ready() -> void:
	_take_run()
	site = BattleSite.over(terrain, waters(), get_world_3d())
	for child: Node in actors.get_children():
		_stand(child)
	if save_data.in_world:
		player.global_position = _standing_at(save_data.world_position)
		player.rotation.y = save_data.world_heading
	else:
		var arrival: Transform3D = tower.arrival()
		player.global_position = arrival.origin + Vector3.UP * ARRIVAL_LIFT
		player.rotation.y = arrival.basis.get_euler().y
	player.reset_physics_interpolation()
	_indoors = tower.holds(player.global_position)
	save_data.in_world = not _indoors
	player.travel_mode = true
	_muster(not _indoors)
	riding = PartyRiding.new()
	riding.name = "Riding"
	add_child(riding)
	riding.setup(player, followers, tower, save_data)
	camera.follow(player)
	ripples.watch(waters(), player)
	deep_guard.watch(player, ripples)
	sand_marks.follow(player)
	grass_bend.follow(player)
	scatter.follow(player)
	night_calls.follow(player)
	wildlife.follow(player)
	_mark_stage(false)
	deep_guard.struck.connect(_on_struck_at_sea)
	player.interacted.connect(_on_interacted)
	_host_npcs(false)
	npcs.recruited.connect(func(_one: Character) -> void: _muster(not _indoors))
	conversation.closed.connect(_on_banter_closed)
	conversation.closed.connect(_on_resident_talked)
	for child: Node in actors.get_children():
		_adopt(child)
	_wire_tower()
	_beacons = Node3D.new()
	_beacons.name = "Beacons"
	add_child(_beacons)
	_raise_beacons()
	PauseMenu.shown.connect(_on_menu_shown)
	_play_place(true)
	_reveal(true)
	_watch()
	pass

# Keeps summoned mounts consistent when the party or its equipment changes.
func _muster(afield: bool = false) -> void:
	super._muster(afield)
	if riding != null:
		riding.sync()
	pass

# Fades what is out of sight in or out, keeps the leader in view through the trees, and sends the
# lift off once the party has boarded it.
func _process(delta: float) -> void:
	_reveal(false)
	_open_sight(not _engaged)
	_board(delta)
	if not _engaged:
		_offer_banter()
		_show_prompt()
		_bed_clock += delta
		if _bed_clock >= BED_CHECK and not _indoors:
			_bed_clock = 0.0
			_play_region_bed(false)
	pass

# Remembers where the party stands and which way its leader faces, except while a fight is
# staged; and settles a fight the packs gave up with someone of the party fallen: they take
# their scar and get up.
func _physics_process(_delta: float) -> void:
	if not _engaged:
		save_data.world_position = Vector2(player.global_position.x, player.global_position.z)
		save_data.world_heading = player.rotation.y
		var inside: bool = tower.holds(player.global_position)
		if inside != _indoors:
			_cross_threshold(inside)
		if not _fallen.is_empty() and not player.down and not _fighting():
			var tale: BattleResult = BattleResult.new()
			save_data.wound_fallen(_fallen, tale)
			_after_fight(tale)
	pass

# Takes the world's monitors back as it leaves, and lets go of the pause menu.
func _exit_tree() -> void:
	for called: String in ["walkers", "grass_tiles", "scatter_instances", "scatter_waiting",
			"site_search_ms"]:
		DevMonitors.unwatch(called)
	if PauseMenu.shown.is_connected(_on_menu_shown):
		PauseMenu.shown.disconnect(_on_menu_shown)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Graphs what the world is carrying in the editor's monitors: the walkers, the grass tiles
# drawn, the scattered instances laid and the cells still to lay, and how long the last
# battle-site search took.
func _watch() -> void:
	DevMonitors.watch("walkers", func() -> int:
			return get_tree().get_nodes_in_group(Walker.GROUP).size())
	DevMonitors.watch("grass_tiles", _grass_tiles)
	DevMonitors.watch("scatter_instances", scatter.placed)
	DevMonitors.watch("scatter_waiting", scatter.waiting)
	DevMonitors.watch("site_search_ms", func() -> float: return _site_ms)
	pass

# How many grass tiles every field draws now, in all its rings.
func _grass_tiles() -> int:
	var total: int = 0
	for child: Node in get_children():
		var field: GrassField = child as GrassField
		if field != null:
			total += field.drawn.x + field.drawn.y + field.drawn.z
	return total

# Finds the companion lingering nearest within reach of the leader, whom a banter is offered with
# when nothing else (something to take, the Tower, an NPC) has the prompt.
func _offer_banter() -> void:
	if player.is_frozen():
		return
	_company = null
	var nearest: float = TALK_REACH
	for one: Follower in followers.walkers():
		var span: float = Walker.flat(one.global_position - player.global_position).length()
		if one.lingering and span < nearest:
			nearest = span
			_company = one
	pass

# Shows what pressing interact would do where the leader stands, nothing while the party is held:
# the one writer of the prompt, so nothing it offers ever clears another's offer.
func _show_prompt() -> void:
	var said: String = "" if player.is_frozen() else _offered()
	if said != hud.prompt_text():
		hud.prompt(said)
	pass

# What pressing interact would do where the leader stands, in the order `_on_interacted()` does
# it: take a relic, use the Tower, talk to an NPC, banter with a companion; empty for nothing.
func _offered() -> String:
	if _relic != null and is_instance_valid(_relic) and _relic.takeable():
		return _relic.cue()
	if not tower.cue().is_empty():
		return tower.cue()
	if not npcs.cue().is_empty():
		return npcs.cue()
	if _company != null and is_instance_valid(_company):
		if _riding_lift():
			return tr("Make Small Talk with %s") % _company.record.display_name
		return tr("Talk with %s") % _company.record.display_name
	return ""

# Talks with a lingering companion, the two turning to each other: the next of the placeholder
# banters, in turn; or, riding the Tower's lift, elevator talk (Roberto, October 2026): the next of
# the placeholder lift talks, the lift riding on through it and the floor it passes shown over it.
func _banter_with(one: Follower) -> void:
	if one == null or not is_instance_valid(one) or not one.lingering:
		return
	_bantering = true
	player.freeze(PlayerBody.Hold.BANTER)
	player.face(one.global_position - player.global_position)
	one.face(player.global_position - one.global_position)
	if _riding_lift():
		var small: Dialogue = load(LIFT_TALKS[_lift_talks_told % LIFT_TALKS.size()]) as Dialogue
		_lift_talks_told += 1
		conversation.open(save_data.leader(), one.record, small, _lift_floor)
		return
	var told: Dialogue = load(BANTERS[_banters_told % BANTERS.size()]) as Dialogue
	_banters_told += 1
	conversation.open(save_data.leader(), one.record, told)
	pass

# Whether the leader rides the Tower's lift between floors.
func _riding_lift() -> bool:
	return tower.lift.moving() and tower.lift.carries(player)

# The floor the lift passes as it carries the leader, and which way it rides, for elevator talk.
func _lift_floor() -> String:
	var at: String = LiftPanel.floor_name(tower.floor_of(player.global_position))
	if not tower.lift.moving():
		return at
	return (tr("Going Up: %s") if tower.lift.rising() else tr("Going Down: %s")) % at

# A banter is over: the party walks on, and the talk is offered again if they still stand by.
func _on_banter_closed() -> void:
	if not _bantering:
		return
	_bantering = false
	player.thaw(PlayerBody.Hold.BANTER)
	pass

# Plays the ambience of the region the leader stands in (the sands, the mountains or the forest),
# changing only once they are well inside another, so walking along a border never flips it back
# and forth; at once, whatever was playing, when `now`. Walking into another region saves on its
# own (GameState.autosave(), which keeps a gap between two).
func _play_region_bed(now: bool) -> void:
	var region: float = terrain.region_at(player.global_position.x, player.global_position.z)
	var wanted: StringName = _bed
	if region > 0.8:
		wanted = BEDS[2]
	elif region > 0.3 and region < 0.7:
		wanted = BEDS[1]
	elif region < 0.2:
		wanted = BEDS[0]
	elif _bed.is_empty():
		wanted = BEDS[2] if region >= 0.5 else BEDS[0]
	if wanted != _bed or now:
		var crossed: bool = not now and not _bed.is_empty()
		_bed = wanted
		AudioManager.play_ambience(_bed)
		if crossed and not _engaged:
			GameState.autosave()
	pass

# Tells the trees where the camera looks at the leader from (where it is drawn from this frame)
# and the circle round the leader, so a tree that covers them on screen is opened there
# (sight.gdshaderinc). Nothing else is ever seen through, and no tree is while a fight stands.
func _open_sight(open: bool) -> void:
	sight_eye = camera.get_camera_transform().origin
	RenderingServer.global_shader_parameter_set(&"sight_eye", sight_eye)
	RenderingServer.global_shader_parameter_set(&"sight_feet",
			player.get_global_transform_interpolated().origin)
	RenderingServer.global_shader_parameter_set(&"sight_body", SIGHT_BODY if open
			else Vector4.ZERO)
	pass

# Tells every piece of dressing where a fight stands, so whatever grows on its stage folds away
# for as long as it lasts, or that none stands.
func _mark_stage(standing: bool) -> void:
	RenderingServer.global_shader_parameter_set(&"stage_area", Vector4(_arena.x, _arena.z,
			_bearing, 1.0 if standing else 0.0))
	RenderingServer.global_shader_parameter_set(&"stage_half",
			Vector2(Battle.FOOTPRINT.x, Battle.FOOTPRINT.z) * 0.5)
	pass

# Wires one pack, relic or NPC, or deletes it outright if this run already cleared, gathered
# or recruited it.
func _adopt(child: Node) -> void:
	var group: EnemyGroup = child as EnemyGroup
	if group != null:
		if save_data.encounters_cleared.has(group.key):
			actors.remove_child(group)
			group.queue_free()
			return
		group.watch(player, terrain, _walkable)
		group.set_hittable(not turn_based)
		group.engaged.connect(_on_engaged)
		group.fallen.connect(_on_pack_fallen)
		_groups.append(group)
		return
	var npc: Npc = child as Npc
	if npc != null:
		npcs.adopt(npc)
		return
	var shard: Pickup = child as Pickup
	if shard != null:
		if save_data.relics_found.has(shard.key):
			actors.remove_child(shard)
			shard.queue_free()
			return
		shard.neared.connect(_on_relic_neared)
		shard.left.connect(_on_relic_left)
		_shards.append(shard)
	pass

# Sets a prop, a pack, a relic or a marker down on the ground under where it was placed, and
# each of a pack's figures under where it stands. The scene only authors where things stand on
# the map; the terrain decides how high that is.
func _stand(child: Node) -> void:
	var prop: Node3D = child as Node3D
	if prop == null or prop is PlayerBody or prop is FollowerGroup:
		return
	prop.global_position = terrain.ground_at(prop.global_position)
	prop.reset_physics_interpolation()
	if prop is EnemyGroup:
		(prop as EnemyGroup).settle(terrain)
	pass

# Where the party stands at a spot of the map coming back to it: on whatever is built there (the
# Tower's steps, its base, its floor) or else on the ground, never inside either, and moved out of
# the Tower's wall or columns should the spot lie in them. A save keeps only the spot, and the
# Tower's floors stand over the sand.
func _standing_at(spot: Vector2) -> Vector3:
	var clear: Vector2 = tower.clear_of_stone(spot)
	var ground: Vector3 = terrain.ground_at(Vector3(clear.x, 0.0, clear.y))
	var hit: PhysicsIntersectRayResult3D = SpaceQuery.ray(get_world_3d(),
			ground + Vector3.UP * STAND_PROBE, ground + Vector3.DOWN * 0.5, PhysicsLayers.WORLD)
	return hit.get_position() if hit != null else ground

# Whether a pack may walk onto a point: dry enough to stand on, and not a cliff.
func _walkable(point: Vector3) -> bool:
	for body: WaterBody in waters():
		if body.depth_at(point.x, point.z) > WADE_LIMIT:
			return false
	return terrain.slope_at(point.x, point.z) < PACK_STEEP

# Where each of the party stands, the leader first, which is where each walks on to the court from.
func _party_spots() -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array([player.global_position])
	for one: Follower in followers.walkers():
		found.append(one.global_position)
	return found

# Fades relics by how close they are, snapping on the first frame. Packs are never faded: they
# are seen from as far as anything is (Roberto, October 2026).
func _reveal(snap: bool) -> void:
	for shard: Pickup in _shards:
		if is_instance_valid(shard) and not shard.is_queued_for_deletion():
			shard.set_alpha(_seen(shard.global_position, shard.faded(), snap))
	pass

# How visible something at that distance should be, eased unless snapping.
func _seen(at: Vector3, was: float, snap: bool) -> float:
	var gap: float = Walker.flat(at - player.global_position).length()
	var seen: float = clampf((player.sight + FADE_BAND - gap) / FADE_BAND, 0.0, 1.0)
	return seen if snap else move_toward(was, seen, FADE_STEP)

# -------------------------------------------------------------------------------------------------

# Takes what lies within reach, uses whatever of the Tower the party stands by (a station, the
# lift, a resident), or talks to whoever they are standing by.
func _on_interacted() -> void:
	if _engaged or player.is_frozen():
		return
	if _relic != null and is_instance_valid(_relic) and _relic.takeable():
		_take(_relic)
		return
	if tower.interact():
		return
	if not npcs.interact():
		_banter_with(_company)
	pass

# Stands a beam of light on every pin the player set on the map (Beacon), on the ground there.
func _raise_beacons() -> void:
	Widgets.clear(_beacons)
	for pin: Vector2 in save_data.map_pins:
		var beam: Beacon = Beacon.new()
		_beacons.add_child(beam)
		beam.global_position = terrain.ground_at(Vector3(pin.x, 0.0, pin.y))
	pass

# The pause menu opening or closing: every pack and the sea's guard hold still while it is up,
# so opening it is a pause though the air of the world goes on moving, and the beacons are raised
# again as it closes, since its map is where pins are set.
func _on_menu_shown(open: bool) -> void:
	for group: EnemyGroup in _groups:
		if is_instance_valid(group):
			group.hold(open)
	deep_guard.hold(open)
	if not open:
		_raise_beacons()
	pass

# Remembers what lies within reach, to take on the interact key.
func _on_relic_neared(shard: Pickup) -> void:
	_relic = shard
	pass

# Takes the offer back once the party walks out of reach.
func _on_relic_left(shard: Pickup) -> void:
	if shard != _relic:
		return
	_relic = null
	pass

# Takes what a pickup holds into the bag, once, plays it away, and says what came in, a notice
# an article down the left of the screen.
func _take(shard: Pickup) -> void:
	var held: Dictionary[Article, int] = shard.contents()
	_relic = null
	if not save_data.stow(shard.key, held):
		return
	_shards.erase(shard)
	shard.vanish()
	for article: Article in held:
		hud.notice_item(article, held[article])
	AudioManager.play_sound(&"gather")
	pass

# -------------------------------------------------------------------------------------------------

# The party and a pack touched: the fight is staged where the pack stands, the battlefield
# turned to face the way the party came, with what stands on it hidden and everyone walking on
# from where they stood.
func _on_engaged(group: EnemyGroup) -> void:
	if not turn_based or _engaged or group.encounter == null or SceneManager.busy():
		return
	_engaged = true
	_foe = group
	player.freeze(PlayerBody.Hold.BATTLE)
	var searching: int = Time.get_ticks_usec()
	_bearing = site.bearing_toward(group.global_position, player.global_position, camera.yaw())
	_arena = site.staged(group.global_position, _bearing)
	if not site.is_dry(_arena, _bearing):
		_arena = site.clearing(group.global_position, _bearing)
	_hidden = site.blockers(_arena, _bearing)
	_site_ms = float(Time.get_ticks_usec() - searching) / 1000.0
	for shard: Pickup in _shards:
		if is_instance_valid(shard) and BattleSite.covers(_arena, _bearing, shard.global_position):
			_hidden.append(shard)
	for other: EnemyGroup in _groups:
		if other != group and is_instance_valid(other) \
				and BattleSite.covers(_arena, _bearing, other.global_position):
			_hidden.append(other)
	actors.process_mode = Node.PROCESS_MODE_DISABLED
	var at: Vector3 = player.global_position
	GameState.start_battle(group.encounter, group.key, Vector2(at.x, at.z), _party_spots(),
			group.spots())
	SceneManager.swap(_host)
	pass

# Every foe of a pack fell to the party's blows: the fight is won. It is folded into the run as
# a fight of turns was (`SaveData.apply_result()`): the experience, Sora and loot of the pack and
# of each of its foes, the pack recorded as cleared, a scar for whoever of the party fell in
# it, and half of what each pool lost given back; whoever lay fallen gets up; the HUD says what
# was won.
func _on_pack_fallen(group: EnemyGroup) -> void:
	_groups.erase(group)
	var tale: BattleResult = _tale(true)
	for beast: Nightmare in group.encounter.foes:
		tale.experience += beast.experience
		tale.currency += beast.currency
		for spoil: Item in beast.loot:
			tale.loot.append(spoil.duplicate() as Item)
	save_data.apply_result(tale, BattleRequest.against(group.encounter, group.key,
			save_data.encounters_cleared.size()))
	GameState.result = tale
	group.queue_free()
	_after_fight(tale)
	hud.announce(tr("%d Experience, %d Sora") % [tale.experience, tale.currency])
	pass

# Someone of the party fell: the attribute their fall scars is rolled now (from the run's own
# luck), to be taken when the fight is settled. A companion lies where they fell until then.
# The leader falling is the fight lost: it is folded into the run as a lost fight of turns
# was, and the party wakes at the Tower (or the journey ends, as the difficulty has it).
func _on_party_fell(one: Walker) -> void:
	if one.record == null or turn_based:
		return
	_rolls.seed = hash(String(one.record.id)) + save_data.experience \
			+ save_data.encounters_cleared.size() * 7919
	_fallen[one.record] = [_rolls.randi_range(0, Attributes.NAMES.size() - 1)]
	if one != player:
		return
	player.freeze(PlayerBody.Hold.BATTLE)
	var tale: BattleResult = _tale(false)
	tale.banished = true
	save_data.apply_result(tale, null)
	GameState.result = tale
	_fallen.clear()
	hud.announce(tr("The party falls."))
	var waking: Tween = create_tween()
	waking.tween_interval(DEFEAT_STAY)
	waking.tween_callback(func() -> void:
			if tale.perished:
				GameState.end_journey()
				SceneManager.go_to(SceneManager.TITLE)
			else:
				SceneManager.go_to(SceneManager.WORLD))
	pass

# How the party stands as a fight out in the world ends, as a fight of turns reported it: what
# everyone has left of their pools, and who fell.
func _tale(won: bool) -> BattleResult:
	var tale: BattleResult = BattleResult.new()
	tale.won = won
	for one: Character in save_data.party():
		var kept: Vitals = one.vitals()
		kept.life = one.pool_left(Vitals.Pool.LIFE)
		kept.power = one.pool_left(Vitals.Pool.POWER)
		kept.essence = one.pool_left(Vitals.Pool.ESSENCE)
		tale.left[one] = kept
	for one: Character in _fallen:
		tale.fell[one] = _fallen[one]
	return tale

# After a fight is settled: nobody is owed a scar any more, whoever lay fallen gets up, the
# party is formed again if it lost someone for good, and the HUD reads everyone anew.
func _after_fight(tale: BattleResult) -> void:
	_fallen.clear()
	for one: Follower in followers.walkers():
		one.rise()
	if not tale.lost_forever.is_empty():
		_muster(not _indoors)
	for line: String in tale.scars:
		hud.announce(line)
	hud.refresh_party()
	pass

# Whether any pack has come to blows with the party, or is about to.
func _fighting() -> bool:
	for group: EnemyGroup in _groups:
		if is_instance_valid(group) and (group.mood == EnemyGroup.Mood.CHASE
				or group.mood == EnemyGroup.Mood.ALERT):
			return true
	return false

# The deep sea's guard struck a swimmer out too far: the fight is staged where they are, on the
# water itself, which a floor under the surface holds up for as long as it lasts. With no fight
# of turns to stage, it only carries the party back to the shallows.
func _on_struck_at_sea() -> void:
	if _engaged or SceneManager.busy():
		return
	if not turn_based:
		_bring_ashore()
		followers.regroup()
		deep_guard.calm()
		player.shelter(RESPITE)
		return
	_engaged = true
	_foe = null
	player.freeze(PlayerBody.Hold.BATTLE)
	_arena = Vector3(player.global_position.x, sea.level, player.global_position.z)
	_bearing = camera.yaw()
	_sea_floor = StaticBody3D.new()
	_sea_floor.name = "SeaFloor"
	_sea_floor.collision_layer = PhysicsLayers.GROUND
	_sea_floor.collision_mask = 0
	var hull: CollisionShape3D = CollisionShape3D.new()
	var slab: BoxShape3D = BoxShape3D.new()
	slab.size = SEA_FLOOR
	hull.shape = slab
	_sea_floor.add_child(hull)
	add_child(_sea_floor)
	_sea_floor.global_position = _arena - Vector3.UP * SEA_FLOOR.y * 0.5
	_hidden = []
	actors.process_mode = Node.PROCESS_MODE_DISABLED
	GameState.start_battle(deep_guard.encounter, DeepSeaGuard.KEY,
			Vector2(_arena.x, _arena.z))
	SceneManager.swap(_host)
	pass

# Carries the party back from the deep sea to the nearest shallows toward the middle of the
# island, where they come round after a fight out there.
func _bring_ashore() -> void:
	var toward: Vector3 = Walker.flat(-player.global_position).normalized()
	var spot: Vector3 = player.global_position
	while sea.depth_at(spot.x, spot.z) > ASHORE_DEPTH and Walker.flat(spot).length() > 1.0:
		spot += toward * ASHORE_STEP
	player.global_position = terrain.ground_at(spot)
	player.reset_physics_interpolation()
	save_data.world_position = Vector2(spot.x, spot.z)
	pass

# Builds the battle in place, turned to its bearing, hands it the fight's request, folds its
# result into the run when it ends, and hides the world behind it.
func _host() -> void:
	battle = BATTLE.instantiate() as Battle
	battle.name = "Battle"
	battle.hosted = true
	battle.request = GameState.battle_request
	battle.ended.connect(GameState.finish_battle)
	battle.position = _arena
	battle.rotation.y = _bearing
	add_child(battle)
	battle.camera.enter_from(camera.global_transform)
	battle.dismissed.connect(_on_dismissed)
	_mark_stage(true)
	sand_marks.follow(battle)
	grass_bend.follow(battle)
	player.hide()
	followers.hide()
	if _foe != null:
		_foe.hide()
	hud.hide()
	for thing: Node3D in _hidden:
		thing.hide()
	pass

# Sends the party on from a finished fight: title, tower, a reload, or back to walking.
func _on_dismissed() -> void:
	var tale: BattleResult = GameState.result
	if tale != null and tale.perished:
		GameState.end_journey()
		SceneManager.go_to(SceneManager.TITLE)
	elif tale != null and tale.banished or not save_data.in_world:
		SceneManager.go_to(SceneManager.WORLD)
	else:
		SceneManager.swap(_disband)
	pass

# Tears the battle down and hands the sands back, with a moment's shelter from the packs.
func _disband() -> void:
	if battle != null:
		remove_child(battle)
		battle.queue_free()
		battle = null
	_mark_stage(false)
	if _foe != null and save_data.encounters_cleared.has(_foe.key):
		_groups.erase(_foe)
		actors.remove_child(_foe)
		_foe.queue_free()
	elif _foe != null:
		_foe.show()
		_foe.calm()
	_foe = null
	for thing: Node3D in _hidden:
		if is_instance_valid(thing):
			thing.show()
	_hidden.clear()
	actors.process_mode = Node.PROCESS_MODE_INHERIT
	if _sea_floor != null:
		_sea_floor.queue_free()
		_sea_floor = null
		_bring_ashore()
		deep_guard.calm()
	player.show()
	followers.show()
	sand_marks.follow(player)
	grass_bend.follow(player)
	_muster(true)
	camera.make_current()
	hud.show()
	player.thaw(PlayerBody.Hold.BATTLE)
	player.shelter(RESPITE)
	AudioManager.play_music(&"world")
	_play_region_bed(true)
	_engaged = false
	pass

# -------------------------------------------------------------------------------------------------

# Hands the Tower the run and the leader; adopts
# the NPCs who keep it, and answers what it asks for: its prompt, its stations' panels, the
# lift's floors, a talk with a resident, and the party carried up or down by the lift.
func _wire_tower() -> void:
	tower.setup(save_data, player)
	for keeper: Npc in tower.npcs():
		npcs.adopt(keeper)
	tower.station_used.connect(_on_station)
	tower.lift_wanted.connect(_on_lift_wanted)
	tower.talk_asked.connect(_converse)
	tower.lift_arrived.connect(_on_lift_arrived)
	for panel: Control in [party_panel, tower_panel, rest_panel, lift_panel]:
		panel.connect(&"closed", _shut)
	party_panel.changed.connect(_on_party_changed)
	rest_panel.rested.connect(tower.settle_folk)
	lift_panel.chosen.connect(_on_floor_chosen)
	pass

# Walks the party over the Tower's threshold, in or out, with spectral mounts dismissed at the
# base and their shapes and animals keeping them company;
# the Tower's music and bed inside and the region's outside; and saved on its own, as crossing
# into another area is.
func _cross_threshold(inside: bool) -> void:
	_indoors = inside
	save_data.in_world = not inside
	_muster(not inside)
	_play_place(false)
	GameState.autosave()
	pass

# Plays the music and the bed of where the party stands: the Tower's, or the world's and its
# region's.
func _play_place(now: bool) -> void:
	if _indoors:
		AudioManager.play_music(&"hub")
		AudioManager.play_ambience(&"tower")
		_bed = &""
		return
	AudioManager.play_music(&"world")
	_play_region_bed(now or _bed.is_empty())
	pass

# Opens the panel a station of the Tower stands for; the mirror, a placeholder for changing how
# the Dreamer looks, only says that nothing happens.
func _on_station(kind: TowerStation.Kind) -> void:
	match kind:
		TowerStation.Kind.MUSTER:
			_show(party_panel)
			party_panel.open(save_data)
		TowerStation.Kind.FORGE:
			_show(tower_panel)
			tower_panel.open(save_data)
		TowerStation.Kind.BERTH:
			_show(rest_panel)
			rest_panel.open(save_data)
		TowerStation.Kind.MIRROR:
			hud.announce(tr("Nothing happens."))
			AudioManager.play_press(AudioManager.PRESS_SOUND)
	pass

# Opens the lift's floors from its deck.
func _on_lift_wanted(at: int) -> void:
	_show(lift_panel)
	lift_panel.open(at)
	pass

# Seats the party on the lift for the floor picked, holding the leader on it while they board; it
# sets off once they have (`_board()`).
func _on_floor_chosen(index: int) -> void:
	_shut()
	_bound_for = index
	_boarding = 0.0
	player.freeze(PlayerBody.Hold.LIFT)
	followers.board(tower.lift, tower.lift.seats(followers.walkers().size()
			+ followers.summoned().size()))
	AudioManager.play_press(AudioManager.PRESS_SOUND)
	pass

# While the party boards the lift: once everyone stands at their seat, or `BOARD_WAIT` has passed
# (anyone still off it set there), it sets off with them all, and the leader may walk its deck.
func _board(delta: float) -> void:
	if _bound_for < 0:
		return
	_boarding += delta
	if not followers.seated() and _boarding < BOARD_WAIT:
		return
	followers.seat_stragglers()
	tower.send_lift(_bound_for)
	_bound_for = -1
	player.thaw(PlayerBody.Hold.LIFT)
	pass

# The lift has stopped: if it carried the leader, the party it carried with them gets off and
# follows them again.
func _on_lift_arrived(_index: int) -> void:
	if tower.lift.carries(player):
		followers.alight(player)
	pass

# Opens a panel and holds the party still behind it.
func _show(panel: Control) -> void:
	_open = panel
	player.freeze(PlayerBody.Hold.PANEL)
	pass

# Closes the open panel and hands the party back their feet.
func _shut() -> void:
	if _open != null:
		_open.hide()
	_open = null
	player.thaw(PlayerBody.Hold.PANEL)
	pass

# Re-forms the trail and re-seats the residents after the marching party changed.
func _on_party_changed() -> void:
	_muster(not _indoors)
	tower.settle_folk()
	pass

# Talks with a resident of the Tower: holds both still and turns them to face the leader.
func _converse(one: Resident) -> void:
	player.freeze(PlayerBody.Hold.RESIDENT)
	one.hold(true, player.global_position)
	_resident = one
	conversation.open(save_data.leader(), one.record, one.record.talk())
	pass

# Ends a talk with a resident and frees everyone; an NPC's or a companion's talk is another's.
func _on_resident_talked() -> void:
	if _resident == null:
		return
	if is_instance_valid(_resident):
		_resident.hold(false)
	_resident = null
	player.thaw(PlayerBody.Hold.RESIDENT)
	pass
