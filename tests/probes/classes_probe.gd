extends Node

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
const POISONED: Condition = preload("res://characters/conditions/poisoned.tres")
const CURSED: Condition = preload("res://characters/conditions/cursed.tres")

var _fails: int = 0
var _battle: Battle = null

# Stages a battle and runs the class, feat and element checks.
func _ready() -> void:
	await _frames(2)
	GameState.save_data = null
	GameState.battle_request = null
	_battle = BATTLE.instantiate() as Battle
	var party: Array[Character] = []
	for id: StringName in [&"evan", &"trevelyan", &"gwendolyn", &"leonie"]:
		party.append(Character.template(id).copied())
	_battle.allies = party
	get_tree().root.add_child(_battle)
	await _frames(4)
	_check_feats()
	_check_elements()
	_check_grace()
	_check_break()
	await _autoplay()
	print("CLASSES done fails=%d" % _fails)
	get_tree().quit()
	pass

# The ally with that id on the staged field.
func _find(id: StringName) -> Entity:
	for unit: Entity in _battle.units():
		if unit.character != null and unit.character.id == id:
			return unit
	return null

# The foe of that name on the staged field.
func _foe(called: String) -> Entity:
	for unit: Entity in _battle.units():
		if unit.nightmare != null and unit.nightmare.display_name == called:
			return unit
	return null

# That each of the Warrior's six feats does what it says.
func _check_feats() -> void:
	var evan: Entity = _find(&"evan")
	var husk: Entity = _foe("Husk")
	var blade: Action = evan.deeds()[0]
	var keys: Array[StringName] = evan.options(blade)
	print("warrior options ", keys)
	_expect(keys.size() == 6 and keys.has(&"repel"), "a Warrior's Attack offers six feats")
	_expect(evan.options(evan.deeds()[1]).is_empty(), "Move offers none")
	var order: Order = Order.on(evan, blade, husk)
	var plain: Outcome = blade.outcome(order, _battle)
	var bolster: Outcome = blade.outcome(order.with_option(&"bolster"), _battle)
	print("bolster preview: ", " / ".join(bolster.lines()))
	_expect(plain.gates.is_empty() and bolster.gates.size() == 1, "a feat adds one contest gate")
	var gate: CheckGate = bolster.gates[0]
	_expect(gate.checks[0].skill == Skills.Kind.INSTINCT and gate.checks[0].against
			== Skills.Kind.REFLEX, "Instinct against Reflex")
	_expect(gate.then.flows.size() == 1 and gate.then.flows[0].amount == -2, "Bolster is +2")
	var repel: Outcome = blade.outcome(order.with_option(&"repel"), _battle)
	_expect(repel.gates[0].then.steps.size() == 1 and repel.gates[0].then.steps[0].forced,
			"Repel drives the target away")
	var block: Outcome = blade.outcome(order.with_option(&"block"), _battle)
	var held: Condition = block.gates[0].then.effects[0].condition
	husk.adorn(held, held.turns)
	var walk: Action = husk.deeds()[1]
	_expect(walk.targets(husk, _battle).is_empty(), "a Blocked husk cannot move")
	husk.lift(held)
	var impair: Outcome = blade.outcome(order.with_option(&"impair"), _battle)
	var trap: Condition = impair.gates[0].then.effects[0].condition
	husk.adorn(trap, trap.turns)
	_expect(husk.deeds()[0].targets(husk, _battle).is_empty(), "an Impaired husk cannot claw")
	husk.lift(trap)
	var dismount: Outcome = blade.outcome(order.with_option(&"dismount"), _battle)
	_expect(dismount.gates.is_empty(), "Dismount does nothing to an unmounted husk")
	var chosen: Outcome = _battle.controller.battle.units()[0].tactics().plan(evan, _battle)
	_expect(chosen != null, "the AI plans with feats available")
	pass

# That each element marks, fields, chains or leeches as authored.
func _check_elements() -> void:
	var gwen: Entity = _find(&"gwendolyn")
	var husk: Entity = _foe("Husk")
	var focus: Action = load("res://actions/library/firebolt.tres") as Action
	var swing: Action = null
	for deed: Action in gwen.deeds():
		if swing == null and deed is Attack:
			swing = deed
	var keys: Array[StringName] = gwen.options(focus)
	_expect(keys.size() == 10, "a Wizard may lend any of ten Elements to a Spell: %d" % keys.size())
	_expect(swing != null and gwen.options(swing).is_empty(),
			"and none at all to a swing of her focus: %d" % gwen.options(swing).size())
	var order: Order = Order.on(gwen, focus, husk)
	var fire: Outcome = focus.outcome(order.with_option(&"fire"), _battle)
	var burning: bool = false
	for charm: ConditionChange in fire.effects:
		burning = burning or charm.condition.display_name == "Burning"
	_expect(burning, "fire sets the target Burning")
	var air: Outcome = focus.outcome(order.with_option(&"air"), _battle)
	_expect(air.steps.size() == 1 and air.steps[0].forced, "air throws it one Area away")
	var blood: Outcome = focus.outcome(order.with_option(&"blood"), _battle)
	_expect(blood.flows.size() == 1 and blood.flows[0].unit == gwen and blood.flows[0].amount > 0,
			"blood leeches a quarter back")
	var bolt: Outcome = focus.outcome(order.with_option(&"bolt"), _battle)
	_expect(bolt.blows.size() == 2 and bolt.blows[1].target != husk, "bolt arcs to the other husk")
	print("bolt preview: ", " / ".join(bolt.lines()))
	pass

# That the grace passive holds its bearer up as it should.
func _check_grace() -> void:
	var leonie: Entity = _find(&"leonie")
	leonie.adorn(POISONED, POISONED.turns)
	_expect(not leonie.wears(POISONED), "a Cleric shrugs off Poison")
	leonie.adorn(CURSED, CURSED.turns)
	_expect(leonie.wears(CURSED), "but not a Curse")
	leonie.lift(CURSED)
	pass

# That a broken mind lands the right condition on each side.
func _check_break() -> void:
	_battle.runner.resolve_all()
	var wraith: Entity = _foe("Wraith")
	var life: int = wraith.life
	var hurt: Outcome = Outcome.natural()
	hurt.flows.append(PoolChange.drain(wraith, Vitals.Pool.ESSENCE, 99))
	_battle.runner.push(hurt)
	_battle.runner.resolve_all()
	_expect(wraith.essence == 0 and wraith.life == life - floori(life / 3.0),
			"a foe out of Essence loses a third of its Life: %d -> %d" % [life, wraith.life])
	_expect(wraith.worn().any(func(one: Condition) -> bool: return one.display_name == "Unnerved"),
			"and is Unnerved")
	pass

# Plays the staged battle out headlessly, to prove nothing errors mid-fight.
func _autoplay() -> void:
	_battle.cycle.rush()
	var tactics: Tactics = load("res://battle/tactics/brute.tres") as Tactics
	var frames: int = 0
	while not _battle.cycle.current_state is PhaseFinish and frames < 30000:
		await _frames(1)
		frames += 1
		if not _battle.cycle.current_state is PhasePlayer or _battle.runner.busy():
			continue
		var plan: Outcome = tactics.plan(_battle.cycle.current, _battle)
		if plan == null:
			_battle.controller.passed.emit()
		else:
			_battle.runner.push(plan)
	print("autoplay rounds %d won %s" % [_battle.cycle.round_number,
			GameState.result.won if GameState.result != null else false])
	_expect(_battle.cycle.current_state is PhaseFinish, "an autoplayed fight finishes")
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
