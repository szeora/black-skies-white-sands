class_name Battle
extends Node3D

# One fight (GAME.md, Combat): the party and its enemies in two lineups, turns in order of
# Dexterity, and no way out once it has begun. Its host hands it a BattleRequest (`request`: the
# encounter, the party, their bag and what a loss costs) and takes back the BattleResult it ends
# with (`ended`), folding it into the run; it never reaches into the run itself, and with no
# request it is a practice fight of its own allies and villains, as when run alone from the
# editor. The runner is the only thing that changes the field, and commit() is the one way a
# chosen action reaches it.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal ended(result: BattleResult)
signal dismissed()

# -------------------------------------------------------------------------------------------------

const UNIT: PackedScene = preload("res://characters/entity.tscn")
const NIGHT: PackedScene = preload("res://world/night.tscn")
const GROUND: PackedScene = preload("res://world/terrain/terrain.tscn")

const STOP_SCALE: float = 0.05
const HIT_STOP: float = 0.06
const CRIT_STOP: float = 0.12
const FELL_STOP: float = 0.16
const HIT_JOLT: float = 0.02
const CRIT_JOLT: float = 0.05
const FELL_JOLT: float = 0.08
const SUMMON_RANK: int = 100
const DECOY_RANK: int = 200
const DECOYS_MOST: int = 2
const RESEAT_TIME: float = 0.5
const HOME_EASE: float = 0.1
const FOOTPRINT: Vector3 = Vector3(20.0, 2.0, 24.0)

# -------------------------------------------------------------------------------------------------

@export var allies: Array[Character] = []
@export var foes: Array[Nightmare] = []
@export var villains: Array[Character] = []
@export var luck: int = 1
@export var hosted: bool = false

# -------------------------------------------------------------------------------------------------

var request: BattleRequest = null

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
var inventory: Inventory = null
var banished: bool = false
var permadeath: bool = false
var watched: Entity = null

var _goals: Array[Objective] = []
var _fallen: Dictionary[Entity.Team, int] = {}
var _starts: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
var _stops: int = 0
var _stop_until: int = 0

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

# Every combatant on the field, standing or fallen: whoever the planner's play-out might change
# and must put back (a fallen creature its Summoner calls again).
func everyone() -> Array[Entity]:
	var found: Array[Entity] = []
	for child: Node in entities.get_children():
		var unit: Entity = child as Entity
		if unit != null:
			found.append(unit)
	return found

# Everyone still standing on one side.
func side(team: Entity.Team) -> Array[Entity]:
	var found: Array[Entity] = []
	for unit: Entity in units():
		if unit.team == team:
			found.append(unit)
	return found

# Whether anyone of a team is still standing, which is all an objective asks. A creature or a
# decoy stands for nobody: a party is down when its people are.
func stands(team: Entity.Team) -> bool:
	for child: Node in entities.get_children():
		var unit: Entity = child as Entity
		if unit != null and unit.team == team and unit.alive() and unit.summon == null:
			return true
	return false

# How many places of a team's party are filled, standing or fallen: its people, and nothing they
# summoned.
func party_size(team: Entity.Team) -> int:
	var count: int = 0
	for child: Node in entities.get_children():
		var unit: Entity = child as Entity
		if unit != null and unit.team == team and unit.summon == null:
			count += 1
	return count

# Gives a unit what its features bring to a fight (SOURCE.md, Bodies and Stances), as its kit now
# stands: its creature (three of a brood), standing nowhere until Summon calls it, as one more in
# its line after everyone's people, unless it folds round its owner (Exoskeleton); and the beast
# that stands beside it; and takes away whatever it no longer brings. An Entity asks for this
# whenever it is rebuilt.
func attend(unit: Entity) -> void:
	var kit: Summon = unit.summon_kit()
	var gift: Passive = unit.gift()
	var wanted: int = 0 if kit == null or gift.exoskeleton else maxi(gift.brood, 1)
	var creatures: Array[Entity] = servants_of(unit)
	for creature: Entity in creatures:
		if creature.summon != kit or creatures.find(creature) >= wanted:
			entities.remove_child(creature)
			creature.queue_free()
	creatures = servants_of(unit)
	for index: int in range(creatures.size(), wanted):
		var creature: Entity = UNIT.instantiate() as Entity
		creature.summon = kit
		creature.master = unit
		creature.team = unit.team
		creature.rank = SUMMON_RANK + unit.rank * 4 + index
		creature.name = "Summon%d_%d" % [unit.rank + 1, index + 1]
		_join(creature)
		creature.life = 0
		creature.down = true
		creature.gone = true
		creature.hide()
	var kept: Beast = unit.companion()
	var beside_it: Creature = formation.escort_of(unit)
	if kept == null:
		formation.dismiss(unit)
	elif beside_it == null or beside_it.beast != kept:
		formation.escort(unit, kept)
	pass

# The first creature a unit calls, standing or not, or null.
func servant_of(unit: Entity) -> Entity:
	var found: Array[Entity] = servants_of(unit)
	return found.front() if not found.is_empty() else null

# Every creature a unit calls (three of a brood), standing or not; never its decoys.
func servants_of(unit: Entity) -> Array[Entity]:
	var found: Array[Entity] = []
	for child: Node in entities.get_children():
		var other: Entity = child as Entity
		if other != null and other.master == unit and not other.is_decoy() \
				and not other.is_queued_for_deletion():
			found.append(other)
	return found

# Every decoy of a unit's standing on the field.
func decoys_of(unit: Entity) -> Array[Entity]:
	var found: Array[Entity] = []
	for child: Node in entities.get_children():
		var other: Entity = child as Entity
		if other != null and other.master == unit and other.is_decoy() and not other.gone:
			found.append(other)
	return found

# Sets a decoy of a unit beside it (Image), when it has fewer than two standing, and the line
# moves over to make room; the placeholder decoy when the unit has none of its own.
func set_decoy(unit: Entity) -> void:
	var kit: Summon = unit.gift().decoy
	if kit == null or decoys_of(unit).size() >= DECOYS_MOST:
		return
	var image: Entity = UNIT.instantiate() as Entity
	image.summon = kit
	image.master = unit
	image.team = unit.team
	image.rank = DECOY_RANK + decoys_of(unit).size() + 1
	image.name = "Decoy%d_%d" % [unit.rank + 1, image.rank - DECOY_RANK]
	_join(image)
	image.revive(1)
	image.global_position = unit.global_position
	reseat()
	pass

# Takes a burst decoy off the field: it leaves the line, which closes up behind it.
func vanish(unit: Entity) -> void:
	unit.gone = true
	unit.down = true
	unit.life = 0
	unit.view.sink()
	reseat()
	pass

# Sends everyone standing to their seat in the line, as the line changes (a creature called, a
# decoy set or gone).
func reseat() -> void:
	for one: Entity in units():
		var seat: Vector3 = GroundRay.point_below(get_world_3d(),
				formation.to_global(formation.seat_of(one)))
		one.view.stand_at(seat, 0.0 if runner.instant else RESEAT_TIME)
	pass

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

# -------------------------------------------------------------------------------------------------

# Hands a chosen action to the runner.
func commit(made: Outcome) -> void:
	if made == null or not made.valid:
		return
	runner.push(made)
	pass

# -------------------------------------------------------------------------------------------------

# Has a unit the AI plays say what its whole next turn will be (Tactics.declare()); the party
# declares nothing.
func declare(unit: Entity) -> void:
	if unit == null or not unit.alive():
		return
	if unit.team == Entity.Team.FOE:
		unit.declared = unit.tactics().declare(unit, self)
		draw_intents(unit)
	else:
		unit.declared.clear()
	pass

# Turns what a unit has declared onto whoever drew it: while it wears a Condition that draws
# (Condition.draws) and whoever laid it stands, every step of its turn that names one of its
# enemies names them instead.
func draw_intents(unit: Entity) -> void:
	for worn: Condition in unit.worn():
		var layer: Entity = worn.laid_by(unit) if worn.draws else null
		if layer == null or not layer.hostile(unit):
			continue
		for aim: Intent in unit.declared:
			aim.retarget(layer, self)
	pass

# Shows what every foe has declared: a line over it for every action of its turn (the same action
# at the same mark twice running as one line, "×2"), and on the card of everyone any of them means
# harm an alert naming it. How hard each will land shows only when someone in the party has
# Foresight.
func show_intents() -> void:
	var seer: bool = false
	for unit: Entity in side(Entity.Team.ALLY):
		seer = seer or unit.foresight()
	var named: Dictionary[Entity, Array] = {}
	var standing: Array[Entity] = units()
	for unit: Entity in standing:
		var told: PackedStringArray = []
		var runs: Array[int] = []
		var harmful: bool = false
		for aim: Intent in unit.declared:
			if not aim.standing():
				continue
			var line: String = aim.label(seer)
			if not told.is_empty() and told[-1] == line:
				runs[-1] += 1
			else:
				told.append(line)
				runs.append(1)
			if not aim.harmful():
				continue
			harmful = true
			for one: Entity in standing:
				if aim.aims_at(one) and not named.get(one, []).has(unit):
					named.get_or_add(one, []).append(unit)
		for index: int in range(told.size()):
			if runs[index] > 1:
				told[index] = "%s  ×%d" % [told[index], runs[index]]
		unit.view.intend("\n".join(told), harmful)
	for unit: Entity in standing:
		var attackers: Array[Entity] = []
		for one: Variant in named.get(unit, []):
			attackers.append(one as Entity)
		unit.set_threats(attackers)
	hud.cards.refresh()
	pass

# The battle log line for an order: who does what to whom, and whether it is empowered.
static func action_line(order: Order) -> String:
	var aim: String = ""
	if order.target != null and order.target != order.actor:
		aim = TranslationServer.translate(" on %s") % order.target.title()
	elif order.target == null and order.action.target == Action.Target.FOES:
		aim = TranslationServer.translate(" on every enemy")
	if order.empowered():
		return TranslationServer.translate("%s uses %s, empowered,%s") % [order.actor.title(),
				TranslationServer.translate(order.listed().display_name), aim]
	return TranslationServer.translate("%s uses %s%s") % [order.actor.title(),
			TranslationServer.translate(order.action.display_name), aim]

# How many of one team have gone down.
func fallen(team: Entity.Team) -> int:
	return _fallen.get(team, 0)

# 1 won, 0 lost, -1 still fighting, read off the objectives.
func verdict() -> int:
	if banished:
		return 0
	var wins: int = 0
	var won: int = 0
	for goal: Objective in _goals:
		if goal.kind == Objective.Kind.LOSE and goal.met():
			return 0
		elif goal.kind == Objective.Kind.WIN:
			wins += 1
			won += 1 if goal.met() else 0
	return 1 if wins > 0 and won == wins else -1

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
	if walk <= 0.0:
		face_all()
	camera.frame_field()
	return walk

# The closing beat: the battle's own interface and every plate put away, and a cut to the
# camera in front of where the winners gather (Formation.gather_seats()); the music fades, and
# each winner walks there from wherever the fight left them, then turns to the camera, a won
# party striking its poses.
func hail() -> void:
	var won: bool = verdict() == 1
	var winners: Array[Entity] = side(Entity.Team.ALLY if won else Entity.Team.FOE)
	watched = null
	hud.hide()
	for unit: Entity in everyone():
		unit.view.quiet = true
	camera.mark(Vector3.INF)
	var homes: PackedVector3Array = []
	for spot: Vector3 in formation.gather_seats(winners):
		homes.append(GroundRay.point_below(get_world_3d(), formation.to_global(spot)))
	var facing: Vector3 = formation.global_basis.x * (1.0 if won else -1.0)
	var seat: Vector3 = camera.frame_victory(homes, facing)
	AudioManager.fade_music()
	for index: int in range(winners.size()):
		var unit: Entity = winners[index]
		var walk: float = unit.global_position.distance_to(homes[index]) / Formation.MARCH_PACE
		unit.view.stand_at(homes[index], walk if walk > HOME_EASE else 0.0,
				_strike_pose.bind(unit, seat, won))
	pass

# A winner arrived where the side gathers: turned to the closing shot's camera, and posing if
# the fight was the party's.
func _strike_pose(unit: Entity, seat: Vector3, won: bool) -> void:
	if not is_instance_valid(unit):
		return
	unit.view.turn_to(seat)
	if won:
		unit.view.cheer()
	pass

# Reads the battle into a result, hands it to the host to fold into the run, and shows the result
# screen.
func finish() -> void:
	var tale: BattleResult = BattleResult.of(self, verdict() == 1)
	tale.banished = banished
	ended.emit(tale)
	result_screen.show_result(tale)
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
	if request != null:
		foes = request.encounter.foes
		villains = request.encounter.villains
		luck = request.luck
		_starts = [request.ally_spots, request.foe_spots]
	rolls.seed = luck
	inventory = request.inventory if request != null and request.inventory != null \
			else Inventory.new()
	permadeath = request != null and request.permadeath
	formation.setup(self)
	runner.setup(self)
	runner.felled.connect(_on_felled)
	runner.struck.connect(_on_struck)
	runner.flowed.connect(_on_flowed)
	runner.dosed.connect(_on_dosed)
	runner.ended.connect(_on_ended)
	runner.settled.connect(_on_settled)
	runner.began.connect(_on_began)
	runner.broke.connect(func(unit: Entity) -> void:
			hud.tell(tr("%s is Broken") % unit.title()))
	runner.charged.connect(_on_charged)
	runner.withdrew.connect(func(_actor: Entity) -> void: camera.chase(null))
	runner.loosed.connect(_on_loosed)
	runner.pounced.connect(func(hunter: Entity, target: Entity, time: float) -> void:
			formation.pounce(hunter, target, time))
	controller.glanced.connect(_on_glanced)
	controller.picked.connect(_on_picked)
	cycle.turn_opened.connect(_on_turn_opened)
	cycle.turn_closed.connect(func(unit: Entity) -> void:
			unit.view.act(false)
			declare(unit)
			show_intents())
	cycle.round_opened.connect(_on_round_opened)
	hud.action_asked.connect(controller.aim_with)
	hud.page_opened.connect(_on_page_opened)
	hud.cards.pointed.connect(_on_pointed)
	hud.cards.picked.connect(_on_pressed)
	result_screen.moved_on.connect(_on_moved_on)
	if request != null and not request.party.is_empty():
		_enlist(request.party)
	else:
		_enlist(_copies(allies))
	_haunt(foes)
	_invade(_copies(villains))
	formation.arrange()
	for child: Node in goals_nest.get_children():
		if child is Objective:
			_goals.append(child as Objective)
	for goal: Objective in _goals:
		goal.setup(self)
	controller.start(self)
	cycle.start(self)
	hud.setup(self)
	AudioManager.play_music(&"battle")
	AudioManager.play_ambience(&"battle")
	DevMonitors.watch("plan_ms", func() -> float: return Tactics.last_plan_ms)
	pass

# Takes the battle's monitors back as it leaves, and lets time run again should it leave in the
# middle of a hit-stop.
func _exit_tree() -> void:
	DevMonitors.unwatch("plan_ms")
	Engine.time_scale = 1.0
	pass

# Steps the turn cycle and the player controller.
func _process(delta: float) -> void:
	cycle.process(delta)
	controller.process(delta)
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

# A unit going down: companions collapse, everything else sinks, the camera pushes in, and
# whoever meant to strike it next picks someone else; a creature that falls is gone from the line
# until called back. A character's fall rolls the attribute its Scar will take (SOURCE.md,
# Falling, Scars and raising), two of them for one who fought on past their fall (Revenant).
func _on_felled(unit: Entity) -> void:
	hud.tell(tr("%s falls") % unit.title())
	if unit.character != null:
		var scars: int = 2 if unit.counter(Entity.UNDYING) == 2 else 1
		for index: int in range(scars):
			unit.falls.append(rolls.randi_range(0, Attributes.Kind.size() - 1) \
					as Attributes.Kind)
	unit.declared.clear()
	unit.threats.clear()
	for other: Entity in units():
		if other == unit:
			continue
		for aim: Intent in other.declared:
			if aim.target == unit and other != cycle.current:
				declare(other)
				break
	if unit.summon == null:
		_fallen[unit.team] = _fallen.get(unit.team, 0) + 1
	elif not unit.is_decoy():
		unit.gone = true
	formation.lay_down(unit)
	for other: Entity in units():
		if other.prey == unit:
			other.set_prey(null, false)
	var dies: bool = permadeath and unit.character != null and not unit.character.immortal()
	if unit.character != null and unit.team == Entity.Team.ALLY and not dies:
		unit.collapse()
		banished = banished or (unit.character.immortal() and unit.character.doomed())
	else:
		unit.view.sink()
	camera.punch(unit.global_position)
	camera.jolt(FELL_JOLT)
	_hitstop(FELL_STOP)
	AudioManager.play_sound(&"fell")
	pass

# A blow landing: the flash, the number, the shake and the hit-stop, each heavier on a critical;
# a blow a barrier took its share of says so first, in Guard's colour.
func _on_struck(blow: Hit) -> void:
	camera.mark(blow.target.global_position)
	blow.target.view.flash(EntityView.HURT_TINT)
	if blow.barred:
		blow.target.view.show_popup(tr("GUARD"), Palette.GUARD)
	if blow.critical:
		blow.target.view.show_popup("%d!" % blow.amount, EntityView.CRIT_TINT)
		camera.jolt(CRIT_JOLT)
		_hitstop(CRIT_STOP)
		AudioManager.play_sound(&"crit")
	else:
		blow.target.view.show_popup(str(blow.amount), EntityView.POP_TINT)
		camera.jolt(HIT_JOLT)
		_hitstop(HIT_STOP)
		AudioManager.play_sound(&"hit")
	pass

# A pool moving: the number floated over the unit, green up and red down.
func _on_flowed(flow: PoolChange) -> void:
	if flow.amount == 0:
		return
	var shade: Color = EntityView.HEAL_TINT if flow.amount > 0 else EntityView.HURT_TINT
	flow.unit.view.show_popup("%+d %s" % [flow.amount, Vitals.POOLS[flow.pool].to_lower()], shade)
	pass

# Stacks of an element landing, spent or bursting: the element named over the unit, and a burst
# or a spending told in the log.
func _on_dosed(dose: ElementChange) -> void:
	var kind: Element = Element.of(dose.key)
	if dose.burst > 0:
		dose.unit.view.show_popup(tr("%s BURST %d") % [tr(kind.display_name).to_upper(),
				dose.burst], kind.tint)
		hud.tell(tr("%d %s burst on %s") % [dose.burst, tr(kind.display_name),
				dose.unit.title()])
	elif dose.amount > 0:
		dose.unit.view.show_popup("+%d %s" % [dose.amount, tr(kind.display_name)], kind.tint)
	elif not dose.note.is_empty():
		hud.tell(tr("%s %s on %s") % [tr(kind.display_name), dose.note, dose.unit.title()])
	pass

# All but stops time for a moment, for the weight of a blow: a breath for any blow, longer for a
# critical, longest for a fall. A longer stop asked for while a shorter one runs takes its place;
# a fight acting nothing out (the runner's `instant`) never stops, nor one whose player turned
# hit stop off (Settings.hit_stop).
func _hitstop(time: float) -> void:
	if runner.instant or not Settings.hit_stop or time <= _stop_left():
		return
	_stop_until = Time.get_ticks_msec() + int(time * 1000.0)
	_stops += 1
	var mine: int = _stops
	Engine.time_scale = STOP_SCALE
	var beat: SceneTreeTimer = get_tree().create_timer(time, true, false, true)
	beat.timeout.connect(func() -> void:
			if mine == _stops:
				Engine.time_scale = 1.0)
	pass

# How much of a hit-stop is still to run, in seconds.
func _stop_left() -> float:
	if Engine.time_scale >= 1.0:
		return 0.0
	return maxf(float(_stop_until - Time.get_ticks_msec()) / 1000.0, 0.0)

# Relights the field and redraws every intent once an action has played out.
func _on_ended(_outcome: Outcome) -> void:
	controller.refresh_targets()
	show_intents()
	pass

# The stack running dry: the resting shot returns.
func _on_settled() -> void:
	_shot()
	pass

# A turn opening: the unit takes the stage, and any foe that had nothing worth declaring when it
# last tried (a mirror stood in its way, say) tries again now that this unit's Conditions have
# worn down.
func _on_turn_opened(unit: Entity) -> void:
	unit.view.act(true)
	face_foes(unit)
	focus(unit)
	for foe: Entity in side(Entity.Team.FOE):
		if foe != unit and foe.declared.is_empty():
			declare(foe)
	show_intents()
	pass

# A round opening: anyone the AI plays that has not yet said what it will do says it now, which
# is everyone on the first round.
func _on_round_opened(_number: int) -> void:
	for unit: Entity in units():
		if unit.declared.is_empty():
			declare(unit)
	show_intents()
	pass

# Puts the camera back on the acting unit when an action is picked, and releases it when dropped.
func _on_picked(action: Action) -> void:
	var actor: Entity = cycle.current
	if actor != null:
		actor.view.ready_for(action)
	if action != null and actor != null:
		focus(actor)
		camera.take_aim(true)
		_lean()
	elif not runner.busy():
		camera.take_aim(false)
		camera.mark(Vector3.INF)
		_shot()
	_peek()
	pass

# The commands or a command's page opening: the camera makes room for the command screen.
func _on_page_opened(_group: int) -> void:
	camera.browse(true)
	pass

# An action starting: the log line, the actor turned to whoever it is aimed at, and the camera back
# over its shoulder, leaning at its target.
func _on_began(outcome: Outcome) -> void:
	var order: Order = outcome.order if outcome != null else null
	if order == null or order.actor == null:
		return
	var aimed_at: bool = order.target != null and order.target != order.actor
	if order.struck_out:
		hud.tell(tr("%s's Action is struck out") % order.actor.title())
		return
	if order.empowered() and not runner.instant:
		AudioManager.play_sound(&"empower")
	hud.tell(Battle.action_line(order))
	camera.browse(false)
	camera.take_aim(false)
	camera.follow(order.actor, enemy_middle(order.actor))
	camera.mark(order.target.global_position if aimed_at else Vector3.INF)
	if aimed_at:
		order.actor.view.turn_to(order.target.global_position)
	pass

# An ally running in to strike: the camera goes right behind them, looking at whom they run at.
func _on_charged(actor: Entity, at: Vector3) -> void:
	if actor.team == Entity.Team.ALLY:
		camera.chase(actor, at)
	pass

# What a ranged action looses takes the field; when an ally looses a single bolt, the camera
# follows it to its target.
func _on_loosed(shot: Projectile, actor: Entity, alone: bool) -> void:
	add_child(shot)
	if alone and actor.team == Entity.Team.ALLY:
		camera.chase(shot, shot.to)
	pass

# Restores the resting shot: the watched ally, the acting unit, or the wide field, making room
# for the command screen while it is up.
func _shot() -> void:
	face_all()
	camera.chase(null)
	camera.mark(Vector3.INF)
	camera.browse(hud.commanding())
	if watched != null and watched.alive():
		camera.follow(watched, enemy_middle(watched))
	elif cycle.current != null and cycle.current.alive():
		camera.follow(cycle.current, enemy_middle(cycle.current))
	else:
		camera.frame_field()
	pass

# Leans the camera toward whatever the aim is on, and turns the acting ally to face it: at a
# single target it squares up to them and the camera, close behind the ally, looks straight at
# them; at a whole side, or at themselves, it faces the middle of the enemies.
func _lean() -> void:
	var aim: Entity = controller.aimed
	var actor: Entity = controller.unit
	var single: bool = aim != null and aim != actor
	camera.mark(aim.global_position if single else Vector3.INF)
	if actor == null or controller.action == null:
		return
	if single:
		actor.view.turn_to(aim.global_position)
	else:
		face_foes(actor)
	camera.follow(actor, aim.global_position if single else enemy_middle(actor))
	pass

# Shows which ally the mouse is over on the party cards.
func _peek() -> void:
	hud.cards.refresh()
	pass

# The mouse over a plate or a card: aims there, if the held action can, and leans the camera.
func _on_pointed(unit: Entity) -> void:
	controller.hover(unit)
	_lean()
	pass

# A plate or a card clicked: commits the aim there; with nothing held it does nothing, since the
# camera stays on whoever's turn it is.
func _on_pressed(unit: Entity) -> void:
	if controller.action == null:
		return
	controller.hover(unit)
	if controller.press():
		AudioManager.play_press(AudioManager.PRESS_SOUND)
	pass

# The aim moving to another target: the cards show it, and the camera and the actor turn to it.
# Nothing of what the action would do is shown; only whom it is aimed at.
func _on_glanced(_unit: Entity) -> void:
	_peek()
	_lean()
	pass

# Leaving the result screen: the host takes it from there, and a practice fight run alone goes
# back to the title.
func _on_moved_on() -> void:
	if hosted:
		dismissed.emit()
		return
	SceneManager.go_to(SceneManager.TITLE)
	pass

# Which of a unit's two affinities the default empowered form lays this turn (SOURCE.md,
# Empowering): rolled, and the same for the whole of the turn, so what the menu and the planner
# work out is what lands; nothing for a unit without affinities.
func affinity_for(unit: Entity) -> StringName:
	var kinds: Array[StringName] = unit.affinities()
	if kinds.is_empty():
		return &""
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = hash([luck, cycle.round_number, int(unit.team), unit.rank])
	return kinds[dice.randi_range(0, kinds.size() - 1)]
