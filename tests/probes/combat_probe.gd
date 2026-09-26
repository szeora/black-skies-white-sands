extends Node

# The fight itself (GAME.md, Combat): intents declared and held to, Defiances readied and enacted
# against the move in front of them (strike first, cancel, take the blow), Fracture, ambushes,
# falls that scar the attribute of the blow, the Dreamer banished on a fourth, the planner inside
# a frame, and an autoplayed fight reaching a result.

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
const WARDED: Condition = preload("res://characters/conditions/warded.tres")
const FIRE: Element = preload("res://battle/elements/fire.tres")
const BRUTE: Tactics = preload("res://battle/tactics/brute.tres")
const PLAN_BUDGET: float = 12.0

var _fails: int = 0

# Runs every combat check, each on a fresh standalone battle.
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await _frames(2)
	GameState.save_data = null
	GameState.battle_request = null
	var battle: Battle = await _stage()
	_check_intents(battle)
	_check_planning(battle)
	await _drop(battle)
	battle = await _stage()
	_check_intercept(battle)
	_check_cancel(battle)
	_check_strike_first(battle)
	_check_refuse_and_lapse(battle)
	_check_enemy_defiance(battle)
	await _drop(battle)
	battle = await _stage()
	_check_fracture(battle)
	_check_falls(battle)
	await _drop(battle)
	await _check_ambush(BattleRequest.Ambush.PARTY)
	await _check_ambush(BattleRequest.Ambush.FOES)
	battle = await _stage()
	battle.set_process(true)
	await _autoplay(battle)
	await _drop(battle)
	print("COMBAT done fails=%d" % _fails)
	get_tree().quit()
	pass

# -------------------------------------------------------------------------------------------------

# That every foe says what it will do when a round opens, shown over it with a line to its mark,
# the party declaring nothing, and the foe holding to it when its turn comes.
func _check_intents(battle: Battle) -> void:
	battle.cycle.open_round()
	var declared: int = 0
	for unit: Entity in battle.units():
		if unit.team == Entity.Team.ALLY:
			_expect(unit.declared == null, "%s, of the party, declares nothing" % unit.title())
			continue
		if unit.declared != null:
			declared += 1
			_expect(unit.intent.text.begins_with(unit.declared.deed.display_name + " > "),
					"%s says %s" % [unit.title(), unit.intent.text])
	_expect(declared == battle.side(Entity.Team.FOE).size(), "every foe declares")
	var husk: Entity = _foe(battle, "Husk")
	var aim: Intent = husk.declared
	_expect(aim.target != null and aim.target.threatened and husk.aim_line.visible,
			"a red ring under whoever it names, and a line to them on the ground")
	var held: Outcome = husk.tactics().plan(husk, battle)
	_expect(held != null and held.order.action == aim.deed and held.order.target == aim.target,
			"the Husk holds to what it declared")
	_expect(not husk.intent.text.contains("("), "how hard it lands is hidden without Foresight")
	var seer: Character = _fresh("bellanor")
	var mage: Entity = _find(battle, &"dreamer")
	mage.character.archetypes.append(seer.archetype())
	mage.rebuild()
	battle.show_intents()
	_expect(husk.intent.text.contains("("), "an Oracle's Foresight shows it: %s" % husk.intent.text)
	mage.character.archetypes.pop_back()
	mage.rebuild()
	pass

# That planning a turn and declaring the next stay inside a frame for every unit.
func _check_planning(battle: Battle) -> void:
	var slowest: float = 0.0
	for unit: Entity in battle.units():
		var began: int = Time.get_ticks_usec()
		BRUTE.plan(unit, battle)
		BRUTE.declare(unit, battle)
		slowest = maxf(slowest, float(Time.get_ticks_usec() - began) / 1000.0)
	_expect(slowest < PLAN_BUDGET, "every unit plans and declares in %.2f ms at most" % slowest)
	pass

# That a Defiance is held with its turn, and Valor takes a blow meant for an ally, warded.
func _check_intercept(battle: Battle) -> void:
	var adam: Entity = _find(battle, &"adam")
	var eleonora: Entity = _find(battle, &"eleonora")
	var husk: Entity = _foe(battle, "Husk")
	var valor: Action = _deed(adam, "Valor")
	_open(battle, adam)
	var orders: Array[Order] = valor.targets(adam, battle)
	_expect(orders.size() == 1 and orders[0].readying, "a Defiance is held with no aim yet")
	battle.commit(valor.outcome(orders[0], battle))
	battle.runner.resolve_all()
	_expect(adam.held == valor and adam.energy == 0, "holding it takes the turn")
	_expect(adam.essence == adam.vitals().essence, "and costs nothing until it is enacted")
	battle.cycle.close_turn()
	var ravage: Action = _deed(husk, "Ravage")
	_open(battle, husk)
	var blow: Outcome = ravage.outcome(Order.on(husk, ravage, eleonora), battle)
	var full: int = blow.blows[0].amount
	battle.commit(blow)
	_expect(battle.hud.prompt.visible and battle.committing(), "the player is asked to defy")
	var whole: int = eleonora.life
	var before: int = adam.life
	battle.answer(true)
	_play(battle)
	_expect(eleonora.life == whole, "the ally is spared")
	_expect(adam.life == before - roundi(float(full) * 0.5),
			"Adam takes it, warded to half: %d of %d" % [before - adam.life, full])
	_expect(adam.held == null and adam.essence == adam.vitals().essence - 2,
			"the Defiance is spent, and its 2 Essence with it")
	battle.cycle.close_turn()
	pass

# That a Defiance that cancels leaves the enemy's move to nothing, and the move is still paid.
func _check_cancel(battle: Battle) -> void:
	var trev: Entity = _find(battle, &"trevelyan")
	var eleonora: Entity = _find(battle, &"eleonora")
	var husk: Entity = _foe(battle, "Husk")
	var stop: Ability = Ability.new()
	stop.display_name = "Probe Stop"
	stop.kind = Action.Kind.DEFIANCE
	stop.target = Action.Target.FOE
	stop.answer = Ability.Answer.CANCEL
	stop.cost = 1
	trev.hold(stop)
	_open(battle, husk)
	var ravage: Action = _deed(husk, "Ravage")
	var whole: int = eleonora.life
	var energy: int = husk.energy
	battle.commit(ravage.outcome(Order.on(husk, ravage, eleonora), battle))
	battle.answer(true)
	_play(battle)
	_expect(eleonora.life == whole, "a cancelled move does nothing")
	_expect(husk.energy == energy - ravage.cost, "and its Energy is spent all the same")
	_expect(not husk.wears(Ability.mark_of(Ability.DEFIED_PATH)), "the mark is cleared after")
	battle.cycle.close_turn()
	pass

# That a Defiance that strikes first can fell the mover before its move lands.
func _check_strike_first(battle: Battle) -> void:
	var adam: Entity = _find(battle, &"adam")
	var eleonora: Entity = _find(battle, &"eleonora")
	var husk: Entity = _foe(battle, "Husk")
	var smite: Ability = Ability.new()
	smite.display_name = "Probe Smite"
	smite.kind = Action.Kind.DEFIANCE
	smite.target = Action.Target.FOE
	smite.harm = 200
	smite.cost = 1
	adam.essence = 3
	adam.hold(smite)
	_open(battle, husk)
	var ravage: Action = _deed(husk, "Ravage")
	var whole: int = eleonora.life
	battle.commit(ravage.outcome(Order.on(husk, ravage, eleonora), battle))
	battle.answer(true)
	_play(battle)
	_expect(not husk.alive() and eleonora.life == whole, "the mover falls before it can move")
	battle.cycle.close_turn()
	pass

# That a Defiance let pass stays held for the next enemy move, and lapses when its holder's turn
# comes round; and that it cannot be held once the turn has been acted in.
func _check_refuse_and_lapse(battle: Battle) -> void:
	var trev: Entity = _find(battle, &"trevelyan")
	var eleonora: Entity = _find(battle, &"eleonora")
	var wraith: Entity = _foe(battle, "Wraith")
	var song: Action = _deed(trev, "Countersong")
	var chill: Action = _deed(wraith, "Chill")
	trev.essence = trev.vitals().essence
	trev.hold(song)
	_open(battle, wraith)
	battle.commit(chill.outcome(Order.on(wraith, chill, eleonora), battle))
	_expect(not battle.hud.prompt.visible, "Countersong does not answer an Action")
	_play(battle)
	var hex: Action = _deed(wraith, "Hex")
	wraith.power = wraith.vitals().power
	battle.commit(hex.outcome(Order.on(wraith, hex, eleonora), battle))
	_expect(battle.hud.prompt.visible, "but is offered against a Spell")
	battle.answer(false)
	_play(battle)
	_expect(trev.held == song, "let pass, it is still held")
	battle.cycle.close_turn()
	_open(battle, trev)
	_expect(trev.held == null, "and lapses when its holder's turn comes round")
	var attack: Action = trev.deeds()[0]
	battle.commit(attack.outcome(Order.on(trev, attack, wraith), battle))
	battle.runner.resolve_all()
	_expect(song.targets(trev, battle).is_empty(), "no Defiance once the turn has been acted in")
	battle.cycle.close_turn()
	pass

# That a foe holding a Defiance answers a move aimed at it by itself, when its brain says so.
func _check_enemy_defiance(battle: Battle) -> void:
	var wraith: Entity = _foe(battle, "Wraith")
	var adam: Entity = _find(battle, &"adam")
	var veil: Action = _deed(wraith, "Veil")
	var eager: Tactics = BRUTE.duplicate() as Tactics
	eager.answer_edge = -1000.0
	wraith.nightmare = wraith.nightmare.duplicate() as Nightmare
	wraith.nightmare.tactics = eager
	wraith.essence = wraith.vitals().essence
	wraith.hold(veil)
	_open(battle, adam)
	var attack: Action = adam.deeds()[0]
	var whole: int = wraith.life
	var energy: int = adam.energy
	battle.commit(attack.outcome(Order.on(adam, attack, wraith), battle))
	_expect(not battle.hud.prompt.visible, "the player is not asked about a foe's Defiance")
	_play(battle)
	var dodged: bool = wraith.life == whole
	_expect(wraith.held == null and wraith.essence == wraith.vitals().essence - veil.cost,
			"the Wraith enacts Veil against the blow aimed at it (%s)"
			% ("dodged" if dodged else "the contest lost"))
	_expect(adam.energy == energy - attack.cost, "Adam's Attack is paid either way")
	battle.cycle.close_turn()
	pass

# That poise worn to nothing Fractures a Nightmare: it loses its next turn and takes half again,
# then its poise comes back and it acts first the round after.
func _check_fracture(battle: Battle) -> void:
	var husk: Entity = _foe(battle, "Husk")
	var adam: Entity = _find(battle, &"adam")
	_expect(husk.poise == 2 and husk.heavy() == 12, "a Husk has 2 poise, worn by a 12 blow")
	var burn: Outcome = Outcome.natural()
	burn.doses.append(ElementChange.of(husk, &"fire", 1, adam))
	battle.runner.react(burn)
	battle.runner.resolve_all()
	_expect(husk.poise == 1, "a stack of what it is weak to wears one: %d" % husk.poise)
	var heavy: Outcome = Outcome.natural()
	heavy.blows.append(Hit.upon(husk, adam, 12))
	battle.runner.react(heavy)
	battle.runner.resolve_all()
	var broken: Condition = Entity.fractured_mark()
	_expect(husk.poise == 0 and husk.wears(broken), "a heavy blow wears the last: Fractured")
	_expect(is_equal_approx(husk.frailty(), 1.5), "taking half again the damage")
	_expect(not _open(battle, husk), "it loses its turn")
	_expect(husk.poise == 2 and husk.notes.has(&"rallies"), "then its poise is whole again")
	var order: Array[Entity] = TurnCycle.ordered(battle.units())
	_expect(order[0] == husk, "and it acts first the round after")
	husk.stacks.clear()
	husk.notes.erase(&"rallies")
	pass

# That a fall scars the attribute of the blow that caused it, a companion's fourth costs them on
# Twilight, and the Dreamer's fourth sends them home.
func _check_falls(battle: Battle) -> void:
	var eleonora: Entity = _find(battle, &"eleonora")
	var husk: Entity = _foe(battle, "Husk")
	var fall: Outcome = Outcome.natural()
	fall.blows.append(Hit.upon(eleonora, husk, 999, Attributes.Kind.DEXTERITY))
	battle.runner.react(fall)
	battle.runner.resolve_all()
	_expect(not eleonora.alive() and eleonora.down, "Eleonora falls unconscious")
	_expect(eleonora.fell_to == Attributes.Kind.DEXTERITY, "to a blow driven by Dexterity")
	var tale: BattleResult = BattleResult.of(battle, false)
	_expect(tale.fell.get(eleonora.character, -1) == Attributes.Kind.DEXTERITY,
			"the result carries what she fell to")
	var run: SaveData = SaveData.new()
	run.roster.append(eleonora.character)
	var ask: BattleRequest = BattleRequest.against(load("res://world/library/husks.tres")
			as Encounter, &"probe", 1)
	run.apply_result(tale, ask)
	_expect(eleonora.character.scars.size() == 1
			and eleonora.character.scars[0].attribute == Attributes.Kind.DEXTERITY,
			"a fall leaves a scar: -1 Dexterity")
	_expect(tale.scars.size() == 1, "and the result says so: %s" % tale.scars)
	for index: int in range(3):
		eleonora.character.take_scar(Scar.taken("Probe", Attributes.Kind.STRENGTH))
	var fourth: BattleResult = BattleResult.new()
	fourth.fell[eleonora.character] = Attributes.Kind.STRENGTH
	run.apply_result(fourth, ask)
	_expect(not run.roster.has(eleonora.character) and fourth.lost_forever.size() == 1,
			"a fourth fall on Twilight costs a companion for good")
	var mage: Entity = _find(battle, &"dreamer")
	for index: int in range(3):
		mage.character.take_scar(Scar.taken("Probe", Attributes.Kind.PSYCHE))
	var last: Outcome = Outcome.natural()
	last.blows.append(Hit.upon(mage, husk, 999))
	battle.runner.react(last)
	battle.runner.resolve_all()
	_expect(battle.banished and battle.verdict() == 0,
			"the Dreamer's fourth fall ends the battle and sends them home")
	pass

# That whoever caught the other unaware opens with a free one-Energy strike from every unit of
# its side on a random enemy, before the first round.
func _check_ambush(side: BattleRequest.Ambush) -> void:
	var battle: Battle = BATTLE.instantiate() as Battle
	battle.ambush = side
	var struck: Dictionary[Entity.Team, int] = {}
	get_tree().root.add_child(battle)
	battle.cycle.rush()
	battle.runner.began.connect(func(made: Outcome) -> void:
			if made.order != null and made.order.free:
				var team: Entity.Team = made.order.actor.team
				struck[team] = struck.get(team, 0) + 1)
	var frames: int = 0
	while battle.cycle.round_number < 1 and frames < 3000:
		await _frames(1)
		frames += 1
	var striking: Entity.Team = Entity.Team.ALLY if side == BattleRequest.Ambush.PARTY \
			else Entity.Team.FOE
	var other: Entity.Team = Entity.Team.FOE if striking == Entity.Team.ALLY \
			else Entity.Team.ALLY
	_expect(struck.get(striking, 0) == battle.formation.line_of(striking).size()
			and struck.get(other, 0) == 0, "%s ambush: every one of them strikes once, free: %s"
			% ["the party's" if striking == Entity.Team.ALLY else "the foes'", struck])
	await _drop(battle)
	pass

# That an autoplayed fight, the party on a brain and the prompts answered, reaches a result, and
# that foes mostly do what they declared.
func _autoplay(battle: Battle) -> void:
	battle.cycle.rush()
	battle.cycle.victory_pause = 0.25
	var said: Dictionary[Entity, Intent] = {}
	var tally: Array[int] = [0, 0, 0]
	battle.cycle.turn_opened.connect(func(unit: Entity) -> void:
			if unit.team == Entity.Team.FOE and unit.declared != null:
				said[unit] = unit.declared)
	battle.runner.began.connect(func(made: Outcome) -> void:
			var actor: Entity = made.order.actor if made.order != null else null
			if actor != null and made.order.action.kind == Action.Kind.DEFIANCE \
					and not made.order.readying:
				tally[2] += 1
			if actor == null or not said.has(actor):
				return
			tally[0] += 1
			if made.order.action == said[actor].deed:
				tally[1] += 1
			said.erase(actor))
	var frames: int = 0
	while not battle.cycle.current_state is PhaseFinish and frames < 30000:
		await _frames(1)
		frames += 1
		if battle.hud.prompt.visible:
			battle.answer(true)
			continue
		if not battle.cycle.current_state is PhasePlayer or battle.runner.busy() \
				or battle.committing():
			continue
		var plan: Outcome = BRUTE.plan(battle.cycle.current, battle)
		if plan == null:
			battle.controller.passed.emit()
		else:
			battle.commit(plan)
	print("autoplay: %d rounds, foes did what they said %d of %d, %d defiances enacted"
			% [battle.cycle.round_number, tally[1], tally[0], tally[2]])
	_expect(battle.cycle.current_state is PhaseFinish, "an autoplayed fight reaches a result")
	_expect(tally[0] > 0 and tally[1] * 2 >= tally[0], "foes mostly do what they declared")
	pass

# -------------------------------------------------------------------------------------------------

# A standalone battle, staged and held still for checks that drive it by hand.
func _stage() -> Battle:
	var battle: Battle = BATTLE.instantiate() as Battle
	get_tree().root.add_child(battle)
	await _frames(2)
	battle.set_process(false)
	battle.cycle.rush()
	return battle

# Frees a battle and waits for it to go.
func _drop(battle: Battle) -> void:
	battle.queue_free()
	await _frames(2)
	pass

# Plays the runner out, with the deed a Defiance held up resumed once it lands.
func _play(battle: Battle) -> void:
	for index: int in range(4):
		battle.runner.resolve_all()
	pass

# Opens a unit's turn, plays out its upkeep, and says whether it may act; the turn stays open.
func _open(battle: Battle, unit: Entity) -> bool:
	var acts: bool = battle.cycle.open_turn(unit)
	battle.runner.resolve_all()
	return acts

# A fresh copy of a roster Character.
func _fresh(id: String) -> Character:
	return Character.template(StringName(id)).copied()

# The unit with that id on the field.
func _find(battle: Battle, id: StringName) -> Entity:
	for unit: Entity in battle.units():
		if unit.character != null and unit.character.id == id:
			return unit
	return null

# The first foe whose name begins so.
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

# Waits a number of physics frames.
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
