extends Node

# The party's things: a potion gives Life back by its tier and a tonic respecs, both from the
# bag; a mystic or a key item only sits there; and a ring is worn by five at most, each adding
# what it gives, by its tier: Life, a point of an attribute (and so a charge of Energy or a
# shorter cooldown), or damage to every blow of the weapon.

const POTION: Article = preload("res://items/library/life_potion.tres")
const SHARD: Article = preload("res://items/library/moon_shard.tres")
const TONIC: Article = preload("res://items/library/rebirth_tonic.tres")
const LETTER: Article = preload("res://items/library/sealed_letter.tres")
const MIGHT: Article = preload("res://items/library/ring_of_might.tres")
const VIGOR: Article = preload("res://items/library/ring_of_vigor.tres")
const HOURGLASS: Article = preload("res://items/library/hourglass_ring.tres")
const TALISMAN: Article = preload("res://items/library/eagle_talisman.tres")
const SWORD: Article = preload("res://items/library/iron_sword.tres")

var _fails: int = 0

# Runs every item check and quits.
func _ready() -> void:
	_check_uses()
	_check_rings()
	_check_ring_gifts()
	_check_start_sword()
	print("ITEMS done fails=%d" % _fails)
	get_tree().quit()
	pass

# -------------------------------------------------------------------------------------------------

# That only a potion and the tonic are taken from the bag, a potion giving back Life by its
# amount and never past the whole.
func _check_uses() -> void:
	var taken: PackedStringArray = []
	for article: Article in [POTION, SHARD, TONIC, LETTER]:
		var brew: Consumable = article as Consumable
		if brew != null and brew.calm_use():
			taken.append(article.display_name)
	_expect(taken == PackedStringArray(["Life Potion", "Tonic of Rebirth"]),
			"only a potion and the tonic are taken from the bag: %s" % taken)
	var one: Character = Character.template(&"aeron").copied()
	var whole: int = one.vitals().life
	one.life_lost = whole - 1
	one.mend((POTION as Consumable).amount)
	_expect(one.life_left() == 1 + (POTION as Consumable).amount,
			"a Life Potion gives back %d Life: %d of %d" % [(POTION as Consumable).amount,
			one.life_left(), whole])
	one.mend(9999)
	_expect(one.life_left() == whole and one.life_lost == 0, "and never past the whole")
	pass

# That up to five rings are worn at once, each granting what it does, and a tier multiplies it.
func _check_rings() -> void:
	var one: Character = Character.template(&"aeron").copied()
	for worn: Item in one.rings.duplicate():
		one.strip(worn)
	var ring: Item = Item.of(MIGHT, 1)
	_expect(one.gift().might == 0 and one.wear(ring) and one.rings.size() == 1
			and one.rings[0] == ring, "a ring goes on the hand")
	_expect(one.gift().might == 1, "a Ring of Might adds 1 to every blow of the weapon")
	ring.tier = 3
	_expect(one.gift().might == 3, "at the third tier, 3")
	var second: Item = Item.of(MIGHT, 1)
	_expect(one.wear(second) and one.gift().might == 4,
			"a second ring is worn beside the first, and both count")
	one.strip(second)
	var extra: Array[Item] = []
	for index: int in range(Character.RING_SLOTS - 1):
		extra.append(Item.of(MIGHT, 1))
	for worn: Item in extra:
		one.wear(worn)
	_expect(one.rings.size() == Character.RING_SLOTS and one.ring_room() == 0
			and not one.wear(Item.of(MIGHT, 1)), "five at most: a sixth is refused")
	pass

# That the other rings give what they say: Life, and a point of an attribute with what that
# attribute feeds.
func _check_ring_gifts() -> void:
	var one: Character = Character.template(&"aeron").copied()
	for worn: Item in one.rings.duplicate():
		one.strip(worn)
	var plain: Vitals = one.vitals()
	var score: Attributes = one.attributes()
	var cooldown: float = one.plan_of(Spell.of(Spell.Nature.OFFENSIVE, [&"creation"])).cooldown
	one.wear(Item.of(VIGOR, 2))
	_expect(one.vitals().life == plain.life + 16,
			"a Ring of Vigor at the second tier gives 16 more Life: %d" % one.vitals().life)
	one.wear(Item.of(TALISMAN, 1))
	_expect(one.attributes().dexterity == score.dexterity + 1
			and one.vitals().energy == plain.energy + 1,
			"an Eagle Talisman gives a point of Dexterity, and so a charge of Energy: %d"
			% one.vitals().energy)
	one.wear(Item.of(HOURGLASS, 2))
	var sooner: float = one.plan_of(Spell.of(Spell.Nature.OFFENSIVE, [&"creation"])).cooldown
	_expect(one.attributes().intellect == score.intellect + 2 and sooner < cooldown,
			"an Hourglass Ring at the second tier gives 2 Intellect, and so shorter cooldowns: "
			+ "%.2f s, from %.2f" % [sooner, cooldown])
	pass

# That a journey begun the way New Game begins one (its own Dreamer put in the start's place)
# has the start's sword in that Dreamer's hand, and that a save from before version 18 whose
# leader holds none, and has none in the bag, is given it as it is read, while one whose sword
# was put away in the bag is left as it was.
func _check_start_sword() -> void:
	var run: SaveData = GameState.new_run()
	var dreamer: Character = Character.dreamer("Probe", null, Character.Gender.FEMALE,
			Attributes.new())
	run.lead(dreamer)
	var held: Item = run.leader().weapon
	_expect(run.leader() == dreamer and held != null and held.article == SWORD,
			"a journey begun from New Game has its Dreamer holding the start's sword")
	var older: Dictionary = SaveManager._pack(run)
	((older["roster"] as Array)[0] as Dictionary)["weapon"] = null
	older["version"] = 17
	var read: SaveData = SaveManager._unpack(older)
	var given: Item = read.leader().weapon if read != null else null
	_expect(given != null and given.article == SWORD,
			"a save of version 17 whose leader holds no weapon anywhere is given the sword")
	run.sheathe()
	var stowed: Dictionary = SaveManager._pack(run)
	stowed["version"] = 17
	var kept: SaveData = SaveManager._unpack(stowed)
	_expect(kept != null and kept.leader().weapon == null
			and kept.inventory.items.any(func(one: Item) -> bool: return one.article == SWORD),
			"and one whose sword lies in the bag is left as it was")
	pass

# Records one check: prints PASS or FAIL and counts the failures.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
