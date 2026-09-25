extends Node

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
const CODES: Dictionary[String, String] = {
	"Allies/Rear": "LR", "Allies/Vanguard": "LV", "Allies/Top": "LT", "Allies/Bottom": "LB",
	"Foes/Vanguard": "RV", "Foes/Rear": "RR", "Foes/Top": "RT", "Foes/Bottom": "RB",
}
const ADJACENT: Dictionary[String, String] = {
	"LR": "LB,LT,LV", "LV": "LB,LR,LT,RV", "LT": "LR,LV,RT", "LB": "LR,LV,RB",
	"RV": "LV,RB,RR,RT", "RR": "RB,RT,RV", "RT": "LT,RR,RV", "RB": "LB,RR,RV",
}

const PLAN_BUDGET: float = 12.0

var _fails: int = 0

# Stages a battle and runs every field, movement and AI check in this probe.
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await _frames(2)
	GameState.save_data = null
	GameState.battle_request = null
	var battle: Battle = BATTLE.instantiate() as Battle
	get_tree().root.add_child(battle)
	await _frames(4)
	_check_graph(battle)
	_check_deploy(battle)
	_check_move(battle)
	_check_bulk(battle)
	_check_blends(battle)
	_check_brains(battle)
	await _check_staging(battle)
	await _autoplay(battle)
	print("FIELD done fails=%d" % _fails)
	get_tree().quit()
	pass

# One area's short code, for readable failure messages.
func _code(area: BattleArea) -> String:
	return CODES[str(area.get_parent().name) + "/" + str(area.name)]

# A roll of areas as their codes.
func _codes(roll: Array[BattleArea]) -> String:
	var bits: PackedStringArray = []
	for one: BattleArea in roll:
		bits.append(_code(one))
	bits.sort()
	return ",".join(bits)

# The area with that code on the staged field.
func _area(battle: Battle, code: String) -> BattleArea:
	for one: BattleArea in battle.formation.areas():
		if _code(one) == code:
			return one
	return null

# The unit with that id on the staged field.
func _find(battle: Battle, id: StringName) -> Entity:
	for unit: Entity in battle.units():
		if unit.character != null and unit.character.id == id:
			return unit
	return null

# That the eight areas border each other the way the court is meant to.
func _check_graph(battle: Battle) -> void:
	var areas: Array[BattleArea] = battle.formation.areas()
	_expect(areas.size() == 8, "eight areas: %d" % areas.size())
	var symmetric: bool = true
	for one: BattleArea in areas:
		var close: String = _codes(one.near())
		_expect(close == ADJACENT[_code(one)], "%s touches %s" % [_code(one), close])
		for other: BattleArea in one.near():
			symmetric = symmetric and other.adjacent(one)
		_expect(one.capacity == 3, "%s holds 3" % _code(one))
	_expect(symmetric, "adjacency runs both ways")
	var anyone: Entity = battle.units()[0]
	for one: BattleArea in areas:
		var melee: String = _codes(battle.formation.reachable(anyone, Action.Reach.MELEE, one))
		var wanted: PackedStringArray = ADJACENT[_code(one)].split(",")
		wanted.append(_code(one))
		wanted.sort()
		_expect(melee == ",".join(wanted), "melee from %s reaches its own area and neighbours"
				% _code(one))
		_expect(battle.formation.reachable(anyone, Action.Reach.RANGED, one).size() == 8,
				"long from %s reaches all eight" % _code(one))
	var rear: BattleArea = _area(battle, "LR")
	for code: String in ["RV", "RT", "RB"]:
		_expect(not _area(battle, code).adjacent(rear), "%s cannot melee the left rearguard" % code)
	pass

# That both sides deploy into their own ranks with room to spare.
func _check_deploy(battle: Battle) -> void:
	var seats: PackedStringArray = []
	for unit: Entity in battle.units():
		seats.append("%s@%s" % [unit.title(), _code(unit.area)])
	print("deployed ", seats)
	_expect(_code(_find(battle, &"evan").area) == "LV" and _code(_find(battle, &"sharona").area)
			== "LV", "the warriors take the left vanguard")
	_expect(_code(_find(battle, &"trevelyan").area) == "LR", "the rogue takes the rearguard")
	_expect(_code(_find(battle, &"dreamer").area) == "LR", "and so does the wizard")
	var husks: int = battle.formation.crew(_area(battle, "RV"), Entity.Team.FOE).size()
	var wraiths: int = battle.formation.crew(_area(battle, "RR"), Entity.Team.FOE).size()
	_expect(husks == 2 and wraiths == 2, "husks forward, wraiths behind")
	pass

# That moving is legal only where it should be, and costs what it should.
func _check_move(battle: Battle) -> void:
	var evan: Entity = _find(battle, &"evan")
	var gwen: Entity = _find(battle, &"sharona")
	var trev: Entity = _find(battle, &"trevelyan")
	var walk: Action = null
	var blade: Action = null
	for deed: Action in evan.deeds():
		if deed is Move:
			walk = deed
		elif deed is Attack:
			blade = deed
	var steps: PackedStringArray = []
	for order: Order in walk.targets(evan, battle):
		steps.append(_code(order.area))
	steps.sort()
	_expect(",".join(steps) == "LB,LR,LT,RV" or ",".join(steps) == "LB,LR,RV",
			"Move offers only neighbours with room: %s" % ",".join(steps))
	var wraith: Entity = battle.formation.crew(_area(battle, "RR"), Entity.Team.FOE)[0]
	_expect(not (blade as OffensiveAction).can_hit(evan, wraith, battle),
			"melee cannot reach two areas off")
	var bow: OffensiveAction = null
	for deed: Action in trev.deeds():
		if deed.display_name == "Light Bow":
			bow = deed as OffensiveAction
	_expect(bow.can_hit(trev, wraith, battle), "a long armament reaches anywhere")
	var into: Outcome = walk.resolve(Order.at(evan, walk, _area(battle, "RV")), battle)
	_expect(into.valid and into.cost == 1, "stepping into the enemy vanguard costs 1")
	var before: int = evan.energy
	battle.runner.push(into)
	battle.runner.resolve_all()
	_expect(_code(evan.area) == "RV" and evan.energy == before - 1, "Evan stands in their vanguard")
	_expect(not battle.formation.has_room(_area(battle, "RV")), "three in an area fills it")
	var after: Outcome = walk.resolve(Order.at(gwen, walk, _area(battle, "RV")), battle)
	_expect(not after.valid, "a full area refuses a fourth")
	_expect((blade as OffensiveAction).can_hit(evan, wraith, battle),
			"from their vanguard, the rear is adjacent")
	var husk: Entity = battle.formation.crew(_area(battle, "RV"), Entity.Team.FOE)[0]
	_expect((blade as OffensiveAction).can_hit(evan, husk, battle),
			"melee reaches the foe in the same area")
	_expect(husk.area == evan.area and husk.global_position.distance_to(evan.global_position) > 1.0,
			"a shared area slots its occupants apart")
	pass

# That a Nightmare which fills an area really does keep everyone else out.
func _check_bulk(battle: Battle) -> void:
	var lone: Nightmare = load("res://characters/nightmares/colossus.tres") as Nightmare
	var roll: Array[Nightmare] = [lone]
	battle._haunt(roll)
	var giant: Entity = null
	for unit: Entity in battle.units():
		if unit.nightmare == lone:
			giant = unit
	_expect(giant != null and giant.alone() and is_equal_approx(giant.stature(), 2.0),
			"a Colossus musters as a single wide Nightmare")
	if giant == null:
		return
	_expect(battle.formation.within(giant.area).size() == 1,
			"it takes an area to itself: %d there" % battle.formation.within(giant.area).size())
	_expect(giant.global_position.distance_to(giant.area.global_position) < 0.01,
			"standing in the middle of it")
	_expect(not battle.formation.has_room(giant.area), "and nobody else may stand there")
	var evan: Entity = _find(battle, &"evan")
	var walk: Action = null
	for deed: Action in evan.deeds():
		if deed is Move:
			walk = deed
	_expect(not (walk as Move).can_enter(evan, giant.area, battle),
			"not even by walking in")
	pass

# That two hazards meeting produce the authored reaction, burst and all.
func _check_blends(battle: Battle) -> void:
	var evan: Entity = _find(battle, &"evan")
	var fire: Hazard = load("res://battle/hazards/burning.tres") as Hazard
	var water: Hazard = load("res://battle/hazards/flood.tres") as Hazard
	var spark: Spark = Spark.new()
	evan.energy = 9
	evan.area.set_hazard(fire, 2, null)
	var steam: Outcome = spark.outcome(Order.at(evan, spark, evan.area).with_option(&"water"),
			battle)
	_expect(steam.weathers.size() == 1 and steam.weathers[0].hazard != null
			and steam.weathers[0].hazard.display_name == "Steam",
			"water on burning ground brews steam")
	_expect(not steam.weathers[0].note.is_empty(), "and the blend says what happened")
	evan.area.set_hazard(fire, 2, null)
	var blast: Outcome = spark.outcome(Order.at(evan, spark, evan.area).with_option(&"poison"),
			battle)
	var standing: int = battle.formation.within(evan.area).size()
	_expect(blast.weathers.size() == 1 and blast.weathers[0].hazard == null,
			"foul air over fire leaves the ground bare")
	_expect(blast.blows.size() == standing and blast.blows[0].amount == 16,
			"and it catches everyone standing there: %d blows" % blast.blows.size())
	evan.area.set_hazard(null, 0)
	var flood: Outcome = spark.outcome(Order.at(evan, spark, evan.area).with_option(&"water"),
			battle)
	_expect(flood.weathers.size() == 1 and flood.weathers[0].hazard != null
			and flood.weathers[0].hazard.display_name == "Flood",
			"clear ground simply floods")
	_expect(battle.blends != null and battle.blends.between(fire, water)
			== battle.blends.between(water, fire), "a blend reads the same from either side")
	evan.area.set_hazard(null, 0)
	pass

# That the AI scores friendly fire as a loss, discounts overkill, backs off when hurt, and plans
# a turn inside a frame.
func _check_brains(battle: Battle) -> void:
	var tactics: Tactics = load("res://battle/tactics/brute.tres") as Tactics
	var evan: Entity = _find(battle, &"evan")
	var gwen: Entity = _find(battle, &"sharona")
	var husk: Entity = battle.formation.crew(_area(battle, "RV"), Entity.Team.FOE)[0]
	var friendly: Outcome = Outcome.natural()
	friendly.blows.append(Hit.upon(gwen, evan, 8))
	var hostile: Outcome = Outcome.natural()
	hostile.blows.append(Hit.upon(husk, evan, 8))
	_expect(tactics.worth(evan, friendly, battle) < 0.0, "striking your own side scores as a loss")
	_expect(tactics.worth(evan, hostile, battle) > 0.0, "striking a foe scores as a gain")
	var overkill: Outcome = Outcome.natural()
	overkill.blows.append(Hit.upon(husk, evan, husk.life + 40))
	var exact: Outcome = Outcome.natural()
	exact.blows.append(Hit.upon(husk, evan, husk.life))
	_expect(tactics.worth(evan, overkill, battle) < tactics.worth(evan, exact, battle) * 1.5,
			"damage past what a foe can take counts for little")
	var hale: float = tactics.standing(evan, evan.area, battle)
	var blood: int = evan.life
	evan.life = maxi(roundi(float(evan.vitals().life) * 0.125), 1)
	var hurt: float = tactics.standing(evan, evan.area, battle)
	evan.life = blood
	_expect(hurt < hale, "and a wounded fighter weighs the danger more: %.1f then %.1f"
			% [hale, hurt])
	var slowest: float = 0.0
	var named: String = ""
	for unit: Entity in battle.units():
		var mind: Tactics = unit.tactics()
		mind.plan(unit, battle)
		var from: int = Time.get_ticks_usec()
		for run: int in range(3):
			mind.plan(unit, battle)
		var took: float = float(Time.get_ticks_usec() - from) / 3000.0
		if took > slowest:
			slowest = took
			named = unit.title()
	print("slowest plan %.2f ms (%s)" % [slowest, named])
	_expect(slowest < PLAN_BUDGET, "every unit plans its turn inside a frame: %.2f ms at worst"
			% slowest + " (%s)" % named)
	pass

# That both sides march on, and that the camera pushes in on a kill.
func _check_staging(battle: Battle) -> void:
	var seats: Dictionary[Entity, Vector3] = {}
	for unit: Entity in battle.units():
		seats[unit] = unit.global_position
	battle.formation.march_in(0.25)
	var away: int = 0
	for unit: Entity in battle.units():
		if unit.global_position.distance_to(seats[unit]) > 8.0:
			away += 1
	_expect(away == battle.units().size(), "a march starts everyone off the stage: %d" % away)
	await _frames(80)
	var home: int = 0
	for unit: Entity in battle.units():
		if unit.global_position.distance_to(seats[unit]) < 0.1:
			home += 1
	_expect(home == battle.units().size(), "and walks them all to their places: %d" % home)
	var mark: Entity = battle.side(Entity.Team.FOE).front()
	battle.camera.frame_field()
	await _frames(40)
	var before: float = battle.camera.global_position.distance_to(mark.global_position)
	battle.camera.punch(mark.global_position)
	await _frames(10)
	var after: float = battle.camera.global_position.distance_to(mark.global_position)
	_expect(after < before, "the camera leans in on a fall: %.1f to %.1f" % [before, after])
	pass

# Plays the staged battle out headlessly, to prove nothing errors mid-fight.
func _autoplay(battle: Battle) -> void:
	battle.cycle.rush()
	battle.cycle.victory_pause = 0.4
	var tactics: Tactics = load("res://battle/tactics/brute.tres") as Tactics
	var frames: int = 0
	var moved: int = 0
	while not battle.cycle.current_state is PhaseFinish and frames < 30000:
		await _frames(1)
		frames += 1
		if battle.hud.prompt.visible and battle.reply < 0:
			battle.answer(true)
			continue
		if not battle.cycle.current_state is PhasePlayer or battle.runner.busy():
			continue
		var plan: Outcome = tactics.plan(battle.cycle.current, battle)
		if plan == null:
			battle.controller.passed.emit()
		else:
			if not plan.steps.is_empty():
				moved += 1
			battle.runner.push(plan)
	_expect(battle.cycle.current_state is PhaseFinish, "an autoplayed fight reaches a result")
	_expect(not battle.result_screen.visible, "the field holds a beat before the debrief")
	var waited: int = 0
	while not battle.result_screen.visible and waited < 180:
		await _frames(1)
		waited += 1
	_expect(battle.result_screen.visible, "then the debrief arrives")
	print("autoplay rounds %d moves %d won %s" % [battle.cycle.round_number, moved,
			GameState.result.won if GameState.result != null else false])
	pass

# Waits a number of frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().physics_frame
	pass

# Records one check: prints PASS or FAIL and counts the failures.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
