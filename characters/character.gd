class_name Character
extends Resource

# A full sheet (GAME.md, Sheet): who they are, their race, class and archetypes, the points they
# have put into their attributes as they levelled, their Life and Essence as the last fight left
# them (Power refills every turn, so it is never carried), their scars, and the rings they wear.
# What they can do in a fight comes in two kinds, four of each at most: their own Actions
# (`signature`, or their class's stand-ins until those are written) and their Skills (two from
# the class, one from each archetype). Their Passives are their race's two and one from each
# archetype, with whatever their traits and rings add. Where an archetype's Passive brings a
# creature or a shape, the Character's own takes its place once they have one (`mount`,
# `companion`, `summon`, `shape`: Elinor's lioness, Aeron's griffin). Armament and armor come
# with the Character as their outfit, which is only a name today.
#
# Each has a star of their own in the sky's chart (SkyChart): the colour of their race's stars
# with a tint of the class they began as (`starting_vocation`), which a rebirth never changes;
# and a constellation of their own, cast from their key (`sign_key()`: the id of anyone with a
# template, the name the player gave for the Dreamer, so every Dreamer has their own).

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Gender { FEMALE, MALE }

const LEVEL_CAP: int = 10
const SLOTS: int = 4
const RING_SLOTS: int = 5
const BASE_SCORE: int = 1
const SCAR_LIMIT: int = 3
const SECOND_PATH: int = 5
const STAR_CLASS_SHARE: float = 0.25
const DREAMER_COGNOMEN: String = "Vanquisher of the Night"
const BLANK_FACE: Texture2D = preload("res://assets/textures/placeholder/face_ally.png")
const DREAMER_TREE: String = "res://characters/traits/dreamer.tres"
const ROSTER_PATH: String = "res://characters/roster/%s.tres"
const GREETING: String = "res://dialogue/library/greeting.tres"
const BASE_ACTIONS: Array[String] = ["res://actions/library/defend.tres",
		"res://actions/library/use.tres"]
const RESTING_BY_VOCATION: Dictionary[String, Array] = {
	"warrior": [&"guard", &"wait", &"shield"],
	"rogue": [&"squat", &"poise", &"wait"],
	"wizard": [&"channel", &"torch", &"squat"],
	"cleric": [&"kneel", &"lantern", &"wait"],
}
const RESTING_ANYONE: Array[StringName] = [&"wait", &"squat"]

# -------------------------------------------------------------------------------------------------

@export var id: StringName = &""
@export var display_name: String = ""
@export var cognomen: String = ""
@export_multiline var story: String = ""
@export var portrait: Texture2D = null
@export var gender: Gender = Gender.FEMALE
@export var model: PackedScene = null
@export var outfit: String = ""

# -------------------------------------------------------------------------------------------------

@export var race: Race = null
@export var affinities: Array[StringName] = []
@export var vocation: Vocation = null
@export var starting_vocation: Vocation = null
@export var archetypes: Array[Archetype] = []
@export var tree: TraitTree = null
@export var traits: Array[Trait] = []
@export var signature: Array[Action] = []
@export var mount: Beast = null
@export var companion: Beast = null
@export var summon: Summon = null
@export var shape: Shape = null
@export var base: Attributes = null
@export var points: Attributes = null
@export var tactics: Tactics = null

# -------------------------------------------------------------------------------------------------

@export var level: int = 1
@export var in_party: bool = false
@export var life_lost: int = 0
@export var guard_lost: int = 0
@export var power_lost: int = 0
@export var essence_lost: int = 0
@export var scars: Array[Scar] = []
@export var rings: Array[Item] = []
@export var greeting: Dialogue = null
@export var linger_pose: StringName = &""

# =================================================================================================
# METHODS
# =================================================================================================

# A fresh Dreamer from the new-game page: name, class, first archetype, portrait, gender and race.
static func dreamer(called: String, kind: Vocation, path: Archetype, art: Texture2D,
		chosen: Gender, born: Race) -> Character:
	var made: Character = Character.new()
	made.id = &"dreamer"
	made.display_name = called
	made.cognomen = DREAMER_COGNOMEN
	made.portrait = art
	made.gender = chosen
	made.race = born
	made.vocation = kind
	made.starting_vocation = kind
	var paths: Array[Archetype] = []
	paths.append(path)
	made.archetypes = paths
	made.tree = load(DREAMER_TREE) as TraitTree
	made.in_party = true
	return made

# The authored roster Character with that id, or null.
static func template(key: StringName) -> Character:
	var path: String = ROSTER_PATH % key
	return load(path) as Character if ResourceLoader.exists(path) else null

# A deep copy, so a run's edits never write back into the authored resource.
func copied() -> Character:
	var made: Character = duplicate() as Character
	made.archetypes = archetypes.duplicate()
	made.traits = traits.duplicate()
	made.scars = scars.duplicate()
	made.signature = signature.duplicate()
	made.points = points.plus(null) if points != null else null
	var worn: Array[Item] = []
	for one: Item in rings:
		worn.append(one.duplicate() as Item)
	made.rings = worn
	return made

# -------------------------------------------------------------------------------------------------

# Whether this Character's race cannot die, which is the Dreamer's.
func immortal() -> bool:
	return race != null and race.immortal

# The portrait, or the blank placeholder face.
func portrait_image() -> Texture2D:
	return portrait if portrait != null else BLANK_FACE

# The colour this Character is painted, from their class.
func tint() -> Color:
	return vocation.tint if vocation != null else Color(0.6, 0.6, 0.6)

# The class they began as, whatever they have been reborn into since: the one kept on the day
# they first changed it, and until then the one they have.
func starting_class() -> Vocation:
	return starting_vocation if starting_vocation != null else vocation

# The colour of this Character's own star: their race's, with a tint of the class they began as.
func star_tint() -> Color:
	var born: Color = race.tint if race != null else Color.WHITE
	var began: Vocation = starting_class()
	return born.lerp(began.tint, STAR_CLASS_SHARE) if began != null else born

# The key this Character's constellation is cast from: their id, the Dreamer's too whatever the
# player names them, so the title, the new-game page and the Party page all show the one sign.
func sign_key() -> StringName:
	return id

# Whether their constellation is turned about so that their own star stands on its left: the
# Dreamer's (Roberto, October 2026: on the title its right is the moons' side, and busy enough).
func sign_leads_left() -> bool:
	return immortal()

# Whether this Character's star shines, which their race decides (the Dreamer's does).
func star_shines() -> bool:
	return race != null and race.shines

# The first archetype taken, which is the one shown on the sheet.
func archetype() -> Archetype:
	return archetypes.front() if not archetypes.is_empty() else null

# The poses they fall into, one after another, while the party waits on its leader (Avatar.rest()
# names them): their own when they have any, otherwise their vocation's placeholder set, so each
# The one looping pose this Character lingers in, a way of standing that is their own and never
# changes: their `linger_pose` once it is set (Roberto's to choose, for their personality),
# otherwise a placeholder picked from their class's poses.
func linger() -> StringName:
	if not linger_pose.is_empty():
		return linger_pose
	var kind: String = vocation.resource_path.get_file().get_basename() if vocation != null else ""
	var poses: Array = RESTING_BY_VOCATION.get(kind, RESTING_ANYONE)
	return poses[posmod(hash(String(id)), poses.size())]

# This Character's own greeting, or the shared placeholder.
func talk() -> Dialogue:
	return greeting if greeting != null else load(GREETING) as Dialogue

# What sits under the name: a cognomen if they have one, otherwise their calling.
func epithet() -> String:
	return cognomen if not cognomen.is_empty() else calling()

# The race, class and archetype read as one line.
func calling() -> String:
	var path: Archetype = archetype()
	var parts: PackedStringArray = []
	if race != null:
		parts.append(tr(race.display_name))
	if vocation != null:
		parts.append(tr(vocation.display_name))
	if path != null:
		parts.append(tr(path.display_name))
	return " ".join(parts)

# -------------------------------------------------------------------------------------------------

# The four scores as they end up: base, class, archetypes, levelled points, traits, less every
# scar.
func attributes() -> Attributes:
	var score: Attributes = base.plus(null) if base != null \
			else Attributes.rolled(BASE_SCORE, BASE_SCORE, BASE_SCORE, BASE_SCORE)
	if vocation != null:
		score = score.plus(vocation.modifiers)
	for one: Archetype in archetypes:
		score = score.plus(one.bonus)
	score = score.plus(points)
	for one: Trait in traits:
		score = score.plus(one.boon)
	for one: Scar in scars:
		score = score.plus(one.toll())
	return score

# The pools this Character's attributes and level derive.
func vitals() -> Vitals:
	return Stats.derive(self)

# What is left of one pool after what the last fights spent of it (SOURCE.md, The pools).
func pool_left(pool: Vitals.Pool) -> int:
	var whole: Vitals = vitals()
	match pool:
		Vitals.Pool.LIFE:
			return maxi(whole.life - life_lost, 0)
		Vitals.Pool.GUARD:
			return maxi(whole.guard - guard_lost, 0)
		Vitals.Pool.POWER:
			return maxi(whole.power - power_lost, 0)
	return maxi(whole.essence - essence_lost, 0)

# How much of one pool the last fights spent and nothing has given back yet.
func pool_lost(pool: Vitals.Pool) -> int:
	match pool:
		Vitals.Pool.LIFE:
			return life_lost
		Vitals.Pool.GUARD:
			return guard_lost
		Vitals.Pool.POWER:
			return power_lost
	return essence_lost

# Sets how much of one pool is spent, between none and the whole of it.
func set_pool_lost(pool: Vitals.Pool, amount: int) -> void:
	var whole: Vitals = vitals()
	match pool:
		Vitals.Pool.LIFE:
			life_lost = clampi(amount, 0, whole.life)
		Vitals.Pool.GUARD:
			guard_lost = clampi(amount, 0, whole.guard)
		Vitals.Pool.POWER:
			power_lost = clampi(amount, 0, whole.power)
		Vitals.Pool.ESSENCE:
			essence_lost = clampi(amount, 0, whole.essence)
	pass

# -------------------------------------------------------------------------------------------------

# Their own Actions, `SLOTS` at most: the ones CHARACTERS.md gives them, or their class's
# stand-ins until it does, and then whatever their traits grant while there is room.
func actions() -> Array[Action]:
	var found: Array[Action] = []
	var own: Array[Action] = signature
	if own.is_empty() and vocation != null:
		own = vocation.stand_ins
	for one: Action in own:
		_offer(found, one)
	for one: Trait in traits:
		_offer(found, one.grants)
	return found

# Their Skills, `SLOTS` at most: their class's two and one from each archetype.
func skills() -> Array[Action]:
	var found: Array[Action] = []
	if vocation != null:
		for one: Action in vocation.skills:
			_offer(found, one)
	for one: Archetype in archetypes:
		_offer(found, one.skill)
	return found

# Everything this Character can do: their Actions, their Skills and the use of an item.
func all_actions() -> Array[Action]:
	var found: Array[Action] = actions()
	for one: Action in skills():
		if not found.has(one):
			found.append(one)
	for path: String in BASE_ACTIONS:
		found.append(load(path) as Action)
	return found

# Every passive they carry, each once: their race's two, one from each archetype, their traits'
# and one from every ring worn, at its tier.
func passives() -> Array[Passive]:
	var found: Array[Passive] = []
	if race != null:
		for one: Passive in race.passives:
			if one != null and not found.has(one):
				found.append(one)
	for one: Archetype in archetypes:
		if one.passive != null and not found.has(one.passive):
			found.append(one.passive)
	for one: Trait in traits:
		if one.passive != null and not found.has(one.passive):
			found.append(one.passive)
	for ring: Item in rings:
		if ring.article is Ring:
			var worn: Passive = (ring.article as Ring).effect_at(ring.tier)
			if worn != null:
				found.append(worn)
	return found

# Every passive they carry, as one (Passive.merged()).
func gift() -> Passive:
	return Passive.merged(passives())

# What they ride while an archetype of theirs rides (the Knight): their own mount, or the
# placeholder the archetype's Passive names; null for anyone who does not ride.
func ridden() -> Beast:
	var given: Beast = gift().mount
	return mount if mount != null and given != null else given

# The animal at their side while an archetype of theirs keeps one (the Hunter): their own, or the
# archetype's placeholder; null without one.
func kept() -> Beast:
	var given: Beast = gift().companion
	return companion if companion != null and given != null else given

# What they call to their side while an archetype of theirs summons (the Summoner): their own
# creature, or the archetype's placeholder; null without one.
func summoned() -> Summon:
	var given: Summon = gift().summon
	return summon if summon != null and given != null else given

# The beast they change into while an archetype of theirs does (the Druid): their own shape, or
# the archetype's placeholder; null without one.
func worn_shape() -> Shape:
	var given: Shape = gift().shape
	return shape if shape != null and given != null else given

# -------------------------------------------------------------------------------------------------

# Puts a ring on in the next free slot, of `RING_SLOTS`; refuses when every one is taken or it is
# already worn.
func wear(item: Item) -> bool:
	if item == null or rings.has(item) or rings.size() >= RING_SLOTS:
		return false
	rings.append(item)
	return true

# Takes one ring off, and says whether it was worn.
func strip(item: Item) -> bool:
	if not rings.has(item):
		return false
	rings.erase(item)
	return true

# Puts a ring in the place of the one worn in a slot and hands that one back; null when the slot
# holds none or the ring is worn already.
func swap_ring(slot: int, item: Item) -> Item:
	if item == null or rings.has(item) or slot < 0 or slot >= rings.size():
		return null
	var old: Item = rings[slot]
	rings[slot] = item
	return old

# How many more rings there is room for.
func ring_room() -> int:
	return RING_SLOTS - rings.size()

# -------------------------------------------------------------------------------------------------

# Takes a level: a point into one attribute, the trait chosen if any was offered, and at the
# fifth level a second archetype.
func level_up(raised: Attributes.Kind, pick: Trait = null, path: Archetype = null) -> void:
	if level >= LEVEL_CAP:
		return
	level += 1
	var gained: Attributes = points if points != null else Attributes.new()
	points = gained.shifted(raised, 1)
	if pick != null and not traits.has(pick):
		traits.append(pick)
	if path != null and not archetypes.has(path):
		archetypes.append(path)
	pass

# The Tonic of Rebirth: back to level one with a class and an archetype chosen again, every
# point, trait and second archetype given up, so the levels owed can be taken another way. The
# class they began as is kept, for their star.
func reborn(kind: Vocation, path: Archetype) -> void:
	starting_vocation = starting_class()
	if kind != null:
		vocation = kind
	var paths: Array[Archetype] = []
	var first: Archetype = path if path != null else archetype()
	if first != null:
		paths.append(first)
	archetypes = paths
	traits.clear()
	points = null
	level = 1
	life_lost = mini(life_lost, maxi(vitals().life - 1, 0))
	pass

# Whether the next level brings a second archetype.
func second_path_due() -> bool:
	return level + 1 == SECOND_PATH and archetypes.size() < 2

# The traits offered at the next level that are not already taken.
func choices() -> Array[Trait]:
	var found: Array[Trait] = []
	if tree == null:
		return found
	for one: Trait in tree.at(level + 1):
		if not traits.has(one):
			found.append(one)
	return found

# Gives back part of one pool.
func recover(pool: Vitals.Pool, amount: int) -> void:
	set_pool_lost(pool, pool_lost(pool) - amount)
	pass

# A Rest: all four pools whole again.
func rest() -> void:
	life_lost = 0
	guard_lost = 0
	power_lost = 0
	essence_lost = 0
	pass

# What the end of a fight gives back (SOURCE.md, The pools): each pool restores half of what was
# lost, rounded up.
func recover_after_fight() -> void:
	for pool: Vitals.Pool in [Vitals.Pool.LIFE, Vitals.Pool.GUARD, Vitals.Pool.POWER,
			Vitals.Pool.ESSENCE]:
		var lost: int = pool_lost(pool)
		set_pool_lost(pool, lost - ceili(float(lost) / 2.0))
	pass

# Adds one scar, which stays until a healer takes it away.
func take_scar(one: Scar) -> void:
	scars.append(one)
	pass

# Takes every scar away, which is what a healer does.
func heal_scars() -> void:
	scars.clear()
	pass

# Whether this Character is at the scar limit, so the next fall is their last.
func doomed() -> bool:
	return scars.size() >= SCAR_LIMIT

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Appends an action to a list of at most `SLOTS`, skipping nulls and anything already in it.
func _offer(found: Array[Action], one: Action) -> void:
	if one != null and not found.has(one) and found.size() < SLOTS:
		found.append(one)
	pass
