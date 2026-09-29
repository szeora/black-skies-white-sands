class_name Battle
extends Node3D

# One fight (GAME.md, Combat): the party and its enemies in two lineups, turns in order of
# Dexterity, and no way out once it has begun. It takes a BattleRequest and gives back a
# BattleResult; the runner is the only thing that changes the field, and commit() is the one way
# a chosen deed reaches it, so that anyone holding a Defiance may answer it first.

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
const FOOTPRINT: Vector3 = Vector3(20.0, 2.0, 24.0)
const STAGE: Vector3 = FOOTPRINT + Vector3(Formation.MARCH_BACK * 2.0, 0.0, 0.0)

# -------------------------------------------------------------------------------------------------

@export var allies: Array[Character] = []
@export var foes: Array[Nightmare] = []
@export var villains: Array[Character] = []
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
var reactions: ElementReactions = null
var inventory: Inventory = null
var banished: bool = false
var permadeath: bool = false
var watched: Entity = null

var _looked: Entity = null
var _fallen: Dictionary[Entity.Team, int] = {}
var _starts: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
var _pending: Outcome = null
var _offers: Array[DefianceOffer] = []
var _resume: Order = null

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

# Everyone still standing on one side.
func side(team: Entity.Team) -> Array[Entity]:
	var found: Array[Entity] = []
	for unit: Entity in units():
		if unit.team == team:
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

# Whether the camera is on whoever is taking the turn; orders are refused when it is not.
func acting() -> bool:
	return watched == null or cycle.current == null or watched == cycle.current

# Walks the watched ally one step along the party, which the focus keys do.
func shift_focus(step: int) -> void:
	var line: Array[Entity] = side(Entity.Team.ALLY)
	if line.is_empty():
		return
	var index: int = maxi(line.find(watched), 0)
	focus(line[posmod(index + step, line.size())])
	pass

# -------------------------------------------------------------------------------------------------

# Hands a chosen deed to the runner, first offering it to everyone holding a Defiance against
# its maker (GAME.md, Defiances): the AI answers for itself, the player is asked.
func commit(made: Outcome) -> void:
	if made == null or not made.valid:
		return
	_offers = defiances_against(made)
	if _offers.is_empty():
		runner.push(made)
		return
	_pending = made
	_offer_next()
	pass

# Whether a deed is still waiting on a Defiance: being offered, or to go once the answer lands.
func committing() -> bool:
	return _pending != null or _resume != null

# Every held Defiance that could answer a pending deed.
func defiances_against(pending: Outcome) -> Array[DefianceOffer]:
	var found: Array[DefianceOffer] = []
	if pending == null or pending.order == null or pending.order.actor == null:
		return found
	for unit: Entity in units():
		if unit.held != null and unit.held.answers(unit, pending, self):
			found.append(DefianceOffer.of(unit, unit.held, pending.order.actor))
	return found

# The player's answer to a Defiance prompt.
func answer(yes: bool) -> void:
	hud.ask(null)
	_settle_offer(yes)
	pass

# -------------------------------------------------------------------------------------------------

# Has a unit the AI plays say what it will do on its next turn (Tactics.declare()); the party
# declares nothing.
func declare(unit: Entity) -> void:
	if unit == null or not unit.alive():
		return
	unit.declared = unit.tactics().declare(unit, self) if unit.team == Entity.Team.FOE else null
	pass

# Shows what every foe has declared: the words over it, and on the card of everyone it means
# harm an alert naming it. How hard each will land shows only when someone in the party has
# Foresight.
func show_intents() -> void:
	var seer: bool = false
	for unit: Entity in side(Entity.Team.ALLY):
		seer = seer or unit.foresight()
	var named: Dictionary[Entity, Array] = {}
	for unit: Entity in units():
		var aim: Intent = unit.declared if unit.declared != null \
				and unit.declared.standing() else null
		var harmful: bool = aim != null and aim.harmful()
		unit.view.intend(aim.label(seer) if aim != null else "", harmful)
		if not harmful:
			continue
		for one: Entity in units():
			if aim.aims_at(one):
				named.get_or_add(one, []).append(unit)
	for unit: Entity in units():
		var attackers: Array[Entity] = []
		for one: Variant in named.get(unit, []):
			attackers.append(one as Entity)
		unit.set_threats(attackers)
	hud.cards.refresh()
	pass

# The battle log line for an order: who does what to whom.
static func deed_line(order: Order) -> String:
	if order.readying:
		return TranslationServer.translate("%s holds %s ready") % [order.actor.title(),
				order.action.display_name]
	var aim: String = ""
	if order.target != null and order.target != order.actor:
		aim = TranslationServer.translate(" on %s") % order.target.title()
	elif order.target == null and order.action.target == Action.Target.FOES:
		aim = TranslationServer.translate(" on every enemy")
	return TranslationServer.translate("%s uses %s%s") % [order.actor.title(),
			order.action.display_name, aim]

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

# 1 won, 0 lost, -1 still fighting, read off the objectives.
func verdict() -> int:
	if banished:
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
		unit.view.turn_to(camera.global_position)
		if won:
			unit.view.cheer()
	pass

# The mean position of the winning side, which the closing shot frames.
func _rally(won: bool) -> Vector3:
	var middle: Vector3 = Battle.middle_of(side(Entity.Team.ALLY if won else Entity.Team.FOE))
	return middle if middle.is_finite() else global_position

# Reads the battle into a result, folds it into the run and shows the result screen.
func finish() -> void:
	var tale: BattleResult = BattleResult.of(self, verdict() == 1)
	tale.banished = banished
	GameState.finish_battle(tale)
	result_screen.show_result(tale)
	ended.emit(tale)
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
		unit.view.turn_to(middle)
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
		luck = battle_request.luck
		_starts = [battle_request.ally_spots, battle_request.foe_spots]
	rolls.seed = luck
	reactions = ElementReactions.table()
	inventory = GameState.save_data.inventory if battle_request != null \
			and GameState.save_data != null else Inventory.new()
	permadeath = battle_request != null and GameState.save_data != null \
			and GameState.save_data.difficulty == SaveData.Difficulty.DUSK
	formation.setup(self)
	runner.setup(self)
	runner.felled.connect(_on_felled)
	runner.struck.connect(_on_struck)
	runner.flowed.connect(_on_flowed)
	runner.dosed.connect(_on_dosed)
	runner.checked.connect(_on_checked)
	runner.ended.connect(_on_ended)
	runner.settled.connect(_on_settled)
	runner.began.connect(_on_began)
	runner.fractured.connect(func(unit: Entity) -> void:
			hud.tell(tr("%s is Fractured") % unit.title()))
	controller.glanced.connect(func(_unit: Entity) -> void: _peek())
	controller.passed.connect(_on_turn_asked)
	controller.previewed.connect(_on_previewed)
	controller.picked.connect(_on_picked)
	cycle.turn_opened.connect(func(unit: Entity) -> void:
			unit.view.act(true)
			face_foes(unit)
			focus(unit)
			show_intents())
	cycle.turn_closed.connect(func(unit: Entity) -> void:
			unit.view.act(false)
			declare(unit)
			show_intents())
	cycle.round_opened.connect(_on_round_opened)
	hud.turn_asked.connect(_on_turn_asked)
	hud.deed_asked.connect(controller.aim_with)
	hud.page_opened.connect(_on_page_opened)
	hud.cards.pointed.connect(_on_pointed)
	hud.cards.picked.connect(_on_pressed)
	result_screen.moved_on.connect(_on_moved_on)
	if battle_request != null and GameState.save_data != null:
		_enlist(GameState.save_data.party())
	else:
		_enlist(_copies(allies))
	_haunt(foes)
	_invade(_copies(villains))
	formation.arrange()
	for goal: Objective in goals():
		goal.setup(self)
	controller.start(self)
	cycle.start(self)
	hud.setup(self)
	AudioManager.play_music(&"battle")
	AudioManager.play_ambience(&"battle")
	DevMonitors.watch("plan_ms", func() -> float: return Tactics.last_plan_ms)
	pass

# Takes the battle's monitors back as it leaves.
func _exit_tree() -> void:
	DevMonitors.unwatch("plan_ms")
	pass

# Steps the turn cycle and the player controller.
func _process(delta: float) -> void:
	cycle.process(delta)
	controller.process(delta)
	pass

# Tracks which body the mouse is over, and walks the watched ally with the focus keys.
func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		var under: Entity = null
		for one: Entity in units():
			if one.view.covers(motion.position):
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

# Adds one body to the field and wires its plate as a target picker.
func _join(unit: Entity) -> void:
	unit.battle = self
	entities.add_child(unit)
	unit.rebuild()
	unit.pointed.connect(_on_pointed)
	unit.picked.connect(_on_pressed)
	pass

# -------------------------------------------------------------------------------------------------

# Puts the next Defiance offer to whoever holds it, or pushes the pending deed when none is left.
func _offer_next() -> void:
	if _offers.is_empty():
		var go: Outcome = _pending
		_pending = null
		runner.push(go)
		return
	var offer: DefianceOffer = _offers.front()
	if offer.defier.team == Entity.Team.FOE:
		_settle_offer(offer.defier.tactics().answer(offer.defier, offer, _pending, self))
		return
	hud.ask(offer)
	pass

# Takes an answer to the Defiance offer at the head of the line. A Defiance taken plays first;
# the pending deed waits, and is worked out afresh once it has landed (_resume_deed()).
func _settle_offer(yes: bool) -> void:
	if _offers.is_empty() or _pending == null:
		return
	var offer: DefianceOffer = _offers.pop_front()
	if not yes or not offer.deed.answers(offer.defier, _pending, self):
		_offer_next()
		return
	var reply: Outcome = offer.deed.respond(offer.defier, _pending, self)
	if not reply.valid:
		_offer_next()
		return
	_offers.clear()
	_resume = _pending.order
	_pending = null
	hud.tell(tr("%s defies %s") % [offer.defier.title(), offer.mover.title()])
	hud.announce(tr("%s defies!") % offer.defier.title())
	runner.push(reply)
	pass

# The deed a Defiance answered, once the Defiance has landed: lost if the mover fell or was
# defied outright, turned on whoever stepped in to take it, or otherwise worked out again as the
# field now stands.
func _resume_deed() -> void:
	var order: Order = _resume
	_resume = null
	var mover: Entity = order.actor
	if mover == null or not mover.alive():
		return
	var defied: Condition = Ability.mark_of(Ability.DEFIED_PATH)
	var standing_in: Condition = Ability.mark_of(Ability.INTERCEPTING_PATH)
	var cleanup: Outcome = Outcome.natural()
	if mover.wears(defied):
		cleanup.effects.append(ConditionChange.off(mover, defied))
		cleanup.flows.append(PoolChange.drain(mover, order.action.pool(),
				order.action.price(mover), "defied"))
		hud.tell(tr("%s's %s is defied") % [mover.title(), order.action.display_name])
		runner.react(cleanup)
		return
	for one: Entity in units():
		if one.wears(standing_in):
			cleanup.effects.append(ConditionChange.off(one, standing_in))
			if order.target != null and not one.hostile(order.target):
				order = order.turned_on(one)
	runner.react(cleanup)
	var again: Outcome = order.action.outcome(order, self)
	if again.valid:
		runner.push(again)
	pass

# -------------------------------------------------------------------------------------------------

# A unit going down: companions collapse, everything else sinks, the camera pushes in, and
# whoever meant to strike it next picks someone else.
func _on_felled(unit: Entity) -> void:
	hud.tell(tr("%s falls") % unit.title())
	unit.declared = null
	unit.threats.clear()
	unit.release_hold()
	for other: Entity in units():
		if other != unit and other.declared != null and other.declared.target == unit:
			declare(other)
	_fallen[unit.team] = _fallen.get(unit.team, 0) + 1
	var dies: bool = permadeath and unit.character != null and not unit.character.immortal()
	if unit.character != null and unit.team == Entity.Team.ALLY and not dies:
		unit.collapse()
		banished = banished or (unit.character.immortal() and unit.character.doomed())
	else:
		unit.view.sink()
	camera.punch(unit.global_position)
	camera.jolt(FELL_JOLT)
	_hitstop()
	AudioManager.play_sound(&"fell")
	pass

# A blow landing: the flash, the number, the shake, and a hitstop on a critical.
func _on_struck(blow: Hit) -> void:
	camera.mark(blow.target.global_position)
	blow.target.view.flash(EntityView.HURT_TINT)
	if blow.critical:
		blow.target.view.show_popup("%d!" % blow.amount, EntityView.CRIT_TINT)
		camera.jolt(CRIT_JOLT)
		_hitstop()
		AudioManager.play_sound(&"crit")
	else:
		blow.target.view.show_popup(str(blow.amount), EntityView.POP_TINT)
		camera.jolt(HIT_JOLT)
		AudioManager.play_sound(&"hit")
	pass

# A pool moving: the number floated over the unit, green up and red down.
func _on_flowed(flow: PoolChange) -> void:
	if flow.amount == 0:
		return
	var shade: Color = EntityView.HEAL_TINT if flow.amount > 0 else EntityView.HURT_TINT
	flow.unit.view.show_popup("%+d %s" % [flow.amount, Vitals.POOLS[flow.pool].to_lower()], shade)
	pass

# Stacks of an element landing: the element named over the unit, and any reaction told.
func _on_dosed(dose: ElementChange) -> void:
	if dose.amount > 0:
		var kind: Element = Element.of(dose.key)
		dose.unit.view.show_popup("+%d %s" % [dose.amount, tr(kind.display_name)], kind.tint)
	if not dose.note.is_empty() and dose.note != Action.ENTANGLED:
		hud.tell(tr("%s on %s") % [tr(dose.note), dose.unit.title()])
	pass

# A check rolling: whether it held, over the roller, never the numbers, criticals marked.
func _on_checked(gate: CheckGate) -> void:
	for one: SkillCheck in gate.checks:
		one.actor.view.show_popup(one.verdict(), EntityView.CRIT_TINT
				if one.critical or one.fumbled else EntityView.POP_TINT)
		hud.tell(tr("%s: %s at %s") % [one.actor.title(), one.verdict().capitalize(),
				tr(Skills.NAMES[one.skill])])
	pass

# Slows time to a crawl for a moment, for the weight of a critical or a kill.
func _hitstop() -> void:
	if Engine.time_scale < 1.0:
		return
	Engine.time_scale = STOP_SCALE
	var beat: SceneTreeTimer = get_tree().create_timer(STOP_TIME, true, false, true)
	beat.timeout.connect(func() -> void: Engine.time_scale = 1.0)
	pass

# Relights the field and redraws every intent once a deed has played out.
func _on_ended(_outcome: Outcome) -> void:
	controller.refresh_targets()
	show_intents()
	pass

# The stack running dry: the deed a Defiance held up goes now, and the resting shot returns.
func _on_settled() -> void:
	if _resume != null:
		_resume_deed()
	_shot()
	pass

# A round opening: anyone the AI plays that has not yet said what it will do says it now, which
# is everyone on the first round.
func _on_round_opened(_number: int) -> void:
	for unit: Entity in units():
		if unit.declared == null:
			declare(unit)
	show_intents()
	pass

# Puts the camera back on the acting unit when a deed is picked, and releases it when dropped.
func _on_picked(deed: Action) -> void:
	var actor: Entity = cycle.current
	if actor != null:
		actor.view.ready_for(deed)
	if deed != null and actor != null:
		focus(actor)
		camera.browse(true)
		_lean()
	elif not runner.busy() and not committing():
		camera.mark(Vector3.INF)
		_shot()
	_peek()
	pass

# A command's page opening or closing: the camera turns aside to leave the enemies clear of the
# cards while one is open, and comes back over the shoulder for the ring of commands.
func _on_page_opened(group: int) -> void:
	camera.browse(group != BattleHud.ROOT_PAGE)
	pass

# A deed starting: the log line, the actor turned to whoever it is aimed at, and the camera back
# over its shoulder, leaning at its target.
func _on_began(outcome: Outcome) -> void:
	var order: Order = outcome.order if outcome != null else null
	if order == null or order.actor == null:
		return
	var aimed_at: bool = order.target != null and order.target != order.actor
	hud.tell(Battle.deed_line(order))
	camera.browse(false)
	camera.follow(order.actor, enemy_middle(order.actor))
	camera.mark(order.target.global_position if aimed_at else Vector3.INF)
	if aimed_at:
		order.actor.view.turn_to(order.target.global_position)
	pass

# Restores the resting shot: the watched ally, the acting unit, or the wide field, turned aside
# while a page of deeds is open.
func _shot() -> void:
	face_all()
	camera.mark(Vector3.INF)
	camera.browse(hud.commanding() and hud.page_shown() != BattleHud.ROOT_PAGE)
	if watched != null and watched.alive():
		camera.follow(watched, enemy_middle(watched))
	elif cycle.current != null and cycle.current.alive():
		camera.follow(cycle.current, enemy_middle(cycle.current))
	else:
		camera.frame_field()
	pass

# Leans the camera toward whatever the aim is on, and turns the acting ally to face it: at a
# single target it squares up to it, at a whole side it faces the middle of the enemies.
func _lean() -> void:
	var aim: Entity = controller.aimed
	var actor: Entity = controller.unit
	var single: bool = aim != null and aim != actor
	camera.mark(aim.global_position if single else Vector3.INF)
	if actor == null or controller.deed == null:
		return
	if single:
		actor.view.turn_to(aim.global_position)
	else:
		face_foes(actor)
	pass

# Shows which ally the mouse is over on the party cards.
func _peek() -> void:
	hud.cards.refresh()
	pass

# The mouse over a plate or a card: aims there, if the held deed can, and leans the camera.
func _on_pointed(unit: Entity) -> void:
	controller.hover(unit)
	_lean()
	pass

# A plate or a card clicked: commits the aim there, or, with nothing held, watches that ally.
func _on_pressed(unit: Entity) -> void:
	if controller.deed == null:
		if unit != null and unit.team == Entity.Team.ALLY:
			focus(unit)
		return
	controller.hover(unit)
	controller.press()
	pass

# Draws the forecast damage over everyone a previewed deed would hit.
func _on_previewed(outcome: Outcome) -> void:
	for unit: Entity in units():
		unit.view.unforecast()
	_lean()
	if outcome == null or controller.deed == null:
		return
	var owed: Dictionary[Entity, int] = {}
	for blow: Hit in outcome.blows:
		owed[blow.target] = owed.get(blow.target, 0) + blow.amount
	for unit: Entity in owed:
		unit.view.forecast(owed[unit], unit.life <= owed[unit])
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
	if phase == null or committing():
		return
	hud.stand_down()
	controller.sleep()
	camera.browse(false)
	phase.end_turn()
	pass
