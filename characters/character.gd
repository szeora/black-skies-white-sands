class_name Character
extends Resource

# A full sheet (SOURCE.md, Characters): who they are, their race (which sets where they start on
# the web of principia), and their Identity — their two affinities, their starting attributes,
# their Identity Passive and their four Actions — then the Traits they take on the web as they
# level (`taken`, the web's node keys, TraitWeb), what is left of their four pools as the last
# fight left them, their scars and the rings they wear. What they can do in a fight is their
# Actions (the Identity's, then what the web's gifts and their questline add, eight at most),
# Defend and the use of an item; what they carry is their Identity Passive, their Traits' and
# their rings'. Where a feature brings a creature or a shape (SOURCE.md, Bodies and Stances), the
# Character's own takes its place once they have one (`mount`, `companion`, `summon`, `shape`).
# Armament and armor come with the Character as their outfit, which is only a name today.
#
# Each has a star of their own in the sky's chart (SkyChart): the colour of their race's stars
# with a tint of the attribute their Identity leads with, which nothing ever changes; and a
# constellation of their own, cast from their key (`sign_key()`: their id, the Dreamer's too).

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Gender { FEMALE, MALE }

const LEVEL_CAP: int = 20
const POINTS_A_LEVEL: int = 2
const ACTIONS_MOST: int = 8
const RING_SLOTS: int = 5
const BASE_SCORE: int = 1
const SPREAD: int = 8
const SCAR_LIMIT: int = 3
const STAR_LEAD_SHARE: float = 0.25
const DREAMER_COGNOMEN: String = "Vanquisher of the Night"
const BLANK_FACE: Texture2D = preload("res://assets/textures/placeholder/face_ally.png")
const ROSTER_PATH: String = "res://characters/roster/%s.tres"
const DREAMER_KEY: StringName = &"dreamer"
const GREETING: String = "res://dialogue/library/greeting.tres"
const BASE_ACTIONS: Array[String] = ["res://actions/library/defend.tres",
		"res://actions/library/use.tres"]
const RESTING_BY_LEAD: Dictionary[Attributes.Kind, Array] = {
	Attributes.Kind.STRENGTH: [&"guard", &"wait", &"shield"],
	Attributes.Kind.DEXTERITY: [&"squat", &"poise", &"wait"],
	Attributes.Kind.INTELLECT: [&"channel", &"torch", &"squat"],
	Attributes.Kind.PSYCHE: [&"kneel", &"lantern", &"wait"],
}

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
@export var base: Attributes = null
@export var identity_passive: Passive = null
@export var identity_actions: Array[Action] = []
@export var gained_actions: Array[Action] = []
@export var taken: Array[StringName] = []
@export var mount: Beast = null
@export var companion: Beast = null
@export var summon: Summon = null
@export var shape: Shape = null
@export var tactics: Tactics = null

# -------------------------------------------------------------------------------------------------

@export var level: int = 0
@export var in_party: bool = false
@export var life_lost: int = 0
@export var guard_lost: int = 0
@export var power_lost: int = 0
@export var essence_lost: int = 0
@export var scars: Array[Scar] = []
@export var rings: Array[Item] = []
@export var weapon: Item = null
@export var greeting: Dialogue = null
@export var linger_pose: StringName = &""

# =================================================================================================
# METHODS
# =================================================================================================

# A fresh Dreamer from the new-game page, on the Dreamer's template (their Identity): the name,
# the portrait, the gender, and the eight points New Game spread over the base of 1.
static func dreamer(called: String, art: Texture2D, chosen: Gender,
		spread: Attributes) -> Character:
	var authored: Character = Character.template(DREAMER_KEY)
	var made: Character = authored.copied() if authored != null else Character.new()
	made.id = DREAMER_KEY
	made.display_name = called
	made.cognomen = DREAMER_COGNOMEN
	made.portrait = art
	made.gender = chosen
	if spread != null:
		made.base = Attributes.rolled(BASE_SCORE, BASE_SCORE, BASE_SCORE, BASE_SCORE).plus(spread)
	made.in_party = true
	return made

# The authored roster Character with that id, or null.
static func template(key: StringName) -> Character:
	var path: String = ROSTER_PATH % key
	return load(path) as Character if ResourceLoader.exists(path) else null

# A deep copy, so a run's edits never write back into the authored resource.
func copied() -> Character:
	var made: Character = duplicate() as Character
	made.taken = taken.duplicate()
	made.scars = scars.duplicate()
	made.affinities = affinities.duplicate()
	made.identity_actions = identity_actions.duplicate()
	made.gained_actions = gained_actions.duplicate()
	made.base = base.plus(null) if base != null else null
	var worn: Array[Item] = []
	for one: Item in rings:
		worn.append(one.duplicate() as Item)
	made.rings = worn
	made.weapon = weapon.duplicate() as Item if weapon != null else null
	return made

# The weapon they wield, as what it is; null with their hands empty.
func armed() -> Weapon:
	return weapon.article as Weapon if weapon != null else null

# -------------------------------------------------------------------------------------------------

# Whether this Character's race cannot die, which is the Dreamer's.
func immortal() -> bool:
	return race != null and race.immortal

# The portrait, or the blank placeholder face.
func portrait_image() -> Texture2D:
	return portrait if portrait != null else BLANK_FACE

# The attribute their Identity leads with: the highest of their starting four, the first of them
# in the attributes' order when several tie.
func leading() -> Attributes.Kind:
	var start: Attributes = base if base != null else Attributes.new()
	var best: Attributes.Kind = Attributes.Kind.STRENGTH
	for kind: Attributes.Kind in Attributes.NAMES:
		if start.value(kind) > start.value(best):
			best = kind
	return best

# The colour this Character is painted: the attribute they lead with.
func tint() -> Color:
	return Attributes.TINTS[leading()]

# The colour of this Character's own star: their race's, with a tint of the attribute they lead
# with.
func star_tint() -> Color:
	var born: Color = race.tint if race != null else Color.WHITE
	return born.lerp(tint(), STAR_LEAD_SHARE)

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

# The one looping pose this Character lingers in, a way of standing that is their own and never
# changes: their `linger_pose` once it is set (Roberto's to choose, for their personality),
# otherwise a placeholder picked from the poses of the attribute they lead with.
func linger() -> StringName:
	if not linger_pose.is_empty():
		return linger_pose
	var poses: Array = RESTING_BY_LEAD[leading()]
	return poses[posmod(hash(String(id)), poses.size())]

# This Character's own greeting, or the shared placeholder.
func talk() -> Dialogue:
	return greeting if greeting != null else load(GREETING) as Dialogue

# What sits under the name: a cognomen if they have one, otherwise their calling.
func epithet() -> String:
	return cognomen if not cognomen.is_empty() else calling()

# Who they are in a word or two: their race.
func calling() -> String:
	return tr(race.display_name) if race != null else ""

# The principium their race starts them on, or null for the Dreamer, who starts at the centre.
func principium() -> Principium:
	return race.principium if race != null else null

# -------------------------------------------------------------------------------------------------

# The four scores as they end up: the Identity's starting ones, what the Traits taken add, less
# every scar.
func attributes() -> Attributes:
	var score: Attributes = base.plus(null) if base != null \
			else Attributes.rolled(BASE_SCORE, BASE_SCORE, BASE_SCORE, BASE_SCORE)
	score = score.plus(TraitWeb.boost_of(self))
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

# Their Actions, `ACTIONS_MOST` at most: their Identity's four, then those their questline gave
# them, then those the web's gifts they took give.
func actions() -> Array[Action]:
	var found: Array[Action] = []
	for one: Action in identity_actions:
		_offer(found, one)
	for one: Action in gained_actions:
		_offer(found, one)
	for one: Action in TraitWeb.gifts_of(self):
		_offer(found, one)
	return found

# Everything this Character can do: their Actions, Defend and the use of an item.
func all_actions() -> Array[Action]:
	var found: Array[Action] = actions()
	for path: String in BASE_ACTIONS:
		found.append(load(path) as Action)
	return found

# Every passive they carry, each once: their Identity's, their Traits' and one from every ring
# worn, at its tier.
func passives() -> Array[Passive]:
	var found: Array[Passive] = []
	if identity_passive != null:
		found.append(identity_passive)
	for one: Passive in TraitWeb.passives_of(self):
		if one != null and not found.has(one):
			found.append(one)
	for ring: Item in rings:
		if ring.article is Ring:
			var worn: Passive = (ring.article as Ring).effect_at(ring.tier)
			if worn != null:
				found.append(worn)
	return found

# Everything that changes the spells they cast: what their rings bring, then their Traits'.
func spell_modifiers() -> Array[SpellModifier]:
	var found: Array[SpellModifier] = []
	for ring: Item in rings:
		var worn: Ring = ring.article as Ring
		if worn != null and worn.spell_modifier != null and not found.has(worn.spell_modifier):
			found.append(worn.spell_modifier)
	for one: SpellModifier in TraitWeb.spell_modifiers_of(self):
		if not found.has(one):
			found.append(one)
	return found

# The plan of a spell as they would cast it now: with what they wear and hold, their Intellect
# and their Psyche.
func plan_of(spell: Spell) -> SpellPlan:
	var score: Attributes = attributes()
	return SpellCompiler.compile(spell, spell_modifiers(), score.intellect, score.psyche)

# Every passive they carry, as one (Passive.merged()).
func gift() -> Passive:
	return Passive.merged(passives())

# What they ride while a Trait of theirs has them ride their beast: their own mount, or the
# placeholder the Trait names; null for anyone who does not ride.
func ridden() -> Beast:
	var given: Beast = gift().mount
	return mount if mount != null and given != null else given

# The beast at their side while a Trait of theirs keeps one: their own, or the placeholder; null
# without one, or when they ride it instead (Mounted).
func kept() -> Beast:
	if gift().mount != null:
		return null
	var given: Beast = gift().companion
	return companion if companion != null and given != null else given

# The creature they call to their side while a Trait of theirs calls one: their own creature, or
# the placeholder; null without one.
func summoned() -> Summon:
	var given: Summon = gift().summon
	return summon if summon != null and given != null else given

# The beast they change into while a Trait of theirs gives them a shape: their own shape, or the
# placeholder; null without one.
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

# Takes a level (SOURCE.md, Progression): two more Trait points to spend on the web.
func level_up() -> void:
	if level >= LEVEL_CAP:
		return
	level += 1
	pass

# How many Trait points this Character has to spend: two for every level, less the nodes taken.
func trait_points() -> int:
	return level * POINTS_A_LEVEL - TraitWeb.spent_by(self)

# Takes a node of the web, when it may be taken (TraitWeb.may_take()); says whether it was.
func take_node(key: StringName) -> bool:
	if not TraitWeb.may_take(self, key):
		return false
	taken.append(key)
	return true

# The Tonic of Rebirth (SOURCE.md, Progression): every Trait point back, to spend again; the
# start, which is their race's, stays. What the pools hold is kept within their new wholes.
func reborn() -> void:
	taken.clear()
	for pool: Vitals.Pool in [Vitals.Pool.LIFE, Vitals.Pool.GUARD, Vitals.Pool.POWER,
			Vitals.Pool.ESSENCE]:
		set_pool_lost(pool, pool_lost(pool))
	life_lost = mini(life_lost, maxi(vitals().life - 1, 0))
	pass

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

# Appends an Action to a list of at most `ACTIONS_MOST`, skipping nulls and anything already in
# it.
func _offer(found: Array[Action], one: Action) -> void:
	if one != null and not found.has(one) and found.size() < ACTIONS_MOST:
		found.append(one)
	pass
