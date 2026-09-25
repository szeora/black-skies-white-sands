class_name SaveData
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Difficulty { DAWN, TWILIGHT, DUSK }

# -------------------------------------------------------------------------------------------------

const PARTY_SIZE: int = 4
const WOUND_NAME: String = "Battle wound"
const BREAK_NAME: String = "Broken mind"
const RAISE_COST: int = 32
const LEVEL_STEP: int = 100
const SECOND_PATH: int = 5
const MODES: Array[String] = ["Dawn", "Twilight", "Dusk"]
const MODE_LINES: Array[String] = [
	"A fall leaves a scar. Nobody dies.",
	"A fall leaves a scar, and a companion dies on the fourth. The Dreamer wakes at the tower.",
	"A companion who falls is dead. The Dreamer scars, and dies on the fourth fall: the journey"
			+ " ends and its save is lost.",
]

# -------------------------------------------------------------------------------------------------

@export var day: int = 1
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
@export var map_pins: Array[Vector2] = []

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
	var rank: int = 1
	var spent: int = 0
	while rank < Character.LEVEL_CAP:
		var need: int = LEVEL_STEP * rank
		if experience - spent < need:
			break
		spent += need
		rank += 1
	return rank

# Experience earned since the current party level, counting toward the next.
func toward() -> int:
	var rank: int = 1
	var spent: int = 0
	while rank < party_level():
		spent += LEVEL_STEP * rank
		rank += 1
	return experience - spent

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
	return true

# The tower floors unlocked at the current tower level.
func rooms(all: Array[TowerFloor]) -> Array[TowerFloor]:
	var open_rooms: Array[TowerFloor] = []
	for one: TowerFloor in all:
		if one.level <= tower_level:
			open_rooms.append(one)
	return open_rooms

# -------------------------------------------------------------------------------------------------

# Adds or drops a Character from the marching party, refusing the leader and a full party.
func enlist(one: Character, wanted: bool) -> bool:
	if one == leader() or (wanted and party().size() >= PARTY_SIZE):
		return false
	one.in_party = wanted
	return true

# Whether anyone marching can see what the enemy intends.
func farsighted() -> bool:
	for one: Character in party():
		if one.farsighted():
			return true
	return false

# -------------------------------------------------------------------------------------------------

# Turns the day over: everyone rests, the party comes home, and an omen is drawn.
func advance_day(rolls: RandomNumberGenerator, omens: Array[DailyEvent]) -> DailyEvent:
	day += 1
	in_world = false
	for one: Character in roster:
		one.rest()
	return _draw(omens, rolls)

# Takes a relic once, keyed so the same pickup never pays twice.
func stow(key: StringName, article: Article) -> bool:
	if relics_found.has(key):
		return false
	relics_found.append(key)
	inventory.add(article)
	return true

# Moves an item from the bag onto a Character, bagging whatever it displaces.
func equip(one: Character, item: Item) -> bool:
	if item.slot() == Article.Slot.NONE or inventory.remove(item) == null:
		return false
	for shed: Item in one.equip(item):
		inventory.stow(shed)
	return true

# Takes an item off a Character and back into the bag.
func unequip(one: Character, item: Item) -> bool:
	if not one.strip(item):
		return false
	inventory.stow(item)
	return true

# Whoever is wearing that item, or null.
func bearer_of(item: Item) -> Character:
	for one: Character in roster:
		if one.equipped().has(item):
			return one
	return null

# Folds a battle into the run: wounds, scars, deaths, experience, Sora and loot.
func apply_result(result: BattleResult, battle_request: BattleRequest,
		rolls: RandomNumberGenerator) -> void:
	for one: Character in result.left:
		var kept: Vitals = result.left[one]
		var whole: Vitals = one.vitals()
		one.hurt = whole.life - kept.life
		one.spent = whole.power - kept.power
		one.strain = whole.essence - kept.essence
	for one: Character in result.fell:
		var body: Attributes.Kind = Attributes.Kind.STRENGTH if rolls.randi() % 2 == 0 \
				else Attributes.Kind.DEXTERITY
		_wound(one, Scar.taken(WOUND_NAME, body), result, true)
		one.hurt = maxi(one.vitals().life - 1, 0)
	for one: Character in result.broken:
		var mind: Attributes.Kind = Attributes.Kind.INTELLECT if rolls.randi() % 2 == 0 \
				else Attributes.Kind.PSYCHE
		_wound(one, Scar.taken(BREAK_NAME, mind), result, false)
	if result.banished or result.perished:
		in_world = false
	if result.won:
		experience += battle_request.encounter.experience + result.experience
		encounters_cleared.append(battle_request.key)
		result.currency += battle_request.encounter.currency
		inventory.earn(result.currency)
		for spoil: Item in result.loot:
			inventory.stow(spoil)
	elif not result.fled:
		in_world = false
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Applies one fall or break, which on the harder modes may cost the Character or the run.
func _wound(one: Character, scar: Scar, result: BattleResult, fell: bool) -> void:
	if not roster.has(one):
		return
	if fell and difficulty == Difficulty.DUSK and not one.immortal():
		_lose(one, result)
		return
	if not one.doomed():
		one.take_scar(scar)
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

# Picks one omen at random, weighted.
func _draw(omens: Array[DailyEvent], rolls: RandomNumberGenerator) -> DailyEvent:
	var total: float = 0.0
	for one: DailyEvent in omens:
		total += maxf(one.weight, 0.0)
	if total <= 0.0:
		return null
	var pick: float = rolls.randf() * total
	for one: DailyEvent in omens:
		pick -= maxf(one.weight, 0.0)
		if pick <= 0.0:
			return one
	return omens.back()
