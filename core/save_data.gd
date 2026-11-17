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
signal step_opened(open: int)
signal site_found(key: StringName)

# -------------------------------------------------------------------------------------------------

const PARTY_SIZE: int = 3
const RAISE_COST: int = 32
const RING_TIER_CAP: int = 5
const SPELL_SLOTS: int = 4
const SPELLS_MOST: int = 24
const NO_SPELL: int = -1
const TOWER_SITE: StringName = &"tower"

# -------------------------------------------------------------------------------------------------

@export var roster: Array[Character] = []
@export var inventory: Inventory = Inventory.new()
@export var tower_level: int = 1

# -------------------------------------------------------------------------------------------------

@export var relics_found: Array[StringName] = []
@export var encounters_cleared: Array[StringName] = []
@export var bosses_beaten: Array[StringName] = []
@export var sites_found: Array[StringName] = []
@export var last_site: StringName = TOWER_SITE
@export var last_site_at: Vector2 = Vector2.ZERO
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
@export var steps_open: int = Spell.STEPS_FIRST
@export var step_grants: Array[StringName] = []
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

# Seats a Character at the head of the roster as the Dreamer, who takes up whatever the one in
# that place carried and has nothing of their own (equipment is the leader's alone): New Game's
# Dreamer takes the start's sword this way (Roberto, November 2026: the player starts with it).
func lead(one: Character) -> void:
	one.in_party = true
	if roster.is_empty():
		roster.append(one)
		return
	var before: Character = roster[0]
	if one.weapon == null:
		one.weapon = before.weapon
	if one.rings.is_empty():
		one.rings = before.rings.duplicate()
	roster[0] = one
	pass

# The roster Character with that id, or null.
func member(key: StringName) -> Character:
	for one: Character in roster:
		if one.id == key:
			return one
	return null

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

# Takes the equipment off everyone but the leader and into the bag, and the nodes of the tree
# they held with it: only the leader has either. A journey from before that rule is taken up
# this way, no equipment lost.
func strip_companions() -> void:
	var chief: Character = leader()
	var moved: bool = false
	for one: Character in roster:
		if one == chief:
			continue
		one.taken.clear()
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
# room: there is when a companion gives up their place for them (`in_place_of`, who goes to
# the Tower). Refuses one already known.
func recruit(one: Character, in_place_of: Character = null) -> bool:
	if one == null or member(one.id) != null:
		return false
	if in_place_of != null and in_place_of != leader() and roster.has(in_place_of):
		in_place_of.in_party = false
	var joined: Character = one.copied()
	joined.in_party = party().size() < PARTY_SIZE
	joined.level = 0
	roster.append(joined)
	match_levels()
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

# Makes a Character's Life whole again, which is what a healer does; refuses one unhurt.
func heal(one: Character) -> bool:
	if one == null or one.life_lost <= 0:
		return false
	one.rest()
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

# The Sora a foe left as it fell comes into the purse.
func earn_bounty(sora: int) -> void:
	if sora <= 0:
		return
	inventory.earn(sora)
	bag_changed.emit()
	pass

# What the leader's next node of the tree costs, in Sora.
func node_cost() -> int:
	return SkillTree.cost_of(leader().level) if leader() != null else 0

# Buys the leader a node of the tree with Sora (Roberto, November 2026: levels are bought on
# the tree, and the tree is the leader's alone): refused when the node may not be taken or
# the purse is short. Everyone else keeps the leader's level.
func buy_node(key: StringName) -> bool:
	var chief: Character = leader()
	if chief == null or not SkillTree.may_take(chief, key) or not inventory.pay(node_cost()):
		return false
	chief.take_node(key)
	match_levels()
	_changed_kit()
	return true

# The Tonic of Rebirth: the leader gives every node back and has the Sora they cost again;
# says how much that was.
func rebirth() -> int:
	var chief: Character = leader()
	if chief == null:
		return 0
	var back: int = SkillTree.paid_by(chief.level)
	chief.reborn()
	inventory.earn(back)
	match_levels()
	_changed_kit()
	return back

# Sets the leader's level to the nodes they hold and everyone else's to the leader's: a
# companion has no tree of their own, and grows as the leader does (a placeholder rule).
func match_levels() -> void:
	var chief: Character = leader()
	if chief == null:
		return
	chief.level = SkillTree.spent_by(chief)
	for one: Character in roster:
		one.level = chief.level
		one.life_lost = clampi(one.life_lost, 0, one.vitals().life)
	pass

# A band beaten out in the world: its own Sora and its foes' loot come into the run, it is
# recorded as cleared (a boss for good, `keep_beaten()`), and everyone gets back half of the
# Life they had lost.
func reward(key: StringName, sora: int, loot: Array[Item], boss: bool = false) -> void:
	inventory.earn(sora)
	for spoil: Item in loot:
		inventory.stow(spoil)
	if not encounters_cleared.has(key):
		encounters_cleared.append(key)
	if boss:
		keep_beaten(key)
	for one: Character in party():
		one.recover_after_fight()
	encounter_cleared.emit(key)
	party_changed.emit()
	bag_changed.emit()
	pass

# The leader fell (Roberto, November 2026: as a soulslike has it): the Sora carried stays where
# they fell, to be taken back there, and what an earlier fall left and was never taken back is
# lost; everyone is whole again and the party wakes at the last site rested at (the Tower until
# another). Nobody scars, nobody dies; the bands beaten stay beaten.
func fall(at: Vector3) -> void:
	dropped_sora = inventory.currency
	dropped_at = at
	inventory.pay(dropped_sora)
	rest_everyone()
	if last_site != TOWER_SITE:
		in_world = true
		world_position = last_site_at
	bag_changed.emit()
	pass

# Keeps a beaten band beaten for good, as a boss is: a rest brings back every other.
func keep_beaten(key: StringName) -> void:
	if not bosses_beaten.has(key):
		bosses_beaten.append(key)
	pass

# Whether a site to rest at is known: the Tower always, any other once found.
func knows_site(key: StringName) -> bool:
	return key == TOWER_SITE or sites_found.has(key)

# Finds a site to rest at, once, and says so; true the first time.
func find_site(key: StringName) -> bool:
	if key.is_empty() or knows_site(key):
		return false
	sites_found.append(key)
	site_found.emit(key)
	return true

# Rests at a site (Roberto, November 2026, after Elden Ring's Sites of Grace): everyone is whole
# again, the site is the one a fall wakes at, and every band beaten comes back but a boss. True
# when any band comes back, which the world is loaded anew for.
func rest_at(key: StringName, spot: Vector2) -> bool:
	find_site(key)
	last_site = key
	last_site_at = spot
	for one: Character in roster:
		one.rest()
	var kept: Array[StringName] = []
	for cleared: StringName in encounters_cleared:
		if bosses_beaten.has(cleared):
			kept.append(cleared)
	var returning: bool = kept.size() < encounters_cleared.size()
	encounters_cleared = kept
	party_changed.emit()
	return returning

# Takes back the Sora a fall left behind, and says how much it was.
func reclaim() -> int:
	var found: int = dropped_sora
	dropped_sora = 0
	inventory.earn(found)
	bag_changed.emit()
	return found

# =================================================================================================
# OPERATIONS
# =================================================================================================

# -------------------------------------------------------------------------------------------------

# Opens one more step for the spells of the Grimoire (Roberto, November 2026: two at first,
# the rest unlocked by exploring, quests and bosses), once for whatever grants it (a band
# beaten, something found, a quest's stage: `grant` names it); false when that grant was
# given already, or every step is open.
func open_step(grant: StringName) -> bool:
	if step_grants.has(grant) or steps_open >= Spell.STEPS_MOST:
		return false
	step_grants.append(grant)
	steps_open += 1
	step_opened.emit(steps_open)
	return true

# Writes a spell into the Grimoire, the leader's alone, and gives the page it is on; a spell
# already written is found again rather than written twice, and one that is not sound, one of
# more steps than are open, or one more than the Grimoire holds, is refused (`NO_SPELL`).
func write_spell(spell: Spell) -> int:
	if spell == null or not spell.sound() or spell.steps.size() > steps_open:
		return NO_SPELL
	for page: int in range(spells.size()):
		if spells[page].same_as(spell):
			return page
	if spells.size() >= SPELLS_MOST:
		return NO_SPELL
	spells.append(spell.copied())
	spells_changed.emit()
	return spells.size() - 1

# Writes a spell into the Grimoire for its price (Roberto, November 2026: creating a spell costs
# Sora): over the page given, which keeps the slot it is set in, or on a new page. Refused, with
# nothing paid, for one that is not sound, of more steps than are open, the same as another
# page, one more than the Grimoire holds, or one the purse cannot pay for. The page written, or
# `NO_SPELL`.
func buy_spell(spell: Spell, page: int = NO_SPELL) -> int:
	if spell == null or not spell.sound() or spell.steps.size() > steps_open:
		return NO_SPELL
	var over: bool = page >= 0 and page < spells.size()
	for other: int in range(spells.size()):
		if other != page and spells[other].same_as(spell):
			return NO_SPELL
	if not over and spells.size() >= SPELLS_MOST:
		return NO_SPELL
	if not inventory.pay(spell.price()):
		return NO_SPELL
	if over:
		spells[page] = spell.copied()
	else:
		spells.append(spell.copied())
		page = spells.size() - 1
	bag_changed.emit()
	spells_changed.emit()
	return page

# Names the spell on a page of the Grimoire (its mage's to give; none is no name, and it is
# then called by what it is made of); false for no such page.
func rename_spell(page: int, title: String) -> bool:
	if page < 0 or page >= spells.size():
		return false
	spells[page].title = title.strip_edges().left(Spell.TITLE_MOST)
	spells_changed.emit()
	return true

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
