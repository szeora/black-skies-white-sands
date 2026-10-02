extends Node

# The party's things (GAME.md, Inventory and Rings): in battle any character uses an item for 2
# Power — a potion heals by its tier, an elixir raises an attribute, a grenade strikes every
# enemy, a mystic item does its own thing — and the item is spent; tonics and key items stay in
# the bag; foes never reach into it. A ring is the one thing worn, its effect growing with its
# tier.

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
const POTION: Article = preload("res://items/library/life_potion.tres")
const ELIXIR: Article = preload("res://items/library/strength_elixir.tres")
const GRENADE: Article = preload("res://items/library/grenade.tres")
const SHARD: Article = preload("res://items/library/moon_shard.tres")
const TONIC: Article = preload("res://items/library/rebirth_tonic.tres")
const LETTER: Article = preload("res://items/library/sealed_letter.tres")
const MIGHT: Article = preload("res://items/library/ring_of_might.tres")
const HOURGLASS: Article = preload("res://items/library/hourglass_ring.tres")

var _fails: int = 0
var _battle: Battle = null

# Stages a standalone battle with a stocked bag and runs every item check.
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await _frames(2)
	GameState.save_data = null
	GameState.battle_request = null
	_battle = BATTLE.instantiate() as Battle
	get_tree().root.add_child(_battle)
	await _frames(2)
	_battle.set_process(false)
	_battle.cycle.rush()
	for rider: Entity in _battle.units():
		rider.mounted = false
		rider.mount_life = 0
	for article: Article in [POTION, ELIXIR, GRENADE, SHARD, TONIC, LETTER]:
		_battle.inventory.add(article, 1, 2)
	_check_offer()
	_check_potion()
	_check_elixir()
	_check_grenade()
	_check_mystic()
	_check_rings()
	print("ITEMS done fails=%d" % _fails)
	get_tree().quit()
	pass

# -------------------------------------------------------------------------------------------------

# That the Item command offers only what does something in a fight, and only to the party.
func _check_offer() -> void:
	var aeron: Entity = _find(&"aeron")
	var names: PackedStringArray = []
	for one: Item in Use.stocked(aeron):
		names.append(one.article.display_name)
	_expect(names.size() == 4 and not names.has("Tonic of Rebirth")
			and not names.has("Sealed Letter"), "tonics and key items stay in the bag: %s" % names)
	var husk: Entity = _foe("Husk")
	var foe_use: bool = false
	for action: Action in husk.all_actions():
		foe_use = foe_use or action is Use
	_expect(not foe_use and Use.bag_for(husk) == null, "foes never reach into the bag")
	pass

# That a potion heals an ally by its amount and tier, costs 2 Power, and is spent.
func _check_potion() -> void:
	var aeron: Entity = _find(&"aeron")
	var use: Use = _use(aeron)
	var elinor: Entity = _find(&"elinor")
	elinor.wound(20)
	var key: StringName = StringName(POTION.resource_path)
	var orders: Array[Order] = use.targets_for(aeron, _battle, key)
	var aimed: Order = null
	for order: Order in orders:
		if order.target == elinor:
			aimed = order
	_expect(aimed != null, "a potion can be given to any of the party")
	var life: int = elinor.life
	var power: int = aeron.power
	_battle.runner.push(use.outcome(aimed, _battle))
	_battle.runner.resolve_all()
	_expect(elinor.life == life + 16 and aeron.power == power - 1 and use.cost == 2,
			"it heals 16 for 1 Power, a Human's price for an Item that costs 2: %d, %d"
			% [elinor.life - life, power - aeron.power])
	_expect(_battle.inventory.holds(POTION) == 1, "and one is spent")
	pass

# That an elixir raises an attribute for the rest of the battle.
func _check_elixir() -> void:
	var trev: Entity = _find(&"idris")
	trev.power = 9
	var use: Use = _use(trev)
	var strength: int = trev.score(Attributes.Kind.STRENGTH)
	_battle.runner.push(use.outcome(Order.on(trev, use, trev).with_option(
			StringName(ELIXIR.resource_path)), _battle))
	_battle.runner.resolve_all()
	_expect(trev.score(Attributes.Kind.STRENGTH) == strength + 2, "an elixir adds 2 Strength")
	pass

# That a grenade strikes every enemy and sets each alight.
func _check_grenade() -> void:
	var elinor: Entity = _find(&"elinor")
	elinor.power = 9
	var use: Use = _use(elinor)
	var orders: Array[Order] = use.targets_for(elinor, _battle, StringName(
			GRENADE.resource_path))
	_expect(orders.size() == 1 and orders[0].target == null, "a grenade is thrown at them all")
	var made: Outcome = use.outcome(orders[0], _battle)
	_expect(made.blows.size() == _battle.side(Entity.Team.FOE).size() and made.doses.size()
			== made.blows.size(), "every enemy is struck and set alight: %s" % made.lines())
	_battle.runner.push(made)
	_battle.runner.resolve_all()
	_expect(_foe("Wraith").stack(&"fire") >= 1, "and the fire takes")
	pass

# That a mystic item does what its own effect does.
func _check_mystic() -> void:
	var mage: Entity = _find(&"dreamer")
	mage.power = 9
	var use: Use = _use(mage)
	var orders: Array[Order] = use.targets_for(mage, _battle, StringName(SHARD.resource_path))
	var made: Outcome = use.outcome(orders[0], _battle)
	var dawns: int = 0
	for charm: ConditionChange in made.effects:
		dawns += 1 if charm.condition.display_name == "Dawn" and charm.level == 2 else 0
	_expect(dawns == _battle.side(Entity.Team.ALLY).size() and made.doses.is_empty(),
			"the Moon Shard gives the whole party Dawn 2, and lays no element on them: %s"
			% made.lines())
	pass

# That up to five rings are worn at once, each granting what it does, and a tier multiplies it.
func _check_rings() -> void:
	var one: Character = Character.template(&"aeron").copied()
	for worn: Item in one.rings.duplicate():
		one.strip(worn)
	var plain: int = _blow_of(one)
	var ring: Item = Item.of(MIGHT, 1)
	_expect(one.wear(ring) and one.rings.size() == 1 and one.rings[0] == ring,
			"a ring goes on the hand")
	_expect(_blow_of(one) == plain + 1, "a Ring of Might adds 1 to every blow")
	ring.tier = 3
	_expect(_blow_of(one) == plain + 3, "at the third tier, 3")
	var second: Item = Item.of(MIGHT, 1)
	_expect(one.wear(second) and _blow_of(one) == plain + 4,
			"a second ring is worn beside the first, and both count")
	one.strip(second)
	var extra: Array[Item] = []
	for index: int in range(Character.RING_SLOTS - 1):
		extra.append(Item.of(MIGHT, 1))
	for worn: Item in extra:
		one.wear(worn)
	_expect(one.rings.size() == Character.RING_SLOTS and one.ring_room() == 0
			and not one.wear(Item.of(MIGHT, 1)), "five at most: a sixth is refused")
	for worn: Item in extra:
		one.strip(worn)
	var glass: Item = Item.of(HOURGLASS, 2)
	_expect(one.wear(glass) and one.rings.size() == 2, "the Hourglass beside the Might")
	var unit: Entity = _find(&"aeron")
	unit.character = one
	unit.rebuild()
	unit.power = 3
	_battle.cycle.current = unit
	_battle.cycle.close_turn()
	unit.renew()
	_expect(unit.power == unit.vitals().power + 2,
			"an Hourglass Ring at the second tier keeps 2 unspent Power: %d" % unit.power)
	pass

# -------------------------------------------------------------------------------------------------

# The damage the first blow of a Character's first Skill would deal to the first Husk, standing in
# an ally's place.
func _blow_of(one: Character) -> int:
	var unit: Entity = _find(&"aeron") if _find(&"aeron") != null else _battle.side(
			Entity.Team.ALLY)[1]
	var kept: Character = unit.character
	unit.character = one
	unit.rebuild()
	unit.mounted = false
	var skill: Action = unit.menu(Entity.SKILL_GROUP)[0]
	unit.power = 9
	var made: Outcome = skill.outcome(Order.on(unit, skill, _foe("Husk")), _battle)
	unit.character = kept
	unit.rebuild()
	return made.blows[0].amount if made.valid and not made.blows.is_empty() else -1

# The Item command of one unit.
func _use(unit: Entity) -> Use:
	for action: Action in unit.all_actions():
		if action is Use:
			return action as Use
	return null

# The unit with that id on the field.
func _find(id: StringName) -> Entity:
	for unit: Entity in _battle.units():
		if unit.character != null and unit.character.id == id:
			return unit
	return null

# The first foe whose name begins so.
func _foe(called: String) -> Entity:
	for unit: Entity in _battle.side(Entity.Team.FOE):
		if unit.title().begins_with(called):
			return unit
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
