extends Node

# The fight itself (GAME.md, Combat): intents declared and held to, Power refilling every turn
# and paying for every Action and Skill, empowered forms paid in Essence, Break, falls that scar
# the attribute of the blow, the Dreamer banished on a fourth, the planner inside a frame, actions
# acted out in melee and at range, and an autoplayed fight reaching a result.

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
const FIRE: Element = preload("res://battle/elements/fire.tres")
const BRUTE: Tactics = preload("res://battle/tactics/brute.tres")
const WORKED_OUT: Dictionary[StringName, String] = {&"aeron": "warrior", &"elinor": "rogue",
		&"idris": "cleric"}
const VOCATION: String = "res://characters/vocations/%s.tres"
const PLAN_BUDGET: float = 12.0
const TURN_FRAMES: int = 30

var _fails: int = 0

# Runs every combat check, each on a fresh standalone battle.
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await _frames(2)
	GameState.save_data = null
	GameState.battle_request = null
	var battle: Battle = await _stage()
	_check_smoke(battle)
	_check_intents(battle)
	_check_planning(battle)
	await _drop(battle)
	battle = await _stage()
	_check_turn_economy(battle)
	_check_empowered(battle)
	await _drop(battle)
	battle = await _stage()
	_check_break(battle)
	_check_falls(battle)
	await _drop(battle)
	battle = await _stage(false)
	await _check_staging(battle)
	await _drop(battle)
	battle = await _stage(false)
	battle.set_process(true)
	await _autoplay(battle)
	await _drop(battle)
	print("COMBAT done fails=%d" % _fails)
	get_tree().quit()
	pass

# -------------------------------------------------------------------------------------------------

# That every Nightmare has the night's smoke rising off it, in the shared material, fading with
# its body and standing from its feet; and that no Character or summoned creature has any.
func _check_smoke(battle: Battle) -> void:
	var smoked: int = 0
	var clear: bool = true
	for one: Entity in battle.units():
		var body: Avatar = one.view.body
		var has: bool = body.smoke != null and body.smoke.material_override == Avatar.SMOKE \
				and body.smoke.get_parent() == body
		if one.nightmare != null:
			smoked += 1 if has and (body.smoke.mesh as QuadMesh).center_offset.y > 0.0 else 0
		else:
			clear = clear and body.smoke == null
	_expect(smoked == battle.side(Entity.Team.FOE).size() and smoked > 0 and clear,
			"every Nightmare has the night's smoke rising off it and no ally has any: %d" % smoked)
	pass

# That every foe says what its whole next turn will be when a round opens, a line over it for every
# action within its Power, and as an alert on the card of whoever any of them names; that declaring
# changes nothing on the field; the party declaring nothing; and the foe holding to it, step by
# step, when its turn comes.
func _check_intents(battle: Battle) -> void:
	var before: String = _field(battle)
	battle.cycle.open_round()
	_expect(_field(battle) == before, "declaring whole turns plays them out and puts the field "
			+ "back: nothing on it changed")
	var declared: int = 0
	var longest: int = 0
	for unit: Entity in battle.units():
		if unit.team == Entity.Team.ALLY:
			_expect(unit.declared.is_empty(), "%s, of the party, declares nothing" % unit.title())
			continue
		if unit.declared.is_empty():
			continue
		declared += 1
		longest = maxi(longest, unit.declared.size())
		var power: int = 0
		for step: Intent in unit.declared:
			power += step.outcome.cost
		var shown: PackedStringArray = unit.view.intent.text.split("\n")
		var taken: int = 0
		for line: String in shown:
			taken += int(line.get_slice("×", 1)) if line.contains("×") else 1
		_expect(taken == unit.declared.size()
				and shown[0].begins_with(unit.declared[0].order().listed().display_name)
				and power <= unit.vitals().power + unit.carry(),
				"%s declares %d actions within its %d Power, a line each (the same twice, ×2): %s"
				% [unit.title(), unit.declared.size(), unit.vitals().power, " | ".join(shown)])
	_expect(declared == battle.side(Entity.Team.FOE).size() and longest >= 2,
			"every foe declares, and a turn holds more than one action: %d at most" % longest)
	var husk: Entity = _foe(battle, "Husk")
	var aim: Intent = husk.declared[0]
	var card: PanelContainer = battle.hud.cards.card_of(aim.target) if aim.target != null \
			else null
	var alert: Label = card.find_child("Alert", true, false) as Label if card != null else null
	_expect(aim.target != null and aim.target.threats.has(husk) and alert != null
			and alert.visible and alert.text.contains(husk.title())
			and alert.tooltip_text.contains("Targeted by") and alert.get_parent().get_child(0)
			== card.find_child("Called", true, false),
			"the card of whoever it names carries a band beside their name, naming it")
	var held: Outcome = husk.tactics().plan(husk, battle)
	_expect(held != null and held.order.listed() == aim.order().listed()
			and held.order.target == aim.target,
			"the Husk holds to the first action it declared")
	_expect(not husk.view.intent.text.contains("("), "how hard it lands is hidden without Foresight")
	var seer: Character = _fresh("belanor")
	var mage: Entity = _find(battle, &"dreamer")
	mage.character.archetypes.append(seer.archetype())
	mage.rebuild()
	battle.show_intents()
	_expect(husk.view.intent.text.contains("("), "an Oracle's Foresight shows it: %s"
			% husk.view.intent.text)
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

# That Power refills at the top of every turn and pays for every action, so a turn holds several
# until it runs out, while Essence does not come back; and that an action the actor cannot pay for
# offers nothing.
func _check_turn_economy(battle: Battle) -> void:
	var aeron: Entity = _find(battle, &"aeron")
	var husk: Entity = _foe(battle, "Husk")
	_open(battle, aeron)
	var whole: int = aeron.vitals().power
	_expect(aeron.power == whole and whole == 5, "Aeron starts his turn with his whole Power: %d"
			% aeron.power)
	var attack: Action = _action(aeron, "Cleave")
	var taken: int = 0
	while not attack.orders(aeron, battle).is_empty() and taken < 9:
		battle.commit(attack.outcome(Order.on(aeron, attack, husk), battle))
		battle.runner.resolve_all()
		taken += 1
		if not husk.alive():
			break
	_expect(taken == whole and aeron.power == 0, "Cleave costs 1 Power, so a turn holds %d "
			% whole + "of them: %d, %d Power left" % [taken, aeron.power])
	_expect(attack.orders(aeron, battle).is_empty(), "and with none left it offers nothing")
	aeron.essence = 1
	battle.cycle.close_turn()
	_open(battle, aeron)
	_expect(aeron.power == whole and aeron.essence == 1,
			"the next turn refills the Power, never the Essence: %d, %d" % [aeron.power,
			aeron.essence])
	aeron.essence = aeron.vitals().essence
	husk.life = husk.vitals().life
	battle.cycle.close_turn()
	pass

# That an Action's empowered form costs its Essence on top of the Power and does what it says
# instead: Aeron's Toriad, empowered, gives him Ether 2 besides; and that it is not offered
# without the Essence to pay for it.
func _check_empowered(battle: Battle) -> void:
	var aeron: Entity = _find(battle, &"aeron")
	var wraith: Entity = _foe(battle, "Wraith")
	_open(battle, aeron)
	var toriad: Action = _action(aeron, "Toriad")
	var plain: Order = toriad.orders(aeron, battle, false).filter(func(one: Order) -> bool:
			return one.target == wraith)[0]
	var strong: Array[Order] = toriad.orders(aeron, battle, true)
	var boosted: Order = null
	for one: Order in strong:
		if one.target == wraith:
			boosted = one
	_expect(boosted != null and boosted.empowered() and boosted.listed() == toriad
			and boosted.essence == toriad.empower_cost,
			"Toriad has an empowered form, costing %d Essence" % toriad.empower_cost)
	var weak: Outcome = toriad.outcome(plain, battle)
	var full: Outcome = boosted.action.outcome(boosted, battle)
	var warded: bool = false
	for charm: ConditionChange in full.effects:
		warded = warded or (charm.unit == aeron and charm.level == 2
				and charm.condition.display_name == "Ether")
	_expect(weak.doses.size() == 1 and weak.doses[0].amount == 1 and warded
			and weak.effects.size() < full.effects.size() and full.essence == 1
			and full.cost == toriad.cost, "empowered, it gives Aeron Ether 2 besides, "
			+ "for %d Power and %d Essence" % [full.cost, full.essence])
	var essence: int = aeron.essence
	battle.commit(full)
	battle.runner.resolve_all()
	var ether: int = 0
	for worn: Condition in aeron.worn():
		ether = maxi(ether, aeron.level_of(worn) if worn.display_name == "Ether" else 0)
	_expect(aeron.essence == essence - 1 and wraith.stack(&"air") == 1 and ether == 2,
			"and the Essence is spent: %d left, %d Air laid, Ether %d" % [aeron.essence,
			wraith.stack(&"air"), ether])
	for worn: Condition in aeron.worn():
		aeron.lift(worn)
	for worn: Condition in wraith.worn():
		wraith.lift(worn)
	aeron.essence = 0
	_expect(toriad.orders(aeron, battle, true).is_empty(),
			"with no Essence left, the empowered form is not offered")
	aeron.essence = aeron.vitals().essence
	wraith.stacks.clear()
	wraith.life = wraith.vitals().life
	battle.cycle.close_turn()
	pass

# That poise worn to nothing Breaks a Nightmare: a stack of what it is weak to wears a point, a
# burst of it as many as the stacks burst; Broken, it loses its next turn and takes half again,
# then its poise comes back and it acts first the round after.
func _check_break(battle: Battle) -> void:
	var husk: Entity = _foe(battle, "Husk")
	var aeron: Entity = _find(battle, &"aeron")
	_expect(husk.poise == 2 and husk.heavy() == 12, "a Husk has 2 poise, worn by a 12 blow")
	var burn: Outcome = Outcome.natural()
	burn.doses.append(ElementChange.of(husk, &"fire", 1))
	battle.runner.react(burn)
	battle.runner.resolve_all()
	_expect(husk.poise == 1, "a stack of what it is weak to wears one: %d" % husk.poise)
	var other: Entity = battle.side(Entity.Team.FOE).filter(func(one: Entity) -> bool:
			return one != husk and one.title().begins_with("Husk"))[0]
	other.poise = 5
	other.stacks[&"fire"] = 3
	var blast: Outcome = Outcome.natural()
	var spent: ElementChange = ElementChange.of(other, &"fire", -3)
	spent.burst = 4
	blast.doses.append(spent)
	battle.runner.react(blast)
	battle.runner.resolve_all()
	_expect(other.poise == 1 and other.stack(&"fire") == 0,
			"bursting four of it wears four: %d left" % other.poise)
	other.poise = other.poise_most()
	var heavy: Outcome = Outcome.natural()
	heavy.blows.append(Hit.upon(husk, aeron, 12))
	battle.runner.react(heavy)
	battle.runner.resolve_all()
	var broken: Condition = Entity.broken_mark()
	_expect(husk.poise == 0 and husk.wears(broken), "a heavy blow wears the last: Broken")
	_expect(is_equal_approx(husk.frailty(), 1.5), "taking half again the damage")
	_expect(not _open(battle, husk), "it loses its turn")
	_expect(husk.poise == 2 and husk.rallied, "then its poise is whole again")
	var order: Array[Entity] = TurnCycle.ordered(battle.units())
	_expect(order[0] == husk, "and it acts first the round after")
	husk.stacks.clear()
	husk.rallied = false
	pass

# That a fall scars the attribute of the blow that caused it, a companion's fourth costs them on
# Twilight, and the Dreamer's fourth sends them home.
func _check_falls(battle: Battle) -> void:
	var elinor: Entity = _find(battle, &"elinor")
	var husk: Entity = _foe(battle, "Husk")
	var fall: Outcome = Outcome.natural()
	fall.blows.append(Hit.upon(elinor, husk, 999, Attributes.Kind.DEXTERITY))
	battle.runner.react(fall)
	battle.runner.resolve_all()
	_expect(not elinor.alive() and elinor.down, "Elinor falls unconscious")
	_expect(elinor.fell_to == Attributes.Kind.DEXTERITY, "to a blow driven by Dexterity")
	var tale: BattleResult = BattleResult.of(battle, false)
	_expect(tale.fell.get(elinor.character, -1) == Attributes.Kind.DEXTERITY,
			"the result carries what she fell to")
	var run: SaveData = SaveData.new()
	run.roster.append(elinor.character)
	var ask: BattleRequest = BattleRequest.against(load("res://world/library/husks.tres")
			as Encounter, &"probe", 1)
	run.apply_result(tale, ask)
	_expect(elinor.character.scars.size() == 1
			and elinor.character.scars[0].attribute == Attributes.Kind.DEXTERITY,
			"a fall leaves a scar: -1 Dexterity")
	_expect(tale.scars.size() == 1, "and the result says so: %s" % tale.scars)
	for index: int in range(3):
		elinor.character.take_scar(Scar.taken("Probe", Attributes.Kind.STRENGTH))
	var fourth: BattleResult = BattleResult.new()
	fourth.fell[elinor.character] = Attributes.Kind.STRENGTH
	run.apply_result(fourth, ask)
	_expect(not run.roster.has(elinor.character) and fourth.lost_forever.size() == 1,
			"a fourth fall on Twilight costs a companion for good")
	var mage: Entity = _find(battle, &"dreamer")
	for index: int in range(3):
		mage.character.take_scar(Scar.taken("Probe", Attributes.Kind.PSYCHE))
	var near: Outcome = Outcome.natural()
	near.blows.append(Hit.upon(mage, husk, 999))
	battle.runner.react(near)
	battle.runner.resolve_all()
	_expect(mage.life == 1 and not battle.banished,
			"a blow that would put the Dreamer down leaves them at 1 Life, once (Lucid)")
	var last: Outcome = Outcome.natural()
	last.blows.append(Hit.upon(mage, husk, 999))
	battle.runner.react(last)
	battle.runner.resolve_all()
	_expect(battle.banished and battle.verdict() == 0,
			"the Dreamer's fourth fall ends the battle and sends them home")
	pass

# That an autoplayed fight, the party on a brain from its second round (so the foes act before a
# full party can sweep them), reaches a result, and that foes mostly do what they declared.
func _autoplay(battle: Battle) -> void:
	battle.cycle.rush()
	battle.cycle.victory_pause = 0.25
	var said: Dictionary[Entity, Array] = {}
	var tally: Array[int] = [0, 0, 0, 0]
	battle.cycle.turn_opened.connect(func(unit: Entity) -> void:
			if unit.team == Entity.Team.FOE and not unit.declared.is_empty():
				said[unit] = unit.declared.duplicate())
	battle.runner.began.connect(func(made: Outcome) -> void:
			var actor: Entity = made.order.actor if made.order != null else null
			if actor != null and made.order.empowered():
				tally[2] += 1
			if actor == null or not said.has(actor) or said[actor].is_empty():
				return
			tally[0] += 1
			var step: Intent = said[actor].pop_front() as Intent
			if made.order.listed() == step.order().listed():
				tally[1] += 1)
	battle.runner.dosed.connect(func(dose: ElementChange) -> void:
			tally[3] += 1 if dose.burst > 0 else 0)
	var frames: int = 0
	while not battle.cycle.current_state is PhaseFinish and frames < 30000:
		await _frames(1)
		frames += 1
		if not battle.cycle.current_state is PhasePlayer or battle.runner.busy():
			continue
		var plan: Outcome = BRUTE.plan(battle.cycle.current, battle) \
				if battle.cycle.round_number > 1 else null
		if plan == null:
			battle.controller.passed.emit()
		else:
			battle.commit(plan)
	print("autoplay: %d rounds, foes did the actions they said %d of %d, %d empowered, %d bursts"
			% [battle.cycle.round_number, tally[1], tally[0], tally[2], tally[3]])
	_expect(battle.cycle.current_state is PhaseFinish, "an autoplayed fight reaches a result")
	_expect(tally[0] > 0 and tally[1] * 2 >= tally[0], "foes mostly do what they declared")
	pass

# -------------------------------------------------------------------------------------------------

# Every unit's pools, stacks and Conditions, as a line, to tell whether anything changed.
func _field(battle: Battle) -> String:
	var bits: PackedStringArray = []
	for unit: Entity in battle.units():
		bits.append("%s %d %d %d %d %s %d" % [unit.name, unit.life, unit.power, unit.essence,
				unit.poise, unit.stacks, unit.worn().size()])
	return "|".join(bits)

# The battle scene's own party with the classes the sums here were worked out on (Aeron a
# Warrior, Elinor a Rogue, Idris a Cleric), so the rules are what is checked and not the roster,
# whose classes Roberto is changing (Idris is a Rogue and a Bard now).
func _as_worked_out(party: Array[Character]) -> Array[Character]:
	var found: Array[Character] = []
	for one: Character in party:
		var copy: Character = one.copied()
		if WORKED_OUT.has(copy.id):
			copy.vocation = load(VOCATION % WORKED_OUT[copy.id]) as Vocation
		found.append(copy)
	return found

# A standalone battle, staged and held still for checks that drive it by hand, its riders on
# foot unless told otherwise, so the checks of the rules themselves read plain numbers.
func _stage(afoot: bool = true) -> Battle:
	var battle: Battle = BATTLE.instantiate() as Battle
	battle.allies = _as_worked_out(battle.allies)
	get_tree().root.add_child(battle)
	await _frames(2)
	battle.set_process(false)
	battle.cycle.rush()
	battle.formation.arrange()
	battle.face_all()
	for unit: Entity in battle.units():
		if afoot:
			unit.mounted = false
			unit.mount_life = 0
	return battle

# That an action is acted out as it is delivered, with the outcome landing where the acting says:
# in melee the actor runs up to the target with the camera right behind, the blow lands beside
# it and stops time a breath, and they jump back to where they stood, never turning their back;
# at range they stay where they are and a bolt flies to the target, the camera after it, the
# blow landing as it arrives.
func _check_staging(battle: Battle) -> void:
	battle.runner.instant = false
	var aeron: Entity = _find(battle, &"aeron")
	var husk: Entity = _foe(battle, "Husk")
	aeron.power = 9
	var home: Vector3 = aeron.global_position
	var strike: Action = _action(aeron, "Cleave")
	var charges: Array[Entity] = []
	battle.runner.charged.connect(func(actor: Entity, _at: Vector3) -> void: charges.append(actor))
	var life: int = husk.life
	battle.commit(strike.outcome(Order.on(aeron, strike, husk), battle))
	var nearest: float = INF
	var landed_at: float = -1.0
	var chased: bool = false
	var frames: int = 0
	var stopped: bool = false
	var back_frames: int = 0
	var highest: float = 0.0
	var least_facing: float = 1.0
	var space: World3D = battle.get_world_3d()
	while battle.runner.busy() and frames < 900:
		await _frames(1)
		frames += 1
		var gap: float = Walker.flat(aeron.global_position - husk.global_position).length()
		nearest = minf(nearest, gap)
		chased = chased or battle.camera.chasing()
		stopped = stopped or Engine.time_scale < 1.0
		if landed_at < 0.0 and husk.life < life:
			landed_at = gap
		if aeron.view.body.motion == Avatar.Motion.AIR:
			back_frames += 1
			highest = maxf(highest, aeron.global_position.y
					- GroundRay.point_below(space, aeron.global_position).y)
			least_facing = minf(least_facing, Walker.flat(-aeron.global_basis.z).normalized().dot(
					Walker.flat(husk.global_position - aeron.global_position).normalized()))
	_expect(strike.delivered() == Action.Delivery.MELEE and charges.size() == 1
			and charges[0] == aeron and nearest < 2.5
			and landed_at >= 0.0 and landed_at < 2.5, "a melee Skill runs Aeron up to the Husk "
			+ "and lands beside it: %.1f m off at the blow" % landed_at)
	_expect(chased and not battle.camera.chasing(), "the camera right behind him as he runs")
	_expect(stopped and is_equal_approx(Engine.time_scale, 1.0),
			"the blow stops time for a breath, and lets it run again")
	_expect(back_frames > 4 and back_frames < 40 and highest > 0.3 and least_facing > 0.7,
			"and he jumps back, quickly and still facing the Husk: %d frames, %.1f m up, %.2f"
			% [back_frames, highest, least_facing])
	await _frames(TURN_FRAMES)
	var facing: Vector3 = Walker.flat(-aeron.global_basis.z).normalized()
	var foes: Vector3 = Walker.flat(battle.enemy_middle(aeron) - aeron.global_position).normalized()
	_expect(Walker.flat(aeron.global_position - home).length() < 0.05 and facing.dot(foes) > 0.9
			and aeron.view.body.motion == Avatar.Motion.GROUND,
			"landing where he stood, facing the enemies and on his feet, in %d frames" % frames)
	var wanderer: Entity = battle.side(Entity.Team.ALLY)[0]
	var wraith: Entity = _foe(battle, "Wraith")
	wanderer.power = 9
	var seat: Vector3 = wanderer.global_position
	var bolt: Action = _action(wanderer, "Amplify")
	var shots: Array[Projectile] = []
	battle.runner.loosed.connect(
			func(shot: Projectile, _by: Entity, _alone: bool) -> void: shots.append(shot))
	life = wraith.life
	battle.commit(bolt.outcome(Order.on(wanderer, bolt, wraith), battle))
	var strayed: float = 0.0
	var early: bool = false
	var arrived: float = -1.0
	chased = false
	frames = 0
	while battle.runner.busy() and frames < 900:
		await _frames(1)
		frames += 1
		strayed = maxf(strayed, Walker.flat(wanderer.global_position - seat).length())
		var flying: Projectile = shots[0] if not shots.is_empty() and is_instance_valid(shots[0]) \
				else null
		chased = chased or (flying != null and battle.camera.chasing())
		if flying != null and wraith.life < life and arrived < 0.0:
			arrived = flying.progress()
		early = early or (shots.is_empty() and wraith.life < life)
	_expect(bolt.delivered() == Action.Delivery.RANGED and shots.size() == 1 and strayed < 0.05
			and not early and arrived > 0.9, "a ranged Skill keeps the Hero where they stand "
			+ "and looses a bolt, the blow landing as it arrives: %.2f of the way" % arrived)
	_expect(chased, "the camera following the bolt once it is loosed")
	var elinor: Entity = _find(battle, &"elinor")
	elinor.power = 9
	var arogl: Action = _action(elinor, "Arogl")
	battle.commit(arogl.outcome(Order.on(elinor, arogl, husk), battle))
	frames = 0
	while battle.runner.busy() and frames < 900:
		await _frames(1)
		frames += 1
	shots.clear()
	var answers: Array[Hit] = []
	var heard: Callable = func(blow: Hit) -> void:
			if blow.reflex and blow.source == elinor and not blow.fanged:
				answers.append(blow)
	battle.runner.struck.connect(heard)
	var helfa: Action = _action(elinor, "Helfa")
	husk.life = husk.vitals().life
	battle.commit(helfa.outcome(Order.on(elinor, helfa, husk), battle))
	var swings: int = 0
	var was: float = INF
	frames = 0
	while battle.runner.busy() and frames < 900:
		await _frames(1)
		frames += 1
		var player: AnimationPlayer = elinor.view.body._player
		var striking: bool = String(player.current_animation).ends_with(
				String(Avatar.CLIPS[&"strike"]))
		var at: float = player.current_animation_position if striking else INF
		if striking and at < was:
			swings += 1
		was = at
	battle.runner.struck.disconnect(heard)
	_expect(answers.size() == 1 and shots.is_empty() and swings >= 2,
			"striking the enemy she marked in melee, Elinor answers with a second swing where "
			+ "she stands, no bolt from her empty place: %d answers, %d bolts, %d swings"
			% [answers.size(), shots.size(), swings])
	pass

# Frees a battle and waits for it to go.
func _drop(battle: Battle) -> void:
	battle.queue_free()
	await _frames(2)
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

# One unit's action by display name.
func _action(unit: Entity, called: String) -> Action:
	for action: Action in unit.all_actions():
		if action.display_name == called:
			return action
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
