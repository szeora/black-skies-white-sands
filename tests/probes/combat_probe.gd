extends Node

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
const SEA: Encounter = preload("res://world/library/leviathan.tres")
const HOURGLASS: Article = preload("res://items/library/hourglass.tres")
const DECLARE_BUDGET: float = 12.0

var _fails: int = 0
var _blows: Array[Hit] = []
var _wave: BattleEvent = SEA.events[0]

# Stages a battle and runs every intent, positioning, break, event and reserve check.
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await _frames(2)
	GameState.save_data = null
	GameState.battle_request = null
	var battle: Battle = BATTLE.instantiate() as Battle
	get_tree().root.add_child(battle)
	await _frames(4)
	battle.runner.struck.connect(func(blow: Hit) -> void: _blows.append(blow))
	var trev: Entity = _find(battle, &"trevelyan")
	_expect(trev.area == _area(battle, "Left Rearguard"), "the rogue deploys in the rearguard")
	battle.formation.place(trev, _area(battle, "Upper Left Flank"), true)
	_check_engagement(battle)
	_check_screening(battle)
	_check_pincer(battle)
	_check_break(battle)
	_check_intents(battle)
	_check_teamwork(battle)
	_check_events(battle)
	_check_reserve(battle)
	await _autoplay(battle)
	battle.queue_free()
	await _frames(2)
	await _sea_fight()
	print("COMBAT done fails=%d" % _fails)
	get_tree().quit()
	pass

# The unit with that id on the staged field.
func _find(battle: Battle, id: StringName) -> Entity:
	for unit: Entity in battle.units():
		if unit.character != null and unit.character.id == id:
			return unit
	return null

# The area with that display name on the staged field.
func _area(battle: Battle, called: String) -> BattleArea:
	for one: BattleArea in battle.formation.areas():
		if one.display_name == called:
			return one
	return null

# The first foe of one kind, by display name.
func _foe(battle: Battle, called: String) -> Entity:
	for unit: Entity in battle.side(Entity.Team.FOE):
		if unit.title().begins_with(called):
			return unit
	return null

# One unit's deed by display name.
func _deed(unit: Entity, called: String) -> Action:
	for deed: Action in unit.deeds():
		if deed.display_name == called:
			return deed
	return null

# The unit's Move.
func _walk(unit: Entity) -> Move:
	for deed: Action in unit.deeds():
		if deed is Move:
			return deed as Move
	return null

# Tops everyone's Energy up, so a check never fails for want of it.
func _refill(battle: Battle) -> void:
	for unit: Entity in battle.units():
		unit.energy = 99
	pass

# Plays an outcome through the runner at once, and hands back the blows it landed.
func _play(battle: Battle, made: Outcome) -> Array[Hit]:
	_blows.clear()
	battle.runner.push(made)
	battle.runner.resolve_all()
	return _blows.duplicate()

# -------------------------------------------------------------------------------------------------

# That a Long attack from a unit sharing its area with a foe lands at half, and that walking out
# of that area gives the foe a free Attack.
func _check_engagement(battle: Battle) -> void:
	var trev: Entity = _find(battle, &"trevelyan")
	var husk: Entity = _foe(battle, "Husk")
	var wraith: Entity = _foe(battle, "Wraith")
	var bow: OffensiveAction = _deed(trev, "Light Bow") as OffensiveAction
	var home: BattleArea = trev.area
	var calm: Hit = bow.blow_on(trev, wraith)
	_expect(not battle.formation.engaged(trev), "a rogue alone on a flank is not engaged")
	var foes_home: BattleArea = husk.area
	battle.formation.place(husk, home, true)
	_expect(battle.formation.engaged(trev), "a husk walking into the flank engages the rogue")
	battle.formation.refresh_placements()
	var tag: Condition = Formation.placement_mark(Condition.Placement.ENGAGED)
	_expect(trev.wears(tag) and husk.wears(tag), "and both wear Engaged as a tag")
	var tight: Hit = bow.blow_on(trev, wraith)
	_expect(absi(tight.raw - roundi(float(calm.raw) * 0.5)) <= 1
			and tight.remarks.has("Engaged"),
			"and the bow lands at half: %d then %d, %s" % [calm.raw, tight.raw, tight.remarks])
	var claw: OffensiveAction = husk.deeds()[0] as OffensiveAction
	_expect(claw.blow_on(husk, trev).remarks.is_empty(), "a melee blow is not hindered at all")
	battle.formation.place(husk, foes_home, true)
	battle.formation.refresh_placements()
	_expect(not trev.wears(tag), "which comes off once the husk is gone")
	var evan: Entity = _find(battle, &"evan")
	var line: BattleArea = evan.area
	battle.formation.place(husk, line, true)
	var blood: int = evan.life
	var away: BattleArea = _area(battle, "Left Rearguard")
	var walk: Move = _walk(evan)
	_refill(battle)
	var landed: Array[Hit] = _play(battle, walk.outcome(Order.at(evan, walk, away), battle))
	var free: bool = false
	for blow: Hit in landed:
		free = free or (blow.source == husk and blow.remarks.has("Engaged"))
	_expect(free and evan.area == away, "walking out gives the husk a free Attack: %d blows"
			% landed.size())
	var hale: int = evan.life
	landed = _play(battle, walk.outcome(Order.at(evan, walk, line), battle))
	_expect(landed.is_empty() and evan.life == hale, "walking in costs nothing")
	battle.formation.place(husk, foes_home, true)
	evan.life = blood
	pass

# That a Vanguard holding one of its own screens its Rearguard from Long attacks, unless the
# shot comes from a Flank.
func _check_screening(battle: Battle) -> void:
	var trev: Entity = _find(battle, &"trevelyan")
	var wraith: Entity = _foe(battle, "Wraith")
	var bow: OffensiveAction = _deed(trev, "Light Bow") as OffensiveAction
	var home: BattleArea = trev.area
	var open: Hit = bow.blow_on(trev, wraith)
	_expect(not battle.formation.covered(trev, wraith), "from a flank the rearguard is open")
	battle.formation.place(trev, _area(battle, "Left Rearguard"), true)
	var hid: Hit = bow.blow_on(trev, wraith)
	_expect(battle.formation.covered(trev, wraith) and hid.remarks.has("Screened")
			and absi(hid.raw - roundi(float(open.raw) * 0.5)) <= 1,
			"from the rearguard, the husks screen the wraiths: %d then %d" % [open.raw, hid.raw])
	var screen: BattleArea = _area(battle, "Right Vanguard")
	var husks: Array[Entity] = battle.formation.crew(screen, Entity.Team.FOE)
	for one: Entity in husks:
		battle.formation.place(one, _area(battle, "Upper Right Flank"), true)
	_expect(not battle.formation.covered(trev, wraith), "and an empty vanguard screens nobody")
	for one: Entity in husks:
		battle.formation.place(one, screen, true)
	var dreamer: Entity = _find(battle, &"dreamer")
	battle.formation.refresh_placements()
	var shelter: Condition = Formation.placement_mark(Condition.Placement.SCREENED)
	_expect(dreamer.wears(shelter) and wraith.wears(shelter)
			and not _find(battle, &"evan").wears(shelter),
			"both rearguards wear Screened, the vanguards do not")
	var spell: OffensiveAction = null
	for deed: Action in dreamer.deeds():
		if deed is OffensiveAction and deed.spell and spell == null:
			spell = deed as OffensiveAction
	_expect(spell == null or battle.formation.position_share(dreamer, wraith, spell) == 1.0,
			"a spell ignores the screen")
	battle.formation.place(trev, home, true)
	pass

# That striking a foe with hostile bodies on two of its sides brings an ally at another side in
# with a follow-up at half strength, and that one side is not enough.
func _check_pincer(battle: Battle) -> void:
	var evan: Entity = _find(battle, &"evan")
	var trev: Entity = _find(battle, &"trevelyan")
	var husk: Entity = _foe(battle, "Husk")
	var blade: Action = evan.primary()
	var home: BattleArea = trev.area
	var blood: int = husk.life
	_expect(not battle.formation.flanked(husk), "a husk faced from one side is not flanked")
	_refill(battle)
	var alone: Array[Hit] = _play(battle, blade.outcome(Order.on(evan, blade, husk), battle))
	_expect(alone.size() == 1, "so a blow on it brings nobody in: %d blows" % alone.size())
	husk.life = blood
	husk.poise = husk.poise_most()
	battle.formation.place(trev, _area(battle, "Upper Right Flank"), true)
	_expect(battle.formation.flanked(husk), "a rogue on its flank closes the pincer")
	battle.formation.refresh_placements()
	_expect(husk.wears(Formation.placement_mark(Condition.Placement.FLANKED)),
			"and the husk wears Flanked")
	_refill(battle)
	var both: Array[Hit] = _play(battle, blade.outcome(Order.on(evan, blade, husk), battle))
	var follow: Hit = null
	for blow: Hit in both:
		if blow.remarks.has("Pincer"):
			follow = blow
	_expect(follow != null and follow.source == trev and follow.reflex,
			"and the rogue follows the blow up: %d blows" % both.size())
	_expect(both.size() == 2, "once, without the follow-up chaining")
	husk.life = blood
	husk.poise = husk.poise_most()
	husk.lift(Entity.BROKEN)
	battle.formation.place(trev, home, true)
	pass

# That blows from a Flank wear a Nightmare's poise down, that at none it is Broken, loses its
# next turn and takes more, and that it comes back first with its poise whole.
func _check_break(battle: Battle) -> void:
	var trev: Entity = _find(battle, &"trevelyan")
	var husk: Entity = _foe(battle, "Husk")
	var bow: OffensiveAction = _deed(trev, "Light Bow") as OffensiveAction
	var blood: int = husk.life
	_expect(husk.poise == husk.poise_most() and husk.poise > 0,
			"a husk starts with its poise whole: %d" % husk.poise)
	var whole: Hit = bow.blow_on(trev, husk)
	var home: BattleArea = trev.area
	battle.formation.place(trev, _area(battle, "Left Rearguard"), true)
	_refill(battle)
	_play(battle, bow.outcome(Order.on(trev, bow, husk), battle))
	var rear_wear: int = husk.poise_most() - husk.poise
	battle.formation.place(trev, home, true)
	husk.poise = husk.poise_most()
	var shots: int = 0
	while not husk.wears(Entity.BROKEN) and shots < 8 and husk.alive():
		husk.life = blood
		_refill(battle)
		_play(battle, bow.outcome(Order.on(trev, bow, husk), battle))
		shots += 1
	husk.life = blood
	_expect(rear_wear == 0, "a plain shot from behind wears nothing")
	_expect(husk.wears(Entity.BROKEN) and shots <= husk.poise_most(),
			"shots from a flank break it: %d shots" % shots)
	_expect(husk.skips() and is_equal_approx(husk.frailty(), 1.5), "Broken, it loses its turn")
	var broken: Hit = bow.blow_on(trev, husk)
	_expect(absi(broken.raw - roundi(float(whole.raw) * 1.5)) <= 1,
			"and takes half again the damage: %d then %d" % [whole.raw, broken.raw])
	var acted: bool = battle.cycle.open_turn(husk)
	battle.runner.resolve_all()
	battle.cycle.close_turn()
	_expect(not acted and not husk.wears(Entity.BROKEN), "its lost turn passes and it recovers")
	_expect(husk.poise == husk.poise_most(), "with its poise whole again: %d" % husk.poise)
	var order: Array[Entity] = TurnCycle.ordered(battle.units())
	_expect(order[0] == husk, "and it acts first the next round: %s" % order[0].title())
	husk.notes.erase(&"rallies")
	husk.life = blood
	pass

# That every foe says what it will do next, that the party sees it on the foe, the target and
# the court, and that the foe holds to it: striking, stepping in, or striking an emptied area.
func _check_intents(battle: Battle) -> void:
	var husk: Entity = _foe(battle, "Husk")
	for unit: Entity in battle.units():
		battle.declare(unit)
	battle.show_intents()
	var said: Intent = husk.declared
	_expect(said != null and said.target != null, "a husk declares whom it will strike: %s"
			% (said.label(true) if said != null else "nothing"))
	if said == null or said.target == null:
		return
	_expect(husk.intent.visible and husk.intent.text.contains(said.target.title()),
			"the words show over it: %s" % husk.intent.text)
	_expect(said.target.threatened, "and its target is ringed")
	var told: String = said.label(true)
	_expect(said.forecast <= 0 or told.ends_with("(%d)" % said.forecast),
			"with foresight it says how hard: %s" % told)
	_expect(not said.label(false).contains("("), "without, it does not")
	var ally_said: bool = false
	for unit: Entity in battle.side(Entity.Team.ALLY):
		ally_said = ally_said or unit.declared != null
	_expect(not ally_said, "the party declares nothing")
	var slowest: float = 0.0
	for unit: Entity in battle.units():
		var from: int = Time.get_ticks_usec()
		unit.tactics().declare(unit, battle)
		var took: float = float(Time.get_ticks_usec() - from) / 1000.0
		print("declare %.2f ms (%s)" % [took, unit.title()])
		slowest = maxf(slowest, took if unit.team == Entity.Team.FOE else 0.0)
	_expect(slowest < DECLARE_BUDGET, "every foe declares inside a frame: %.2f ms at worst"
			% slowest)
	var held: Outcome = husk.tactics().hold_to(husk, battle)
	_expect(held != null and held.order.action == said.deed and held.order.target == said.target,
			"on its turn it holds to what it said")
	var victim: Entity = said.target
	var stood: BattleArea = victim.area
	battle.formation.place(victim, _area(battle, "Left Rearguard"), true)
	held = husk.tactics().hold_to(husk, battle)
	_expect(held != null and held.order.action is Move,
			"a target that steps back is chased: %s" % (Battle.deed_line(held.order)
			if held != null else "nothing"))
	battle.formation.place(victim, stood, true)
	var wraith: Entity = _foe(battle, "Wraith")
	var sweep: OffensiveAction = OffensiveAction.new()
	sweep.display_name = "Probe Sweep"
	sweep.whole_area = true
	sweep.reach = Action.Reach.RANGED
	sweep.harm = 8
	sweep.cost = 2
	var dreamer: Entity = _find(battle, &"dreamer")
	var aim: Intent = Intent.new()
	aim.actor = wraith
	aim.deed = sweep
	aim.area = dreamer.area
	wraith.declared = aim
	battle.show_intents()
	_expect(dreamer.area.threat.contains(wraith.title()), "an area strike marks the area: %s"
			% dreamer.area.threat)
	var marked: BattleArea = dreamer.area
	battle.formation.place(dreamer, _area(battle, "Upper Left Flank"), true)
	held = wraith.tactics().hold_to(wraith, battle)
	_expect(held != null and held.order.action == sweep and held.blows.is_empty()
			and held.cost == 2, "an emptied area is struck anyway, on nobody")
	battle.formation.place(dreamer, marked, true)
	wraith.declared = null
	battle.show_intents()
	_expect(marked.threat.is_empty(), "and the mark lifts with the intent")
	pass

# That a Wraith has a strike of its own, and that a foe does not declare what an ally already has:
# a second Veil over an area one is already promised to.
func _check_teamwork(battle: Battle) -> void:
	var wraiths: Array[Entity] = []
	for unit: Entity in battle.side(Entity.Team.FOE):
		if unit.title().begins_with("Wraith"):
			wraiths.append(unit)
	var strike: OffensiveAction = _deed(wraiths[0], "Chill") as OffensiveAction
	_expect(strike != null and not strike.spell and strike.harm > 0
			and wraiths[0].reach_of(strike) == Action.Reach.RANGED,
			"a Wraith has a long-range strike beside its spells")
	var veil: Action = _deed(wraiths[0], "Veil")
	var spot: BattleArea = wraiths[0].area
	var promised: Outcome = veil.outcome(Order.at(wraiths[0], veil, spot), battle)
	wraiths[0].declared = Intent.of(promised)
	var mind: Tactics = wraiths[1].tactics()
	var alone: Outcome = veil.outcome(Order.at(wraiths[1], veil, spot), battle)
	var here: float = mind.standing(wraiths[1], wraiths[1].area, battle)
	var promised_score: float = mind.score(alone, battle, here)
	wraiths[0].declared = null
	var open_score: float = mind.score(alone, battle, here)
	_expect(promised_score < open_score, "a Veil already promised to an area is worth less: "
			+ "%.1f against %.1f" % [promised_score, open_score])
	wraiths[0].declared = Intent.of(promised)
	battle.declare(wraiths[1])
	var said: Intent = wraiths[1].declared
	_expect(said != null and not (said.deed == veil and said.area == spot),
			"so the second Wraith declares something else: %s"
			% (said.label(true) if said != null else "nothing"))
	for one: Entity in wraiths:
		one.declared = null
	pass

# That a battlefield event marks the area where the party stands thickest a round ahead, then
# strikes whoever is still in it and leaves its hazard, and strikes nobody who stepped out.
func _check_events(battle: Battle) -> void:
	var roll: Array[BattleEvent] = [_wave]
	battle.events = roll
	battle.stir_events(_wave.first)
	var marked: BattleArea = null
	for area: BattleArea in battle.formation.areas():
		if area.threat.contains(_wave.display_name):
			marked = area
	_expect(marked != null, "the wave marks an area a round ahead: %s"
			% (marked.display_name if marked != null else "none"))
	if marked == null:
		return
	var caught: Array[Entity] = battle.formation.crew(marked, Entity.Team.ALLY)
	var most: bool = true
	for area: BattleArea in battle.formation.areas():
		most = most and battle.formation.crew(area, Entity.Team.ALLY).size() <= caught.size()
	_expect(most, "where the party stands thickest: %d there" % caught.size())
	var blood: Dictionary[Entity, int] = {}
	for one: Entity in caught:
		blood[one] = one.life
	_blows.clear()
	battle.stir_events(_wave.first + 1)
	battle.runner.resolve_all()
	var hurt: bool = true
	for one: Entity in caught:
		hurt = hurt and one.life == maxi(blood[one] - _wave.harm, 0)
	_expect(hurt, "the wave breaks over everyone still there, past Guard")
	_expect(marked.hazard == _wave.hazard, "and leaves its hazard behind")
	_expect(marked.threat.is_empty(), "and the mark is gone until the next wave")
	for one: Entity in caught:
		one.life = blood[one]
	marked.set_hazard(null, 0)
	battle.stir_events(_wave.first + _wave.every)
	var again: BattleArea = null
	for area: BattleArea in battle.formation.areas():
		if area.threat.contains(_wave.display_name):
			again = area
	var fled: Array[Entity] = battle.formation.crew(again, Entity.Team.ALLY) \
			if again != null else []
	var seats: Dictionary[Entity, BattleArea] = {}
	for one: Entity in fled:
		seats[one] = one.area
		var out: BattleArea = null
		for there: BattleArea in again.near():
			if out == null and there.belongs(Entity.Team.ALLY) \
					and battle.formation.has_room(there, one):
				out = there
		battle.formation.place(one, out, true)
	_blows.clear()
	battle.stir_events(_wave.first + _wave.every + 1)
	battle.runner.resolve_all()
	_expect(again != null and _blows.is_empty(), "stepping out of the mark escapes the wave")
	for one: Entity in fled:
		battle.formation.place(one, seats[one], true)
	if again != null:
		again.set_hazard(null, 0)
	var none: Array[BattleEvent] = []
	battle.events = none
	pass

# That an amulet with Reserve keeps unspent Energy over to the next turn, and nobody else does.
func _check_reserve(battle: Battle) -> void:
	var evan: Entity = _find(battle, &"evan")
	var gwen: Entity = _find(battle, &"sharona")
	evan.character.equip(Item.of(HOURGLASS))
	evan.rebuild()
	_expect(evan.carry() == 2, "the hourglass lets its bearer carry 2 Energy")
	for one: Entity in [evan, gwen]:
		battle.cycle.current = one
		one.energy = 3
		battle.cycle.close_turn()
		one.renew()
	_expect(evan.energy == evan.vitals().energy + 2, "and the next turn starts with 2 more: %d"
			% evan.energy)
	_expect(gwen.energy == gwen.vitals().energy, "without it, nothing carries: %d" % gwen.energy)
	pass

# Plays the staged fight out, counting how often a foe did what it declared.
func _autoplay(battle: Battle) -> void:
	var said: Dictionary[Entity, Intent] = {}
	var turns: Array[int] = [0, 0]
	battle.cycle.turn_opened.connect(func(unit: Entity) -> void:
			if unit.team == Entity.Team.FOE and unit.declared != null:
				said[unit] = unit.declared)
	battle.runner.began.connect(func(made: Outcome) -> void:
			var actor: Entity = made.order.actor if made.order != null else null
			if actor == null or not said.has(actor) or made.order.action is Move:
				return
			turns[0] += 1
			if made.order.action == said[actor].deed:
				turns[1] += 1
			said.erase(actor))
	await _play_out(battle)
	print("autoplay rounds %d, foes did what they said %d of %d"
			% [battle.cycle.round_number, turns[1], turns[0]])
	_expect(battle.cycle.current_state is PhaseFinish, "an autoplayed fight reaches a result")
	_expect(turns[0] > 0 and turns[1] * 4 >= turns[0] * 3,
			"foes mostly do what they declared: %d of %d" % [turns[1], turns[0]])
	pass

# Stages the fight at sea, wave and all, and plays it out: the wave marks and breaks.
func _sea_fight() -> void:
	var battle: Battle = BATTLE.instantiate() as Battle
	battle.foes = SEA.foes
	battle.events = SEA.events
	get_tree().root.add_child(battle)
	await _frames(4)
	var marks: Array[int] = [0, 0]
	battle.cycle.round_opened.connect(func(_number: int) -> void:
			for area: BattleArea in battle.formation.areas():
				if area.threat.contains(_wave.display_name):
					marks[0] += 1)
	battle.runner.struck.connect(func(blow: Hit) -> void:
			if blow.source == null and blow.deed == null:
				marks[1] += 1)
	await _play_out(battle)
	print("sea fight rounds %d, waves marked %d, blows from waves %d"
			% [battle.cycle.round_number, marks[0], marks[1]])
	_expect(battle.cycle.current_state is PhaseFinish, "the fight at sea reaches a result")
	_expect(marks[0] > 0 and marks[1] > 0, "the wave marks the court and breaks over it")
	battle.queue_free()
	pass

# Rushes a fight through to its end, the party played by the Brute tactics.
func _play_out(battle: Battle) -> void:
	battle.cycle.rush()
	battle.cycle.victory_pause = 0.4
	var tactics: Tactics = load("res://battle/tactics/brute.tres") as Tactics
	var frames: int = 0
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
			battle.runner.push(plan)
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
