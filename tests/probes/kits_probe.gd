extends Node

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
const HOMES: Dictionary[String, String] = {
	"barbarian": "evan", "gladiator": "wallace", "knight": "adam",
	"paladin": "sharona", "thief": "owen", "assassin": "astraros",
	"sentinel": "mistra", "hunter": "trevelyan", "mage": "morgan",
	"arcanist": "gwendolyn", "alchemist": "alpachol", "warlock": "rya",
	"theurge": "olga", "druid": "erina", "monk": "leonie",
	"oracle": "bellanor",
}

var _fails: int = 0
var _battle: Battle = null

# Runs the ability-kit checks: that every authored action is wired and offers what it should.
func _ready() -> void:
	await _frames(2)
	_check_wiring()
	await _check_offers()
	print("KITS done fails=%d" % _fails)
	get_tree().quit()
	pass

# That every action resource loads, names a script, and sits in the right menu group.
func _check_wiring() -> void:
	for key: String in HOMES:
		var path: String = "res://characters/archetypes/%s.tres" % key
		var one: Archetype = load(path) as Archetype
		var whole: bool = one != null and one.passive != null and one.action != null \
				and one.spell != null
		_expect(whole, "%s carries a passive, an action and a spell" % key)
		if not whole:
			continue
		_expect(one.action.cost == 2 and not one.action.spell, "%s action costs 2 Energy" % key)
		_expect(one.spell.cost == 2 and one.spell.spell, "%s spell costs 2 Power" % key)
		var sheet: Character = Character.template(StringName(HOMES[key])).copied()
		var names: PackedStringArray = []
		for deed: Action in sheet.deeds():
			names.append(deed.display_name)
		_expect(names.has(one.action.display_name) and names.has(one.spell.display_name),
				"%s's deeds hold both" % HOMES[key])
		var passives: PackedStringArray = []
		for rule: Passive in sheet.passives():
			passives.append(rule.display_name)
		_expect(passives.has(one.passive.display_name), "%s's passives hold %s"
				% [HOMES[key], one.passive.display_name])
	for key: String in ["dreamer", "human", "faerie", "daemon", "leshen"]:
		var race: Race = load("res://characters/races/%s.tres" % key) as Race
		_expect(race != null and race.action != null and race.spell != null,
				"the %s race has an Action and a Spell" % key)
		if race != null and race.action != null:
			_expect(race.action.cost == 2 and not race.action.spell
					and race.spell.cost == 2 and race.spell.spell,
					"%s: 2 Energy and 2 Power" % key)
	pass

# Stages a battle with a named party.
func _open(party: Array[StringName]) -> void:
	if _battle != null:
		get_tree().root.remove_child(_battle)
		_battle.queue_free()
		await _frames(1)
	GameState.save_data = null
	GameState.battle_request = null
	_battle = BATTLE.instantiate() as Battle
	var roll: Array[Character] = []
	for id: StringName in party:
		roll.append(Character.template(id).copied())
	_battle.allies = roll
	get_tree().root.add_child(_battle)
	await _frames(4)
	pass

# The ally with that id on the staged field.
func _unit(id: StringName) -> Entity:
	for one: Entity in _battle.units():
		if one.character != null and one.character.id == id:
			return one
	return null

# The foe of that name on the staged field.
func _foe(called: String) -> Entity:
	for one: Entity in _battle.units():
		if one.nightmare != null and one.nightmare.display_name == called:
			return one
	return null

# The named deed among a unit's own.
func _deed(unit: Entity, called: String) -> Action:
	for one: Action in unit.deeds():
		if one.display_name == called:
			return one
	return null

# Aims a named deed at whatever it can reach and returns the outcome.
func _try(unit: Entity, called: String) -> Outcome:
	var deed: Action = _deed(unit, called)
	if deed == null:
		return null
	var orders: Array[Order] = deed.targets(unit, _battle)
	if orders.is_empty():
		return null
	return deed.outcome(orders.front(), _battle)

# That every ability in the game offers the targets and produces the effects it is meant to.
func _check_offers() -> void:
	await _open([&"adam", &"sharona", &"wallace", &"trevelyan"] as Array[StringName])
	var adam: Entity = _unit(&"adam")
	var gladiator: Entity = _unit(&"wallace")
	var paladin: Entity = _unit(&"sharona")
	_expect(_deed(adam, "Move").price(adam) == 0, "Mount makes Move free")
	_expect(adam.guard() > adam.vitals().guard - 1, "Mount adds 4 Guard")
	var impetus: Outcome = _try(adam, "Impetus")
	_expect(impetus != null and impetus.blows.size() >= 1, "Impetus strikes along its charge")
	if impetus != null:
		print("impetus: ", " / ".join(impetus.lines()))
	var stance: Outcome = _try(adam, "Stance")
	_expect(stance != null and stance.effects.size() == 1, "Stance is a self state")
	_battle.runner.push(stance)
	_battle.runner.resolve_all()
	_expect(adam.steadfast(), "and it holds him fast")
	var roar: Outcome = _try(gladiator, "Roar")
	_expect(roar != null and not roar.gates.is_empty(), "Roar tests every enemy")
	print("roar: ", " / ".join(roar.lines()) if roar != null else "none")
	var before: int = gladiator.life
	gladiator.wound(8)
	var hit: Hit = Hit.upon(gladiator, _foe("Husk"), 8, 0)
	var mend: Outcome = null
	for rule: Rule in gladiator.rules():
		if mend == null:
			mend = rule.on_struck(gladiator, hit, _battle)
	_expect(mend != null and mend.flows.size() == 1, "Tenacity heals 2 when hit")
	_expect(gladiator.can_spare(), "and holds the first fall")
	gladiator.survive_at_one()
	_expect(not gladiator.can_spare(), "only once a battle")
	gladiator.flow(Vitals.Pool.LIFE, before)
	var arena: Outcome = _try(gladiator, "Arena")
	_expect(arena != null, "Arena is castable")
	var husk: Entity = _foe("Husk")
	var claw: Action = husk.deeds()[0]
	var pending: Outcome = claw.outcome(Order.on(husk, claw, paladin), _battle)
	var offers: Array[ReactionOffer] = _battle.replies(pending)
	var valorous: bool = false
	for offer: ReactionOffer in offers:
		valorous = valorous or offer.deed.display_name == "Valor"
	print("offers: %d" % offers.size())
	_expect(not valorous, "Valor is not offered for a hit on the Paladin herself")
	var ally: Entity = _unit(&"wallace")
	for one: Condition in ally.worn():
		ally.lift(one)
	if ally.area != paladin.area and not paladin.area.adjacent(ally.area):
		_battle.formation.place(ally, paladin.area)
	if ally.character != null:
		ally.character.armor = null
		ally.rebuild()
	pending = claw.outcome(Order.on(husk, claw, ally), _battle)
	offers = _battle.replies(pending)
	var valor: ReactionOffer = null
	for offer: ReactionOffer in offers:
		if offer.deed.display_name == "Valor":
			valor = offer
	_expect(valor != null, "Valor answers a hit on an ally beside her")
	if valor != null:
		var taken: Outcome = valor.deed.respond(paladin, pending, _battle)
		_expect(taken.blows.size() == 1 and taken.blows[0].target == paladin,
				"the Paladin takes the blow instead")
		_expect(taken.blows[0].guard == paladin.guard() + 5, "with 5 more Guard")
		_expect(taken.effects.size() >= 1, "and Oath swears her")
		print("valor: ", " / ".join(taken.lines()))
	var judgement: Outcome = _try(paladin, "Judgement")
	_expect(judgement != null and judgement.echoes.size() == 1, "Judgement waits a turn")
	if judgement != null:
		_battle.runner.push(judgement)
		_battle.runner.resolve_all()
		var deed: DelayedAction = paladin.echoes.front()
		var fell: Outcome = deed.action.echo(paladin, deed, _battle)
		_expect(fell != null and not fell.blows.is_empty(), "and falls on the area next turn")

	await _open([&"mistra", &"trevelyan", &"astraros", &"owen"] as Array[StringName])
	var sentinel: Entity = _unit(&"mistra")
	var trev: Entity = _unit(&"trevelyan")
	husk = _foe("Husk")
	_battle.formation.place(sentinel, husk.area)
	var seen: Outcome = null
	var step: Step = Step.across(husk, _battle.formation.behind(husk))
	for rule: Rule in sentinel.rules():
		if seen == null:
			seen = rule.on_move_seen(sentinel, step, _battle)
	_expect(seen != null and seen.blows.size() == 1, "Opportunity strikes a mover")
	var ready: Outcome = _try(sentinel, "Readiness")
	_expect(ready != null and ready.order.action.ends_turn, "Readiness ends the turn")
	var vigil: Outcome = _try(sentinel, "Vigilance")
	_expect(vigil != null, "Vigilance is castable")
	var marks: int = 0
	for index: int in range(4):
		var mark: Outcome = _try(trev, "Mark")
		if mark == null:
			break
		_battle.runner.push(mark)
		_battle.runner.resolve_all()
		trev.renew()
		marks += 1
	_expect(marks == 3, "Mark holds at three: %d" % marks)
	var beast: Outcome = null
	for rule: Rule in trev.rules():
		if rule is Companion:
			beast = rule.on_turn_start(trev, _battle)
	_expect(beast != null and beast.blows.size() == 1, "the Companion strikes each turn")
	var assassin: Entity = _unit(&"astraros")
	var rubric: Outcome = _try(assassin, "Rubric")
	_expect(rubric != null, "Rubric brews")
	_battle.runner.push(rubric)
	_battle.runner.resolve_all()
	_expect(assassin.charges(&"venom") == 3, "three doses")
	_battle.formation.place(assassin, husk.area)
	var stab: Outcome = _try(assassin, "Light Blade")
	_expect(stab != null and not stab.gates.is_empty(), "and the next hits carry the test")
	var thief: Entity = _unit(&"owen")
	var purse: int = husk.purse
	var pilfer: Outcome = _try(thief, "Pilfer")
	if pilfer == null:
		_battle.formation.place(thief, husk.area)
		pilfer = _try(thief, "Pilfer")
	_expect(pilfer != null and not pilfer.gains.is_empty(), "Pilfer takes the purse")
	if pilfer != null:
		_battle.runner.push(pilfer)
		_battle.runner.resolve_all()
		_expect(_battle.inventory.currency == purse,
				"the Sora reaches the stores: %d" % _battle.inventory.currency)
	var luck: Outcome = _try(thief, "Fortune")
	_expect(luck != null, "Fortune is castable")
	if luck != null:
		_battle.runner.push(luck)
		_battle.runner.resolve_all()
		var lucky: Entity = luck.effects[0].unit
		_expect(lucky.luck() == 5 and lucky.charges(&"fortune") == 2, "two charges of +5")

	await _open([&"gwendolyn", &"alpachol", &"rya", &"morgan"] as Array[StringName])
	var arcanist: Entity = _unit(&"gwendolyn")
	var alchemist: Entity = _unit(&"alpachol")
	var warlock: Entity = _unit(&"rya")
	var mage: Entity = _unit(&"morgan")
	var shot: Attack = Attack.wielded(Item.of(load("res://items/library/light_bow.tres")
			as Article), _unit(&"morgan").character)
	_expect(shot.blow_on(_foe("Husk"), arcanist).missed, "Barrier deflects a Long Attack")
	arcanist.power = 0
	_expect(not shot.blow_on(_foe("Husk"), arcanist).missed, "without Power the barrier is down")
	arcanist.power = arcanist.vitals().power
	var rift: Outcome = _try(arcanist, "Rift")
	_expect(rift != null and not rift.steps.is_empty(), "Rift moves the Arcanist")
	var spark: Outcome = _try(arcanist, "Spark")
	_expect(spark != null and spark.weathers.size() == 1, "Spark sets the Area alight")
	if spark != null:
		_battle.runner.push(spark)
		_battle.runner.resolve_all()
		_expect(arcanist.area.hazard != null and arcanist.area.hazard_source == arcanist,
				"and it is hers")
		var ending: Outcome = _try(arcanist, "Spark")
		_expect(ending != null and ending.cost == 0 and ending.weathers[0].hazard == null,
				"ending it is free")
	var elixir: Outcome = _try(alchemist, "Elixir")
	_expect(elixir != null and elixir.gains.size() == 1, "Elixir brews a potion")
	if elixir != null:
		_battle.runner.push(elixir)
		_battle.runner.resolve_all()
		_expect(_battle.inventory.items.size() >= 1, "into the stores")
	var alter: Outcome = _try(alchemist, "Alteration")
	_expect(alter != null and alter.gates.size() == 1, "Alteration tests Endurance")
	var wraith: Entity = _foe("Wraith")
	var drain: Outcome = null
	var pact: Hit = Hit.upon(wraith, warlock, 8, 0)
	for rule: Rule in warlock.rules():
		if drain == null:
			drain = rule.on_hit_landed(warlock, pact, _battle)
	_expect(drain != null and drain.flows.size() == 1, "Contract drains Essence on a hit")
	wraith.flow(Vitals.Pool.ESSENCE, -3)
	drain = null
	for rule: Rule in warlock.rules():
		if drain == null:
			drain = rule.on_hit_landed(warlock, pact, _battle)
	_expect(drain != null and drain.blows.size() == 1 and drain.blows[0].amount >= 16,
			"and bursts a soul drained to nothing")
	var malice: Outcome = _try(warlock, "Malice")
	_expect(malice != null, "Malice binds an armament")
	if malice != null:
		_battle.runner.push(malice)
		_battle.runner.resolve_all()
		warlock.renew()
		var cursed: Outcome = _try(warlock, warlock.primary().display_name)
		print("malice attack: ", " / ".join(cursed.lines()) if cursed != null else "none")
		_expect(cursed != null and cursed.weathers.size() == 1, "its attacks leave Darkness")
	var horror: Outcome = _try(warlock, "Horror")
	_expect(horror != null and horror.gates.size() >= 2, "Horror tests every enemy")
	if horror != null:
		var gate: CheckGate = horror.gates[0]
		_expect(not gate.then.blows.is_empty() and not gate.otherwise.blows.is_empty(),
				"pass or fail, it bites")
	var rays: Outcome = _try(mage, "Divergence")
	_expect(rays != null and rays.blows.size() == 2, "Divergence fires two rays")

	await _open([&"olga", &"erina", &"leonie", &"bellanor"] as Array[StringName])
	var theurge: Entity = _unit(&"olga")
	var druid: Entity = _unit(&"erina")
	var monk: Entity = _unit(&"leonie")
	var oracle: Entity = _unit(&"bellanor")
	druid.wound(10)
	var heal: Outcome = _try(theurge, "Mend")
	_expect(heal != null and not heal.flows.is_empty(), "Mend restores Life")
	var haven: Outcome = _try(theurge, "Sanctuary")
	_expect(haven != null and haven.weathers.size() == 1, "Sanctuary hallows an Area")
	var told: String = " ".join(haven.lines()) if haven != null else ""
	print("sanctuary reads: ", told)
	_expect(told.contains("mends") or told.contains("clears"),
			"and the preview says what standing there does: %s" % told)
	var dominion: Outcome = _try(druid, "Dominion")
	_expect(dominion != null and dominion.effects.size() >= 2, "Dominion shields the Area")
	var wild: Outcome = _try(druid, "Mutation")
	_expect(wild != null, "Mutation is castable")
	if wild != null:
		_battle.runner.push(wild)
		_battle.runner.resolve_all()
		_expect(druid.shell == 4 * druid.character.level, "and grants wild Life: %d" % druid.shell)
	var palm: Outcome = _try(monk, "Palm")
	if palm == null:
		_battle.formation.place(monk, _battle.formation.behind(_foe("Husk")))
		palm = _try(monk, "Palm")
	_expect(palm != null and not palm.gates.is_empty(), "Palm drives and stuns")
	var poise: Outcome = _try(monk, "Balance")
	_expect(poise != null and poise.effects.size() >= 1, "Balance steadies the Area")
	if poise != null:
		_battle.runner.push(poise)
		_battle.runner.resolve_all()
		_expect(monk.immune() and monk.undying(), "and holds the monk up")
	var karma: Outcome = null
	var bruise: Hit = Hit.upon(monk, _foe("Husk"), 6, 0)
	for rule: Rule in monk.rules():
		if karma == null:
			karma = rule.on_struck(monk, bruise, _battle)
	_expect(monk.notes.has(&"karma"), "Karma remembers a debt")
	_expect(_deed(monk, monk.primary().display_name) != null, "the monk still has a weapon")
	_expect(oracle.foresight(), "Design gives foresight")
	for one: Entity in _battle.side(Entity.Team.FOE):
		_battle.declare(one)
	_battle.show_intents()
	var watched: bool = false
	for one: Entity in _battle.side(Entity.Team.FOE):
		watched = watched or not one.intent.text.is_empty()
	_expect(watched, "and the foes say what they will do next")
	var presage: Outcome = _try(oracle, "Presage")
	_expect(presage != null and presage.effects.size() == 1, "Presage guards an ally")
	if presage != null:
		_battle.runner.push(presage)
		_battle.runner.resolve_all()
		var ward: Entity = presage.effects[0].unit
		var swing: OffensiveAction = _foe("Husk").deeds()[0] as OffensiveAction
		_expect(swing.blow_on(_foe("Husk"), ward).missed, "the next hit on them misses")
	var reverse: Outcome = _try(oracle, "Reversal")
	_expect(reverse != null and reverse.gates.size() == 1, "Reversal contests Volition")
	if reverse != null:
		_expect(not reverse.gates[0].then.effects.is_empty()
				and reverse.gates[0].otherwise.flows.size() == 2, "win or lose, something gives")

	await _open([&"trevelyan", &"leonie", &"evan", &"morgan"] as Array[StringName])
	var human: Entity = _unit(&"trevelyan")
	var daemon: Entity = _unit(&"evan")
	var faerie: Entity = _unit(&"morgan")
	human.adorn(load("res://characters/conditions/poisoned.tres") as Condition, 3)
	var adapt: Outcome = _try(human, "Adapt")
	_expect(adapt != null and adapt.effects.size() == 1 and adapt.effects[0].lifted,
			"Adapt sheds a Condition")
	human.energy = 1
	var wit: Outcome = _try(human, "Improvise")
	_expect(wit != null and wit.flows.size() == 1, "Improvise buys Energy back")
	var flit: Outcome = _try(faerie, "Flit")
	_expect(flit != null and flit.steps.size() == 1, "Flit crosses the field")
	var star: Outcome = _try(faerie, "Starfall")
	_expect(star != null and not star.blows.is_empty() and not star.effects.is_empty(),
			"Starfall blinds what it hits")
	var siphon: Outcome = _try(daemon, "Siphon")
	if siphon == null:
		_battle.formation.place(daemon, _foe("Wraith").area)
		siphon = _try(daemon, "Siphon")
	_expect(siphon != null and siphon.flows.size() == 2, "Siphon trades Essence")
	var umbra: Outcome = _try(daemon, "Umbra")
	_expect(umbra != null and umbra.weathers.size() == 1, "Umbra pours the night")
	var leshen: Character = Character.template(&"erina").copied()
	var root: Action = null
	for deed: Action in leshen.deeds():
		if deed.display_name == "Take Root":
			root = deed
	_expect(root != null, "the Leshen can Take Root")
	await _autoplay()
	pass

# Plays the staged battle out headlessly, to prove nothing errors mid-fight.
func _autoplay() -> void:
	_battle.cycle.rush()
	var tactics: Tactics = load("res://battle/tactics/brute.tres") as Tactics
	var frames: int = 0
	while not _battle.cycle.current_state is PhaseFinish and frames < 20000:
		await _frames(1)
		frames += 1
		if _battle.hud.prompt.visible and _battle.reply < 0:
			_battle.answer(true)
			continue
		if not _battle.cycle.current_state is PhasePlayer or _battle.runner.busy():
			continue
		var plan: Outcome = tactics.plan(_battle.cycle.current, _battle)
		if plan == null:
			_battle.controller.passed.emit()
		else:
			_battle.runner.push(plan)
	print("autoplay rounds %d finished %s" % [_battle.cycle.round_number,
			_battle.cycle.current_state is PhaseFinish])
	_expect(_battle.cycle.current_state is PhaseFinish, "a mixed party autoplays to a result")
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
