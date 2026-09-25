class_name Battle
extends Node3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal ended(result: BattleResult)
signal dismissed()

# -------------------------------------------------------------------------------------------------

const UNIT: PackedScene = preload("res://characters/entity.tscn")
const NIGHT: PackedScene = preload("res://world/night.tscn")
const GROUND: PackedScene = preload("res://world/terrain/terrain.tscn")

const STOP_TIME: float = 0.1
const STOP_SCALE: float = 0.2
const HIT_JOLT: float = 0.0
const CRIT_JOLT: float = 0.05
const FELL_JOLT: float = 0.08
const FOOTPRINT: Vector3 = Vector3(32.0, 2.0, 32.0)
const STAGE: Vector3 = FOOTPRINT + Vector3(Formation.MARCH_BACK * 2.0, 0.0, 0.0)

# -------------------------------------------------------------------------------------------------

@export var allies: Array[Character] = []
@export var foes: Array[Nightmare] = []
@export var villains: Array[Character] = []
@export var events: Array[BattleEvent] = []
@export var luck: int = 1
@export var hosted: bool = false

# -------------------------------------------------------------------------------------------------

@onready var camera: BattleCamera = %Camera
@onready var formation: Formation = %Formation
@onready var entities: Node3D = %Entities
@onready var runner: ActionRunner = %Runner
@onready var cycle: TurnCycle = %Cycle
@onready var controller: PlayerController = %Controller
@onready var hud: BattleHud = %Hud
@onready var goals_nest: Node = %Goals
@onready var result_screen: ResultScreen = %Result

var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
var blends: HazardReactions = null
var inventory: Inventory = null
var reply: int = -1
var banished: bool = false
var fled: bool = false
var permadeath: bool = false
var watched: Entity = null

var _looked: Entity = null

var _fallen: Dictionary[Entity.Team, int] = {}
var _starts: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
var _marked: Dictionary[BattleEvent, BattleArea] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# Everyone still standing on the field, either side.
func units() -> Array[Entity]:
	var found: Array[Entity] = []
	for child: Node in entities.get_children():
		var unit: Entity = child as Entity
		if unit != null and unit.alive():
			found.append(unit)
	return found

# Puts the camera and the HUD on one ally, without giving away whose turn it is.
func focus(unit: Entity) -> void:
	if unit == null or not unit.alive():
		return
	watched = unit
	camera.follow(unit, enemy_middle(unit))
	hud.follow(unit)
	pass

# The mean position of a unit's enemies, which is what they turn to face.
func enemy_middle(unit: Entity) -> Vector3:
	var roll: Array[Entity] = []
	for one: Entity in units():
		if one.hostile(unit):
			roll.append(one)
	return Battle.middle_of(roll)

# The mean position of a roll of bodies, or INF when the roll is empty.
static func middle_of(roll: Array[Entity]) -> Vector3:
	if roll.is_empty():
		return Vector3.INF
	var middle: Vector3 = Vector3.ZERO
	for one: Entity in roll:
		middle += one.global_position
	return middle / float(roll.size())

# Whether a unit has any deed it can both afford and aim at something.
func can_act(unit: Entity) -> bool:
	if unit == null or not unit.alive():
		return false
	for deed: Action in unit.menu():
		if deed.affordable(unit) and not deed.targets(unit, self).is_empty():
			return true
	return false

# Whether the camera is on whoever is taking the turn; orders are refused when it is not.
func acting() -> bool:
	return watched == null or cycle.current == null or watched == cycle.current

# Walks the watched ally one step along the party, which Q and E do.
func shift_focus(step: int) -> void:
	var line: Array[Entity] = side(Entity.Team.ALLY)
	if line.is_empty():
		return
	var index: int = maxi(line.find(watched), 0)
	focus(line[posmod(index + step, line.size())])
	pass

# Every reaction a hostile unit could interrupt a pending outcome with.
func replies(pending: Outcome) -> Array[ReactionOffer]:
	var found: Array[ReactionOffer] = []
	if pending == null or pending.order == null:
		return found
	for unit: Entity in units():
		if not unit.hostile(pending.order.actor) or unit.skips():
			continue
		for deed: Action in unit.deeds():
			if deed.affordable(unit) and deed.answers(unit, pending, self):
				found.append(ReactionOffer.of(unit, deed))
	return found

# Puts a reaction offer to the player and waits for the answer.
func ask(offer: ReactionOffer) -> void:
	reply = -1
	hud.ask(offer)
	pass

# Takes the player's answer to a reaction offer.
func answer(yes: bool) -> void:
	reply = 1 if yes else 0
	hud.ask(null)
	pass

# Has a unit the AI plays say what it will do on its next turn (Tactics.declare()); a unit the
# player commands says nothing.
func declare(unit: Entity) -> void:
	if unit == null or not unit.alive():
		return
	var driven: bool = unit.team == Entity.Team.FOE or unit.turncoat()
	unit.declared = unit.tactics().declare(unit, self) if driven else null
	pass

# Shows what every foe has declared: the words over its head, and for harm, a red ring under
# whoever it named and a red line inside every area it, or the battleground, means to strike.
# How hard each will land shows only when someone in the party can see that far
# (Rule.foresight).
func show_intents() -> void:
	var seer: bool = false
	for unit: Entity in side(Entity.Team.ALLY):
		seer = seer or unit.foresight()
	var named: Dictionary[Entity, bool] = {}
	var warned: Dictionary[BattleArea, String] = {}
	for unit: Entity in units():
		var aim: Intent = unit.declared if unit.declared != null \
				and unit.declared.standing() else null
		var harm: bool = aim != null and aim.harmful()
		unit.intend(aim.label(seer) if aim != null else "", harm)
		if not harm:
			continue
		elif aim.target != null:
			named[aim.target] = true
		else:
			warned[aim.area] = Battle._listed(warned.get(aim.area, ""), unit.title())
	for event: BattleEvent in _marked:
		warned[_marked[event]] = Battle._listed(warned.get(_marked[event], ""),
				event.display_name)
	for unit: Entity in units():
		unit.set_threat(named.has(unit))
	for area: BattleArea in formation.areas():
		area.set_threat(warned.get(area, ""))
	pass

# The battleground's own turn, at the close of a round: every area an event marked last time is
# struck, and every event whose round has come marks the area where the party stands thickest.
func stir_events(number: int) -> void:
	for event: BattleEvent in _marked:
		runner.react(_eruption(event, _marked[event]))
	_marked.clear()
	for event: BattleEvent in events:
		var due: bool = number >= event.first \
				and (number - event.first) % maxi(event.every, 1) == 0
		var spot: BattleArea = _thickest() if due else null
		if spot != null:
			_marked[event] = spot
			hud.tell("%s gathers over %s" % [event.display_name, spot.display_name])
	show_intents()
	pass

# The battle log line for an order: who does what to whom.
static func deed_line(order: Order) -> String:
	if order.action is Move:
		return "%s walks to %s" % [order.actor.title(), order.area.display_name] \
				if order.area != null else "%s walks on" % order.actor.title()
	var aim: String = ""
	if order.target != null and order.target != order.actor:
		aim = " on %s" % order.target.title()
	elif order.area != null:
		aim = " on %s" % order.area.display_name
	return "%s uses %s%s" % [order.actor.title(), order.action.display_name, aim]

# Everyone still standing on one team.
func side(team: Entity.Team) -> Array[Entity]:
	var found: Array[Entity] = []
	for unit: Entity in units():
		if unit.team == team:
			found.append(unit)
	return found

# The objectives this battle is fought under.
func goals() -> Array[Objective]:
	var found: Array[Objective] = []
	for child: Node in goals_nest.get_children():
		var goal: Objective = child as Objective
		if goal != null:
			found.append(goal)
	return found

# How many of one team have gone down.
func fallen(team: Entity.Team) -> int:
	return _fallen.get(team, 0)

# -------------------------------------------------------------------------------------------------

# 1 won, 0 lost, -1 still fighting, read off the objectives.
func verdict() -> int:
	if banished or fled:
		return 0
	for goal: Objective in goals():
		if goal.kind == Objective.Kind.LOSE and goal.met():
			return 0
	var wins: Array[Objective] = []
	for goal: Objective in goals():
		if goal.kind == Objective.Kind.WIN:
			wins.append(goal)
	if wins.is_empty():
		return -1
	for goal: Objective in wins:
		if not goal.met():
			return -1
	return 1

# The contest of legs that decides whether the party can run, or null with nobody to run from.
func escape_check() -> SkillCheck:
	var runner_unit: Entity = cycle.current if cycle.current != null else null
	var foes_left: Array[Entity] = side(Entity.Team.FOE)
	var quarry: Entity = foes_left.front() if not foes_left.is_empty() else null
	if runner_unit == null or quarry == null:
		return null
	return SkillCheck.between(runner_unit, _legs(Entity.Team.ALLY), quarry, _legs(Entity.Team.FOE))

# Tries to run: a win ends the fight, a loss costs the turn.
func flee() -> void:
	if fled:
		return
	var check: SkillCheck = escape_check()
	if check == null:
		return
	if not check.roll(rolls):
		hud.tell("The way out is closed")
		cycle.current.show_popup("Blocked", Entity.POP_TINT)
		hud.turn_asked.emit()
		return
	fled = true
	controller.sleep()
	hud.tell("Away into the sands")
	AudioManager.play_sound(&"shift")
	pass

# The combined Dexterity of one team, which is what a flight is contested with.
func _legs(team: Entity.Team) -> int:
	var total: int = 0
	for one: Entity in side(team):
		total += one.score(Attributes.Kind.DEXTERITY)
	return total

# -------------------------------------------------------------------------------------------------

# Marches both sides on under the wide shot, each from where it stood in the world when there
# is one, and returns how long that takes.
func open_stage() -> float:
	var starts: Dictionary[Entity, Vector3] = {}
	for unit: Entity in units():
		var spots: PackedVector3Array = _starts[0 if unit.team == Entity.Team.ALLY else 1]
		if unit.rank < spots.size():
			starts[unit] = spots[unit.rank]
	var walk: float = formation.march_in(cycle.march_time, starts)
	camera.frame_field()
	return walk

# The victory beat: camera wide on the winners, music fading, survivors turned to face it.
func hail() -> void:
	var won: bool = verdict() == 1
	watched = null
	camera.mark(Vector3.INF)
	camera.frame_field(to_local(_rally(won)))
	AudioManager.fade_music()
	for unit: Entity in side(Entity.Team.ALLY if won else Entity.Team.FOE):
		unit.turn_to(camera.global_position)
		if won:
			unit.cheer()
	pass

# The mean position of the winning side, which the closing shot frames.
func _rally(won: bool) -> Vector3:
	var middle: Vector3 = Battle.middle_of(side(Entity.Team.ALLY if won else Entity.Team.FOE))
	return middle if middle.is_finite() else global_position

# Reads the battle into a result, folds it into the run and shows the result screen.
func finish() -> void:
	var tale: BattleResult = BattleResult.of(self, verdict() == 1)
	tale.banished = banished
	tale.fled = fled
	GameState.finish_battle(tale)
	result_screen.show_result(tale)
	ended.emit(tale)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the whole battle: the request, the sides, the goals, the wiring and the music.
func _ready() -> void:
	if not hosted:
		add_child(NIGHT.instantiate())
		add_child(GROUND.instantiate())
	var battle_request: BattleRequest = GameState.battle_request
	if battle_request != null:
		foes = battle_request.encounter.foes
		villains = battle_request.encounter.villains
		events = battle_request.encounter.events
		luck = battle_request.luck
		_starts = [battle_request.ally_spots, battle_request.foe_spots]
	rolls.seed = luck
	blends = HazardReactions.table()
	inventory = GameState.save_data.inventory if battle_request != null \
			and GameState.save_data != null else Inventory.new()
	permadeath = battle_request != null and GameState.save_data != null \
			and GameState.save_data.difficulty == SaveData.Difficulty.DUSK
	formation.setup(self)
	runner.setup(self)
	runner.felled.connect(_on_felled)
	runner.stepped.connect(func(_step: Step) -> void:
			formation.refresh_placements()
			AudioManager.play_sound(&"shift"))
	runner.weathered.connect(_on_weathered)
	runner.struck.connect(_on_struck)
	runner.flowed.connect(_on_flowed)
	runner.checked.connect(_on_checked)
	runner.ended.connect(_on_settled)
	runner.broke.connect(func(unit: Entity) -> void: hud.tell("%s is Broken" % unit.title()))
	controller.glanced.connect(_on_glanced)
	hud.minimap.hovered.connect(_on_court_hover)
	hud.minimap.picked.connect(_on_court_press)
	hud.targets.hovered.connect(_on_court_hover)
	hud.targets.picked.connect(_on_court_press)
	hud.fled.connect(flee)
	controller.passed.connect(_on_turn_asked)
	controller.previewed.connect(_on_previewed)
	controller.picked.connect(_on_picked)
	runner.began.connect(_on_began)
	runner.settled.connect(_shot)
	cycle.turn_opened.connect(func(unit: Entity) -> void:
			unit.act(true)
			face_foes(unit)
			focus(unit)
			show_intents())
	cycle.turn_closed.connect(func(unit: Entity) -> void:
			unit.act(false)
			declare(unit)
			show_intents())
	cycle.round_opened.connect(_on_round_opened)
	hud.turn_asked.connect(_on_turn_asked)
	hud.deed_asked.connect(controller.aim_with)
	result_screen.moved_on.connect(_on_moved_on)
	if battle_request != null and GameState.save_data != null:
		_enlist(GameState.save_data.party())
	else:
		_enlist(_copies(allies))
	_haunt(foes)
	_invade(_copies(villains))
	formation.refresh_placements()
	for goal: Objective in goals():
		goal.setup(self)
	controller.start(self)
	cycle.start(self)
	hud.setup(self)
	AudioManager.play_music(&"battle")
	AudioManager.play_ambience(&"battle")
	pass

# Steps the turn cycle and the player controller.
func _process(delta: float) -> void:
	cycle.process(delta)
	controller.process(delta)
	pass

# Tracks what the mouse is over and walks the watched ally with the focus keys.
func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		var point: Vector2 = motion.position
		var under: Entity = null
		for one: Entity in units():
			if one.covers(point):
				under = one
		if under != _looked:
			_looked = under
			_peek()
	if event.is_action_pressed(&"focus_left"):
		shift_focus(-1)
	elif event.is_action_pressed(&"focus_right"):
		shift_focus(1)
	else:
		return
	get_viewport().set_input_as_handled()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Deep copies of a roll of Characters, so a standalone battle never edits the authored ones.
func _copies(roll: Array[Character]) -> Array[Character]:
	var found: Array[Character] = []
	for one: Character in roll:
		found.append(one.copied())
	return found

# Puts the party on the field as allies, in roster order.
func _enlist(party: Array[Character]) -> void:
	for index: int in range(party.size()):
		var unit: Entity = UNIT.instantiate() as Entity
		unit.character = party[index]
		unit.team = Entity.Team.ALLY
		unit.rank = index
		unit.name = "Ally%d" % (index + 1)
		_join(unit)
	pass

# Puts a roll of Nightmares on the field as foes.
func _haunt(roll: Array[Nightmare]) -> void:
	for index: int in range(roll.size()):
		var unit: Entity = UNIT.instantiate() as Entity
		unit.nightmare = roll[index]
		unit.team = Entity.Team.FOE
		unit.rank = index
		unit.name = "Foe%d" % (index + 1)
		_join(unit)
	pass

# Puts a roll of Characters on the field as foes, for a villain.
func _invade(roll: Array[Character]) -> void:
	for index: int in range(roll.size()):
		var unit: Entity = UNIT.instantiate() as Entity
		unit.character = roll[index]
		unit.team = Entity.Team.FOE
		unit.rank = foes.size() + index
		unit.name = "Villain%d" % (index + 1)
		_join(unit)
	pass

# Adds one body to the field and deploys it, deleting it again if there is nowhere to stand.
func _join(unit: Entity) -> void:
	unit.battle = self
	entities.add_child(unit)
	unit.rebuild()
	if not formation.deploy(unit, unit.row()):
		entities.remove_child(unit)
		unit.queue_free()
	pass

# -------------------------------------------------------------------------------------------------

# A unit going down: companions collapse, everything else sinks, the camera pushes in, and
# whoever meant to strike it next picks someone else.
func _on_felled(unit: Entity) -> void:
	hud.tell("%s falls" % unit.title())
	unit.declared = null
	unit.intend("")
	unit.set_threat(false)
	for other: Entity in units():
		if other != unit and other.declared != null and other.declared.target == unit:
			declare(other)
	_fallen[unit.team] = _fallen.get(unit.team, 0) + 1
	var dies: bool = permadeath and unit.character != null and not unit.character.immortal()
	if unit.character != null and unit.team == Entity.Team.ALLY and not dies:
		unit.collapse()
		banished = banished or (unit.character.immortal() and unit.character.doomed())
	else:
		unit.sink()
	formation.rearrange(unit.area)
	formation.refresh_placements()
	camera.punch(unit.global_position)
	camera.jolt(FELL_JOLT)
	_hitstop()
	AudioManager.play_sound(&"fell")
	pass

# A hazard changing: a sound, and the reaction's note in the log if it has one.
func _on_weathered(sky: HazardChange) -> void:
	AudioManager.play_sound(&"weather")
	if not sky.note.is_empty():
		hud.tell(sky.note)
	pass

# A blow landing: the flash, the number, the shake, and a hitstop on a critical.
func _on_struck(blow: Hit) -> void:
	camera.mark(blow.target.global_position)
	blow.target.flash(Entity.HURT_TINT)
	if blow.critical:
		blow.target.show_popup("%d!" % blow.amount, Entity.CRIT_TINT)
		camera.jolt(CRIT_JOLT)
		_hitstop()
		AudioManager.play_sound(&"crit")
	else:
		blow.target.show_popup(str(blow.amount), Entity.POP_TINT)
		camera.jolt(HIT_JOLT)
		AudioManager.play_sound(&"hit")
	pass

# A pool moving: the number floated over the unit, green up and red down.
func _on_flowed(flow: PoolChange) -> void:
	if flow.amount == 0:
		return
	var shade: Color = Entity.HEAL_TINT if flow.amount > 0 else Entity.HURT_TINT
	flow.unit.show_popup("%+d %s" % [flow.amount, Vitals.POOLS[flow.pool].to_lower()], shade)
	pass

# A check rolling: the result over the roller, and a line in the log.
func _on_checked(gate: CheckGate) -> void:
	for one: SkillCheck in gate.checks:
		one.actor.show_popup("%s %d" % ["SUCCESS" if one.passed else "FAIL", one.total], Entity.POP_TINT)
		hud.tell("%s %s at %s" % [one.actor.title(), "holds" if one.passed else "fails",
				Skills.NAMES[one.skill]])
	pass

# Slows time to a crawl for a moment, for the weight of a critical or a kill.
func _hitstop() -> void:
	if Engine.time_scale < 1.0:
		return
	Engine.time_scale = STOP_SCALE
	var beat: SceneTreeTimer = get_tree().create_timer(STOP_TIME, true, false, true)
	beat.timeout.connect(func() -> void: Engine.time_scale = 1.0)
	pass

# Relights the field once an action has played out, and redraws where everyone stands and what
# every foe means to do.
func _on_settled(_outcome: Outcome) -> void:
	controller.refresh_targets()
	formation.refresh_placements()
	show_intents()
	pass

# A round opening: anyone the AI plays that has not yet said what it will do says it now, which
# is everyone on the first round.
func _on_round_opened(_number: int) -> void:
	for unit: Entity in units():
		if unit.declared == null:
			declare(unit)
	show_intents()
	pass

# What a battlefield event does to the area it marked: a blow past Guard to everyone standing
# there, and the hazard it leaves behind.
func _eruption(event: BattleEvent, spot: BattleArea) -> Outcome:
	var made: Outcome = Outcome.natural()
	for unit: Entity in formation.within(spot):
		made.blows.append(Hit.upon(unit, null, event.harm))
	if event.hazard != null:
		made.weathers.append(HazardChange.over(spot, event.hazard, event.rounds))
	if not made.barren():
		hud.tell("%s breaks over %s" % [event.display_name, spot.display_name])
	return made

# The area holding the most of the party, or null when the party stands nowhere.
func _thickest() -> BattleArea:
	var best: BattleArea = null
	var most: int = 0
	for area: BattleArea in formation.areas():
		var count: int = formation.crew(area, Entity.Team.ALLY).size()
		if count > most:
			best = area
			most = count
	return best

# A list of names with one more on the end.
static func _listed(roll: String, one: String) -> String:
	return one if roll.is_empty() else "%s, %s" % [roll, one]

# Puts the camera back on the acting unit when a deed is picked, and releases it when dropped.
func _on_picked(deed: Action) -> void:
	if deed != null and cycle.current != null:
		focus(cycle.current)
	else:
		camera.mark(Vector3.INF)
		_shot()
	pass

# An action starting: the log line, the camera on the actor, leaning at its target.
func _on_began(outcome: Outcome) -> void:
	var order: Order = outcome.order if outcome != null else null
	if order == null or order.actor == null:
		return
	hud.tell(Battle.deed_line(order))
	camera.follow(order.actor, enemy_middle(order.actor))
	var mark: Node3D = order.area
	if order.target != null:
		mark = order.target
	camera.mark(mark.global_position if mark != null else Vector3.INF)
	pass

# Restores the resting shot: the watched ally, the acting unit, or the wide field.
func _shot() -> void:
	face_all()
	camera.mark(Vector3.INF)
	if watched != null and watched.alive():
		camera.follow(watched, enemy_middle(watched))
	elif cycle.current != null and cycle.current.alive():
		camera.follow(cycle.current, enemy_middle(cycle.current))
	else:
		camera.frame_field()
	pass

# Turns everyone to face the middle of their enemies.
func face_all() -> void:
	for one: Entity in units():
		face_foes(one)
	pass

# Turns one unit to face the middle of its enemies.
func face_foes(unit: Entity) -> void:
	if unit == null or not unit.alive():
		return
	var middle: Vector3 = enemy_middle(unit)
	if middle.is_finite():
		unit.turn_to(middle)
	pass

# Repaints the hover plates when the controller's aim changes.
func _on_glanced(_unit: Entity) -> void:
	_peek()
	pass

# Shows the name and Life bar over whoever the mouse or the aim is on.
func _peek() -> void:
	for one: Entity in units():
		one.peek(one == _looked or one == controller.aimed)
	pass

# Aims at whatever the mini-map or the target list is hovering, and leans the camera.
func _on_court_hover(unit: Entity, area: BattleArea) -> void:
	controller.hover(unit, area)
	var at: Node3D = area
	if unit != null:
		at = unit
	camera.mark(at.global_position if at != null else Vector3.INF)
	pass

# Commits whatever was picked, or switches the watched ally if it was a friendly portrait.
func _on_court_press(unit: Entity, area: BattleArea) -> void:
	controller.hover(unit, area)
	if unit != null and unit.team == Entity.Team.ALLY and controller.deed == null:
		focus(unit)
		return
	controller.press()
	pass

# Draws the forecast damage over everyone a previewed action would hit.
func _on_previewed(outcome: Outcome) -> void:
	for unit: Entity in units():
		unit.unforecast()
	if outcome == null or controller.deed == null:
		return
	for blow: Hit in outcome.blows:
		blow.target.forecast(blow.amount, blow.lethal())
	pass

# Leaving the result screen: back to the world, the tower, the title, or the host scene.
func _on_moved_on() -> void:
	if hosted:
		dismissed.emit()
		return
	if GameState.save_data == null:
		SceneManager.go_to(SceneManager.TITLE)
		return
	var tale: BattleResult = GameState.result
	if tale != null and tale.perished:
		GameState.save()
		SceneManager.go_to(SceneManager.TITLE)
		return
	var home: bool = tale != null and tale.banished
	SceneManager.go_to(SceneManager.TOWER if home else SceneManager.WORLD)
	pass

# Ends the acting ally's turn, from the End Turn button or the key.
func _on_turn_asked() -> void:
	var phase: PhasePlayer = cycle.current_state as PhasePlayer
	if phase == null:
		return
	hud.stand_down()
	controller.sleep()
	phase.end_turn()
	pass
