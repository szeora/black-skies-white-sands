class_name SaveData
extends Resource

# One run: the roster, the bag and the purse, the Tower's height, what has been found and cleared,
# where the party stands, and the story's own record (`flags`, any number a key, and `quests`, the
# stage each quest has reached; the dialogue and the quest-gated keepers read and set them). It
# says what changed as it changes (its signals, one a kind, emitted by the mutators below), so a
# screen or a system listens rather than being told by whoever made the change.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal party_changed()
signal bag_changed()
signal tower_raised(level: int)
signal relic_found(key: StringName)
signal encounter_cleared(key: StringName)
signal flag_set(key: StringName, value: int)
signal quest_advanced(key: StringName, stage: int)
signal spells_changed()

# -------------------------------------------------------------------------------------------------

enum Difficulty { DAWN, TWILIGHT, DUSK }

# -------------------------------------------------------------------------------------------------

const PARTY_SIZE: int = 3
const SCAR_NAME: String = "%s scar"
const RAISE_COST: int = 32
const LEVEL_STEP: int = 100
const RING_TIER_CAP: int = 5
const SPELL_SLOTS: int = 4
const SPELLS_MOST: int = 24
const NO_SPELL: int = -1
const MODES: Array[String] = ["Dawn", "Twilight", "Dusk"]
const MODE_LINES: Array[String] = [
	"A fall leaves a scar. Nobody dies.",
	"A fall leaves a scar, and a companion dies on the fourth. The Dreamer wakes at the tower.",
	"A companion who falls is dead. The Dreamer scars, and dies on the fourth fall: the journey"
			+ " ends and its save is lost.",
]

# -------------------------------------------------------------------------------------------------

@export var experience: int = 0
@export var roster: Array[Character] = []
@export var inventory: Inventory = Inventory.new()
@export var tower_level: int = 1

# -------------------------------------------------------------------------------------------------

@export var relics_found: Array[StringName] = []
@export var encounters_cleared: Array[StringName] = []
@export var difficulty: Difficulty = Difficulty.TWILIGHT
@export var is_over: bool = false
@export var in_world: bool = false
@export var world_position: Vector2 = Vector2.ZERO
@export var world_heading: float = 0.0
@export var world_riding: bool = false
@export var map_pins: Array[Vector2] = []
@export var play_time: float = 0.0
@export var flags: Dictionary[StringName, int] = {}
@export var quests: Dictionary[StringName, int] = {}
@export var spells: Array[Spell] = []
@export var casts: Array[int] = [NO_SPELL, NO_SPELL, NO_SPELL, NO_SPELL]
@export var dropped_sora: int = 0
@export var dropped_at: Vector3 = Vector3.ZERO

# -------------------------------------------------------------------------------------------------

var journey: String = ""

# =================================================================================================
# METHODS
# =================================================================================================

# The Dreamer, who always leads the roster.
func leader() -> Character:
	return roster[0] if not roster.is_empty() else null

# Seats a Character at the head of the roster as the Dreamer.
func lead(one: Character) -> void:
	one.in_party = true
	if roster.is_empty():
		roster.append(one)
	else:
		roster[0] = one
	pass

# The roster Character with that id, or null.
func member(key: StringName) -> Character:
	for one: Character in roster:
		if one.id == key:
			return one
	return null

# The level the party's experience has bought, capped by Character.LEVEL_CAP.
func party_level() -> int:
	return SaveData.level_for(experience)

# Experience earned since the current party level, counting toward the next.
func toward() -> int:
	return SaveData.toward_for(experience)

# The level a sum of experience buys, from 0, capped by Character.LEVEL_CAP.
static func level_for(points: int) -> int:
	var rank: int = 0
	var spent: int = 0
	while rank < Character.LEVEL_CAP:
		var need: int = SaveData.step_after(rank)
		if points - spent < need:
			break
		spent += need
		rank += 1
	return rank

# The experience a sum holds past the level it buys, counting toward the next.
static func toward_for(points: int) -> int:
	var spent: int = 0
	for rank: int in range(0, SaveData.level_for(points)):
		spent += SaveData.step_after(rank)
	return points - spent

# The experience it takes to go from one level to the next: a step more for every level.
static func step_after(level: int) -> int:
	return LEVEL_STEP * (level + 1)

# How many level-ups this Character still owes against the party level.
func pending(one: Character) -> int:
	return maxi(party_level() - one.level, 0)

# The roster members currently marching.
func party() -> Array[Character]:
	var found_party: Array[Character] = []
	for one: Character in roster:
		if one.in_party:
			found_party.append(one)
	return found_party

# What raising the tower one floor costs at its current level.
func raise_cost() -> int:
	return tower_level * RAISE_COST

# Whether the purse covers the next tower floor.
func may_raise() -> bool:
	return inventory.currency >= raise_cost()

# Pays for and takes the next tower floor, or refuses if the purse is short.
func raise_tower() -> bool:
	if not inventory.pay(raise_cost()):
		return false
	tower_level += 1
	bag_changed.emit()
	tower_raised.emit(tower_level)
	return true

# The tower floors unlocked at the current tower level.
func rooms(all: Array[TowerFloor]) -> Array[TowerFloor]:
	var open_rooms: Array[TowerFloor] = []
	for one: TowerFloor in all:
		if one.level <= tower_level:
			open_rooms.append(one)
	return open_rooms

# -------------------------------------------------------------------------------------------------

# Puts a weapon from the bag into the leader's hand, the one they held going back to the bag.
# Only the leader has equipment (Roberto, November 2026).
func wield(item: Item) -> bool:
	var chief: Character = leader()
	if chief == null or item == null or item.slot() != Article.Slot.WEAPON \
			or inventory.remove(item) == null:
		return false
	if chief.weapon != null:
		inventory.stow(chief.weapon)
	chief.weapon = item
	_changed_kit()
	return true

# Puts the leader's weapon away into the bag, leaving their hands empty.
func sheathe() -> bool:
	var chief: Character = leader()
	if chief == null or chief.weapon == null:
		return false
	inventory.stow(chief.weapon)
	chief.weapon = null
	_changed_kit()
	return true

# Takes the equipment off everyone but the leader and into the bag: only the leader has any.
# A journey from before that rule is taken up this way, nothing lost.
func strip_companions() -> void:
	var chief: Character = leader()
	var moved: bool = false
	for one: Character in roster:
		if one == chief:
			continue
		for ring: Item in one.rings.duplicate():
			one.strip(ring)
			inventory.stow(ring)
			moved = true
		if one.weapon != null:
			inventory.stow(one.weapon)
			one.weapon = null
			moved = true
	if moved:
		_changed_kit()
	pass

# Sends home whoever marches past the party's size, the last to have joined first: a journey
# saved when four marched is taken up with three.
func trim_party() -> void:
	var marching: Array[Character] = party()
	if marching.size() <= PARTY_SIZE:
		return
	for index: int in range(PARTY_SIZE, marching.size()):
		marching[index].in_party = false
	party_changed.emit()
	pass

# Adds or drops a Character from the marching party, refusing the leader and a full party.
func enlist(one: Character, wanted: bool) -> bool:
	if one == leader() or (wanted and party().size() >= PARTY_SIZE):
		return false
	one.in_party = wanted
	party_changed.emit()
	return true

# Brings a Character met out in the world into the roster, and into the party when there is
# room; refuses one already known.
func recruit(one: Character) -> bool:
	if one == null or member(one.id) != null:
		return false
	var joined: Character = one.copied()
	joined.in_party = party().size() < PARTY_SIZE
	joined.level = 0
	roster.append(joined)
	party_changed.emit()
	return true

# -------------------------------------------------------------------------------------------------

# Rests everyone at the tower, and the party comes home.
func rest_everyone() -> void:
	in_world = false
	for one: Character in roster:
		one.rest()
	party_changed.emit()
	pass

# Takes what a pickup holds into the bag, each article with how many of it, once, keyed so the
# same pickup never pays twice.
func stow(key: StringName, found: Dictionary[Article, int]) -> bool:
	if relics_found.has(key):
		return false
	relics_found.append(key)
	for article: Article in found:
		inventory.add(article, 1, found[article])
	relic_found.emit(key)
	bag_changed.emit()
	return true

# Moves a ring from the bag, or off whoever wears it, into a Character's next free ring slot;
# refuses when they have no slot free.
func wear_ring(one: Character, item: Item) -> bool:
	if item == null or item.slot() != Article.Slot.RING or one.ring_room() <= 0 \
			or one.rings.has(item) or one != leader():
		return false
	var bearer: Character = bearer_of(item)
	if bearer != null:
		bearer.strip(item)
	elif inventory.remove(item) == null:
		return false
	var worn: bool = one.wear(item)
	_changed_kit()
	return worn

# Puts a ring into one of a Character's five ring slots, from the bag or off whoever wears it:
# into the next free slot when the one chosen is empty, or in the place of the ring worn there,
# which goes back to the bag. Refuses a ring they wear already, and a slot there is not.
func wear_ring_at(one: Character, item: Item, slot: int) -> bool:
	if item == null or item.slot() != Article.Slot.RING or one.rings.has(item) or slot < 0 \
			or slot >= Character.RING_SLOTS or one != leader():
		return false
	if slot >= one.rings.size():
		return wear_ring(one, item)
	var bearer: Character = bearer_of(item)
	if bearer != null:
		bearer.strip(item)
	elif inventory.remove(item) == null:
		return false
	inventory.stow(one.swap_ring(slot, item))
	_changed_kit()
	return true

# Takes one of a Character's rings off and back into the bag.
func take_ring(one: Character, item: Item) -> bool:
	if not one.strip(item):
		return false
	inventory.stow(item)
	_changed_kit()
	return true

# Whoever is wearing that ring, or null.
func bearer_of(item: Item) -> Character:
	for one: Character in roster:
		if one.rings.has(item):
			return one
	return null

# Every ring the party owns, worn or in the bag.
func rings() -> Array[Item]:
	var found: Array[Item] = inventory.fitting(Article.Slot.RING)
	for one: Character in roster:
		found.append_array(one.rings)
	return found

# What a smith asks to raise a ring a tier, or -1 when it cannot go higher.
func raise_ring_cost(item: Item) -> int:
	if item == null or not item.article is Ring or item.tier >= RING_TIER_CAP:
		return -1
	return (item.article as Ring).raise_cost(item.tier)

# Pays a smith to raise a ring one tier, or refuses when it cannot be raised or paid for.
func raise_ring(item: Item) -> bool:
	var cost: int = raise_ring_cost(item)
	if cost < 0 or not inventory.pay(cost):
		return false
	item.tier += 1
	_changed_kit()
	return true

# Pays for one of an article and puts it in the bag, or refuses when the purse is short.
func buy(article: Article) -> bool:
	if article == null or not inventory.pay(article.value):
		return false
	inventory.add(article)
	bag_changed.emit()
	return true

# Takes every scar off a Character, which is what a healer does.
func heal(one: Character) -> bool:
	if one == null or one.scars.is_empty():
		return false
	one.heal_scars()
	party_changed.emit()
	return true

# A number the story keeps under a key (a choice made, a door opened, a keeper met), 0 when it was
# never set.
func flag(key: StringName) -> int:
	return flags.get(key, 0)

# Sets a number the story keeps under a key, saying so when it changes.
func set_flag(key: StringName, value: int) -> void:
	if flag(key) == value:
		return
	flags[key] = value
	flag_set.emit(key, value)
	pass

# The stage a quest has reached, 0 when it was never begun.
func quest_stage(key: StringName) -> int:
	return quests.get(key, 0)

# Moves a quest on to a stage, never back, saying so; refuses a stage it has reached already.
func advance_quest(key: StringName, stage: int) -> bool:
	if stage <= quest_stage(key):
		return false
	quests[key] = stage
	quest_advanced.emit(key, stage)
	return true

# A band beaten out in the world: its experience, Sora and loot come into the run, it is
# recorded as cleared, and everyone gets back half of the Life they had lost.
func reward(key: StringName, points: int, sora: int, loot: Array[Item]) -> void:
	experience += points
	inventory.earn(sora)
	for spoil: Item in loot:
		inventory.stow(spoil)
	if not encounters_cleared.has(key):
		encounters_cleared.append(key)
	for one: Character in party():
		one.recover_after_fight()
	encounter_cleared.emit(key)
	party_changed.emit()
	bag_changed.emit()
	pass

# The leader fell (Roberto, November 2026: as a soulslike has it): the Sora carried stays where
# they fell, to be taken back there, and what an earlier fall left and was never taken back is
# lost; everyone is whole again and the party wakes at the Tower. Nobody scars, nobody dies.
func fall(at: Vector3) -> void:
	dropped_sora = inventory.currency
	dropped_at = at
	inventory.pay(dropped_sora)
	rest_everyone()
	bag_changed.emit()
	pass

# Takes back the Sora a fall left behind, and says how much it was.
func reclaim() -> int:
	var found: int = dropped_sora
	dropped_sora = 0
	inventory.earn(found)
	bag_changed.emit()
	return found

# Folds a battle into the run: what everyone has left of their four pools, a scar for every fall
# on the attribute the fall rolled, then half of what each pool lost given back (SOURCE.md, The
# pools); deaths as the difficulty decides, experience, Sora and loot.
func apply_result(result: BattleResult, battle_request: BattleRequest) -> void:
	for one: Character in result.left:
		var kept: Vitals = result.left[one]
		var whole: Vitals = one.vitals()
		one.life_lost = whole.life - kept.life
		one.guard_lost = whole.guard - kept.guard
		one.power_lost = whole.power - kept.power
		one.essence_lost = whole.essence - kept.essence
	wound_fallen(result.fell, result)
	for one: Character in result.left:
		one.recover_after_fight()
	if result.banished or result.perished:
		in_world = false
	if result.won:
		result.experience += battle_request.encounter.experience
		result.experience_before = experience
		experience += result.experience
		encounters_cleared.append(battle_request.key)
		result.currency += battle_request.encounter.currency
		inventory.earn(result.currency)
		for spoil: Item in result.loot:
			inventory.stow(spoil)
		encounter_cleared.emit(battle_request.key)
	else:
		in_world = false
	party_changed.emit()
	bag_changed.emit()
	pass

# Wounds everyone who fell, once for every fall: a scar on the attribute the fall rolled, or
# what the difficulty makes of it, noted on a result. It is a step of `apply_result()`, and
# what a fight out in the world uses by itself when it ends with nothing won or lost.
func wound_fallen(fell: Dictionary[Character, Array], result: BattleResult) -> void:
	for one: Character in fell:
		for rolled: Variant in fell[one]:
			var kind: Attributes.Kind = int(rolled) as Attributes.Kind
			_wound(one, Scar.taken(tr(SCAR_NAME) % tr(Attributes.NAMES[kind]), kind), result)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# -------------------------------------------------------------------------------------------------

# Writes a spell into the Grimoire, the leader's alone, and gives the page it is on; a spell
# already written is found again rather than written twice, and one that is not sound, or one
# more than the Grimoire holds, is refused (`NO_SPELL`).
func write_spell(spell: Spell) -> int:
	if spell == null or not spell.sound():
		return NO_SPELL
	for page: int in range(spells.size()):
		if spells[page].same_as(spell):
			return page
	if spells.size() >= SPELLS_MOST:
		return NO_SPELL
	spells.append(Spell.of(spell.nature, spell.steps))
	spells_changed.emit()
	return spells.size() - 1

# Tears a page out of the Grimoire: the slot that cast it is left empty, and the slots of the
# pages after it follow them down.
func erase_spell(page: int) -> bool:
	if page < 0 or page >= spells.size():
		return false
	spells.remove_at(page)
	for slot: int in range(SPELL_SLOTS):
		if casts[slot] == page:
			casts[slot] = NO_SPELL
		elif casts[slot] > page:
			casts[slot] -= 1
	spells_changed.emit()
	return true

# Sets a page of the Grimoire in one of the four slots it is cast from, out of whichever
# other slot held it; `NO_SPELL` empties the slot.
func equip_spell(slot: int, page: int) -> bool:
	if slot < 0 or slot >= SPELL_SLOTS or page < NO_SPELL or page >= spells.size():
		return false
	for other: int in range(SPELL_SLOTS):
		if page != NO_SPELL and casts[other] == page:
			casts[other] = NO_SPELL
	casts[slot] = page
	spells_changed.emit()
	return true

# The slot a page of the Grimoire is cast from, or `NO_SPELL` when it is in none.
func slot_of(page: int) -> int:
	return casts.find(page) if page != NO_SPELL else NO_SPELL

# The spell in each of the four slots, in their order (Down, Up, Right, Left), none where a
# slot is empty.
func equipped_spells() -> Array[Spell]:
	var found: Array[Spell] = []
	for slot: int in range(SPELL_SLOTS):
		var page: int = casts[slot] if slot < casts.size() else NO_SPELL
		found.append(spells[page] if page >= 0 and page < spells.size() else null)
	return found

# -------------------------------------------------------------------------------------------------

# Says a Character's rings or the bag changed together.
func _changed_kit() -> void:
	party_changed.emit()
	bag_changed.emit()
	pass

# Applies one fall, which scars, and on the harder modes may cost the Character or the run.
func _wound(one: Character, scar: Scar, result: BattleResult) -> void:
	if not roster.has(one):
		return
	if difficulty == Difficulty.DUSK and not one.immortal():
		_lose(one, result)
		return
	if not one.doomed():
		one.take_scar(scar)
		result.scars.append(tr("%s takes a scar: -1 %s") % [one.display_name,
				tr(Attributes.NAMES[scar.attribute])])
		return
	if not one.immortal():
		if difficulty != Difficulty.DAWN:
			_lose(one, result)
		return
	if difficulty == Difficulty.DUSK:
		result.banished = false
		result.perished = true
		is_over = true
	else:
		result.banished = true
	pass

# Removes a Character from the roster for good and records the loss.
func _lose(one: Character, result: BattleResult) -> void:
	roster.erase(one)
	result.lost_forever.append(one)
	pass
