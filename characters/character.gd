class_name Character
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Gender { FEMALE, MALE }

const LEVEL_CAP: int = 10
const BASE_SCORE: int = 1
const SCAR_LIMIT: int = 3
const ARMAMENT_SLOTS: int = 2
const DREAMER_COGNOMEN: String = "Vanquisher of the Night"
const BLANK_FACE: Texture2D = preload("res://assets/textures/placeholder/face_ally.png")
const DREAMER_TREE: String = "res://characters/traits/dreamer.tres"
const ROSTER_PATH: String = "res://characters/roster/%s.tres"
const GREETING: String = "res://dialogue/library/greeting.tres"
const BASE_DEEDS: Array[String] = ["res://actions/library/move.tres",
		"res://actions/library/use.tres", "res://actions/library/throw.tres"]

# -------------------------------------------------------------------------------------------------

@export var id: StringName = &""
@export var display_name: String = ""
@export var cognomen: String = ""
@export_multiline var story: String = ""
@export var portrait: Texture2D = null
@export var gender: Gender = Gender.FEMALE
@export var model: PackedScene = null

# -------------------------------------------------------------------------------------------------

@export var race: Race = null
@export var vocation: Vocation = null
@export var archetypes: Array[Archetype] = []
@export var tree: TraitTree = null
@export var traits: Array[Trait] = []
@export var base: Attributes = null
@export var tactics: Tactics = null

# -------------------------------------------------------------------------------------------------

@export var level: int = 1
@export var in_party: bool = false
@export var hurt: int = 0
@export var spent: int = 0
@export var strain: int = 0
@export var scars: Array[Scar] = []

# -------------------------------------------------------------------------------------------------

@export var armaments: Array[Item] = []
@export var armor: Item = null
@export var amulet: Item = null
@export var greeting: Dialogue = null

# =================================================================================================
# METHODS
# =================================================================================================

# A fresh Dreamer from the new-game page: name, vocation, first archetype, portrait, gender and
# race.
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
	var arms: Array[Item] = []
	for one: Item in armaments:
		arms.append(one.duplicate() as Item)
	made.armaments = arms
	made.armor = armor.duplicate() as Item if armor != null else null
	made.amulet = amulet.duplicate() as Item if amulet != null else null
	return made

# -------------------------------------------------------------------------------------------------

# Whether this Character's race cannot die, which is the Dreamer's.
func immortal() -> bool:
	return race != null and race.immortal

# The portrait, or the blank placeholder face.
func portrait_image() -> Texture2D:
	return portrait if portrait != null else BLANK_FACE

# The colour this Character is painted, from their vocation.
func tint() -> Color:
	return vocation.tint if vocation != null else Color(0.6, 0.6, 0.6)

# The first archetype taken, which is the one shown on the sheet.
func archetype() -> Archetype:
	return archetypes.front() if not archetypes.is_empty() else null

# This Character's own greeting, or the shared placeholder.
func talk() -> Dialogue:
	return greeting if greeting != null else load(GREETING) as Dialogue

# What sits under the name: a cognomen if they have one, otherwise their calling.
func epithet() -> String:
	return cognomen if not cognomen.is_empty() else calling()

# Whether any archetype grants sight of what the enemy intends.
func farsighted() -> bool:
	for one: Archetype in archetypes:
		if one.farsight:
			return true
	return false

# The race, vocation and archetype read as one line.
func calling() -> String:
	var path: Archetype = archetype()
	var parts: PackedStringArray = []
	if race != null:
		parts.append(race.display_name)
	if vocation != null:
		parts.append(vocation.display_name)
	if path != null:
		parts.append(path.display_name)
	return " ".join(parts)

# -------------------------------------------------------------------------------------------------

# The four scores as they end up: base, vocation, archetypes, traits, minus every scar.
func attributes() -> Attributes:
	var score: Attributes = base.plus(null) if base != null \
			else Attributes.rolled(BASE_SCORE, BASE_SCORE, BASE_SCORE, BASE_SCORE)
	if vocation != null:
		score = score.plus(vocation.modifiers)
	for one: Archetype in archetypes:
		score = score.plus(one.bonus)
	for one: Trait in traits:
		score = score.plus(one.boon)
	for one: Scar in scars:
		score = score.plus(one.toll())
	return score

# A skill rating: its attribute, less any penalty the worn armor carries.
func skill(kind: Skills.Kind) -> int:
	var score: int = attributes().value(Skills.attribute_of(kind))
	if armor != null:
		score += (armor.article as Armor).penalty(kind)
	return score

# The Guard the worn armor grants, or none.
func guard() -> int:
	return (armor.article as Armor).guard(self, armor.tier) if armor != null else 0

# The pools this Character's attributes and level derive.
func vitals() -> Vitals:
	return Stats.derive(self)

# Life left after what is still hurt.
func life() -> int:
	return maxi(vitals().life - hurt, 0)

# Power left after what is still spent.
func power() -> int:
	return maxi(vitals().power - spent, 0)

# Essence left after what is still strained.
func essence() -> int:
	return maxi(vitals().essence - strain, 0)

# -------------------------------------------------------------------------------------------------

# Everything this Character can do: their weapons, the base three, and all granted actions.
func deeds() -> Array[Action]:
	var found: Array[Action] = []
	for one: Item in armaments:
		found.append(Attack.wielded(one, self))
	if armaments.is_empty():
		found.append(Attack.wielded(null, self))
	for path: String in BASE_DEEDS:
		_offer(found, load(path) as Action)
	if vocation != null:
		for one: Action in vocation.actions:
			_offer(found, one)
	if race != null:
		_offer(found, race.action)
		_offer(found, race.spell)
	for one: Archetype in archetypes:
		_offer(found, one.action)
		_offer(found, one.spell)
	for one: Trait in traits:
		_offer(found, one.grants)
	for one: Item in equipped():
		for deed: Action in one.article.grants:
			_offer(found, deed)
	return found

# Every passive they carry, from vocation, archetypes, traits and amulet, each once.
func passives() -> Array[Passive]:
	var found: Array[Passive] = []
	if vocation != null and vocation.passive != null:
		found.append(vocation.passive)
	for one: Archetype in archetypes:
		if one.passive != null and not found.has(one.passive):
			found.append(one.passive)
	for one: Trait in traits:
		if one.passive != null and not found.has(one.passive):
			found.append(one.passive)
	if amulet != null and (amulet.article as Amulet).passive != null:
		found.append((amulet.article as Amulet).passive)
	return found

# -------------------------------------------------------------------------------------------------

# The armaments, armor and amulet currently worn.
func equipped() -> Array[Item]:
	var found: Array[Item] = armaments.duplicate()
	if armor != null:
		found.append(armor)
	if amulet != null:
		found.append(amulet)
	return found

# Wears an item and hands back whatever it displaced, for the caller to bag.
func equip(item: Item) -> Array[Item]:
	var shed: Array[Item] = []
	match item.slot():
		Article.Slot.ARMAMENT:
			if armaments.size() >= ARMAMENT_SLOTS:
				shed.append(armaments.pop_back())
			armaments.append(item)
		Article.Slot.ARMOR:
			if armor != null:
				shed.append(armor)
			armor = item
		Article.Slot.AMULET:
			if amulet != null:
				shed.append(amulet)
			amulet = item
	return shed

# Takes one item off, or refuses if they are not wearing it.
func strip(item: Item) -> bool:
	if armaments.has(item):
		armaments.erase(item)
	elif armor == item:
		armor = null
	elif amulet == item:
		amulet = null
	else:
		return false
	return true

# -------------------------------------------------------------------------------------------------

# Takes a level with a chosen trait and, at the second path, a second archetype.
func level_up(pick: Trait, path: Archetype) -> void:
	level = mini(level + 1, LEVEL_CAP)
	if pick != null and not traits.has(pick):
		traits.append(pick)
	if path != null and not archetypes.has(path):
		archetypes.append(path)
	pass

# Strips the Character back to level one, keeping the first archetype, for a Tonic of Rebirth.
func reborn() -> void:
	traits.clear()
	if archetypes.size() > 1:
		archetypes = [archetypes.front()] as Array[Archetype]
	level = 1
	pass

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
	match pool:
		Vitals.Pool.LIFE:
			hurt = maxi(hurt - amount, 0)
		Vitals.Pool.POWER:
			spent = maxi(spent - amount, 0)
		Vitals.Pool.ESSENCE:
			strain = maxi(strain - amount, 0)
	pass

# A night's sleep: every pool full again.
func rest() -> void:
	hurt = 0
	spent = 0
	strain = 0
	pass

# Adds one scar, permanently.
func take_scar(one: Scar) -> void:
	scars.append(one)
	pass

# Whether this Character is at the scar limit, so the next fall is their last.
func doomed() -> bool:
	return scars.size() >= SCAR_LIMIT

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Appends an action to a list, skipping nulls and anything already in it.
func _offer(found: Array[Action], one: Action) -> void:
	if one != null and not found.has(one):
		found.append(one)
	pass
