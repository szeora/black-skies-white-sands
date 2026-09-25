extends Node

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
const POTION: Article = preload("res://items/library/life_potion.tres")
const ELIXIR: Article = preload("res://items/library/strength_elixir.tres")
const GRENADE: Article = preload("res://items/library/grenade.tres")
const TONIC: Article = preload("res://items/library/rebirth_tonic.tres")
const POISONED: Condition = preload("res://characters/conditions/poisoned.tres")

var _fails: int = 0
var _battle: Battle = null

# Stages a battle and runs the consumable, throwing and Nightmare checks.
func _ready() -> void:
	await _frames(2)
	GameState.save_data = null
	GameState.battle_request = null
	_battle = BATTLE.instantiate() as Battle
	var party: Array[Character] = []
	for id: StringName in [&"evan", &"alpachol", &"trevelyan", &"leonie"]:
		party.append(Character.template(id).copied())
	_battle.allies = party
	get_tree().root.add_child(_battle)
	await _frames(4)
	_check_use()
	_check_throw()
	_check_nightmares()
	print("ITEMS done fails=%d" % _fails)
	get_tree().quit()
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

# That drinking a potion restores what it should and spends the item.
func _check_use() -> void:
	var evan: Entity = _unit(&"evan")
	var alchemist: Entity = _unit(&"alpachol")
	var use: Action = _deed(evan, "Use")
	_expect(use != null and use.cost == 1, "Use costs 1 Energy")
	_battle.inventory.add(POTION, 1, 2)
	_battle.inventory.add(TONIC)
	var keys: Array[StringName] = evan.options(use)
	print("use options ", keys)
	_expect(keys.size() == 1, "only the potion is offered, not the tonic: %d" % keys.size())
	evan.wound(20)
	var hurt: int = evan.life
	var orders: Array[Order] = use.targets(evan, _battle)
	var own: Order = null
	for one: Order in orders:
		if one.target == evan:
			own = one
	_expect(own != null, "Use reaches himself")
	var drink: Outcome = use.outcome(own.with_option(keys[0]), _battle)
	print("use: ", " / ".join(drink.lines()))
	_expect(drink.flows.size() == 1 and drink.flows[0].amount == 16, "a tier 1 potion restores 16")
	_expect(drink.gains.size() == 1 and drink.gains[0].lost, "and is spent")
	var held: int = _battle.inventory.holds(POTION)
	_battle.runner.push(drink)
	_battle.runner.resolve_all()
	_expect(evan.life == hurt + 16 and _battle.inventory.holds(POTION) == held - 1,
			"the potion heals and leaves the stores")
	var mixed: Outcome = use.outcome(Order.on(alchemist, use, alchemist).with_option(keys[0]),
			_battle)
	_expect(mixed.flows[0].amount == 32,
			"Research brews it a tier higher: %d" % mixed.flows[0].amount)
	_battle.inventory.add(ELIXIR)
	var strong: StringName = StringName(ELIXIR.resource_path)
	var lift: Outcome = use.outcome(Order.on(evan, use, evan).with_option(strong), _battle)
	_expect(lift.effects.size() == 1, "an elixir grants a state")
	_battle.runner.push(lift)
	_battle.runner.resolve_all()
	_expect(evan.score(Attributes.Kind.STRENGTH) == evan.character.attributes().strength + 2,
			"and raises the attribute while it lasts")
	pass

# That throwing a weapon strikes and throwing a brew scatters at diluted strength.
func _check_throw() -> void:
	var evan: Entity = _unit(&"evan")
	var trev: Entity = _unit(&"trevelyan")
	var hurl: Action = _deed(evan, "Throw")
	_expect(hurl != null and hurl.cost == 2, "Throw costs 2 Energy")
	_battle.inventory.add(GRENADE, 1, 2)
	var keys: Array[StringName] = evan.options(hurl)
	_expect(keys.has(StringName(GRENADE.resource_path)), "a grenade may be thrown")
	var husk: Entity = _foe("Husk")
	var blast: Outcome = hurl.outcome(Order.at(evan, hurl, husk.area)
			.with_option(StringName(GRENADE.resource_path)), _battle)
	print("grenade: ", " / ".join(blast.lines()))
	_expect(blast.blows.size() == _battle.formation.within(husk.area).size(),
			"it catches everyone in the area")
	_expect(blast.gains.size() == 1 and blast.gains[0].lost, "and is spent")
	var potion: StringName = StringName(POTION.resource_path)
	var splash: Outcome = hurl.outcome(Order.at(evan, hurl, husk.area).with_option(potion), _battle)
	_expect(splash.flows.size() > 0 and splash.flows[0].amount == 8,
			"a thrown potion is diluted to half: %d" % splash.flows[0].amount)
	var alchemist: Entity = _unit(&"alpachol")
	var whole: Outcome = hurl.outcome(Order.at(alchemist, hurl, husk.area).with_option(potion),
			_battle)
	_expect(whole.flows[0].amount == 32, "Research throws it whole and a tier up: %d"
			% whole.flows[0].amount)
	_battle.inventory.add(load("res://items/library/heavy_blade.tres") as Article)
	var heavy: StringName = StringName("res://items/library/heavy_blade.tres")
	_expect(not Throw.stocked(trev).any(func(one: Item) -> bool:
			return StringName(one.article.resource_path) == heavy),
			"a Heavy armament is too much for Trevelyan")
	_expect(Throw.stocked(evan).any(func(one: Item) -> bool:
			return StringName(one.article.resource_path) == heavy),
			"but Evan can throw it")
	var thrown: Outcome = hurl.outcome(Order.on(evan, hurl, husk).with_option(heavy), _battle)
	_expect(thrown.blows.size() == 1 and thrown.blows[0].target == husk, "a thrown blade strikes")
	pass

# That Nightmare resistances, weaknesses, immunities and loot all apply.
func _check_nightmares() -> void:
	var evan: Entity = _unit(&"evan")
	var husk: Entity = _foe("Husk")
	var wraith: Entity = _foe("Wraith")
	_expect(is_equal_approx(husk.affinity(&"fire"), 2.0)
			and is_equal_approx(husk.affinity(&"poison"), 0.5), "a husk burns and shrugs off poison")
	_expect(is_equal_approx(wraith.affinity(&"physical"), 0.5)
			and is_equal_approx(wraith.affinity(&"light"), 2.0),
			"a wraith turns steel and fears light")
	var blade: OffensiveAction = evan.primary() as OffensiveAction
	var plain: int = blade.blow_on(evan, husk).raw
	var thin: int = blade.blow_on(evan, wraith).raw
	_expect(thin == roundi(float(plain) * 0.5), "physical steel lands at half on a wraith: %d of %d"
			% [thin, plain])
	husk.adorn(POISONED, POISONED.turns)
	_expect(not husk.wears(POISONED), "and a husk cannot be Poisoned at all")
	wraith.wound(999)
	_battle.runner.resolve_all()
	var spoils: BattleResult = BattleResult.of(_battle, true)
	_expect(spoils.loot.size() >= 1, "a fallen wraith leaves loot: %d" % spoils.loot.size())
	_expect(spoils.currency >= 4, "and its purse: %d" % spoils.currency)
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
