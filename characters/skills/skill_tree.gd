class_name SkillTree
extends Resource

# The tree of skills (Roberto, November 2026: the web of principia reformulated in its
# entirety). It is the leader's alone, and its nodes are bought with Sora, each one a level.
# Ten principia stand round it, each in its wedge, across from its duality, and the Dream at
# its centre. A principium's path leads to its three skills (of movement, of the sword, of
# spell casting, by what fits it), through nodes that each give a point of one of its two
# attributes, or what that attribute raises; where two wedges meet, a bridge blends them. The
# authored part is this resource (`tree.tres`): the principia, each with its skills, and the
# bridges on the borders between neighbours (`bridges[i]` between the principia at places i
# and i + 1). Everything else, every node, where it stands and what it touches, is laid out
# here, once, from one template a wedge (`_lay_wedge()`), so a node's key never changes when
# its skill does, and a save keeps keys.
#
# A wedge, from the centre out: two nodes joining the Dream to the entry, where a Character
# of the race starts (+1 to each of the principium's attributes, free); two more, then the
# first skill; a row from border to border through it, the second and third skills on it and
# a bridge at each end; a column up from the first skill; and, for a principium that brings
# something to walk with its bearer, that bond at the column's head and its own skills past
# it. Three nodes from the entry to the first skill, five to the others, six to the column's
# head, seven to a bridge.
#
# The rules: a node is taken only when it touches one already held or the start; a skill that
# needs a feature does nothing until the skill that brings it is held; forms of one feature
# exclude each other; every node but the start costs Sora, more for each one taken
# (`cost_of()`), and the nodes taken are the level.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const PATH: String = "res://characters/skills/tree.tres"
const DREAM: StringName = &"dream"
const WEDGE_DEGREES: float = 36.0
const DREAM_RADIUS: float = 0.07
const BRIDGE_RADIUS: float = 0.5
const LIFE_SHARE: float = 0.1
const COST_BASE: int = 8
const COST_STEP: int = 4
const LEAD: int = 0
const SECOND: int = 1
const LEAD_POOL: int = 2
const SECOND_POOL: int = 3
const ENTRY: int = -1
const SKILL: int = -2
const BOND: int = -3
const BOND_SKILL: int = -4
const SKILL_SLOTS: Array[StringName] = [&"n_centre", &"n_left", &"n_right"]
const BOND_SLOTS: Array[StringName] = [&"f_left", &"f_right", &"f_top"]

# Every slot of a wedge: its name, its angle off the wedge's middle in degrees, its radius, and
# what it is: an attribute node of one of the four sorts (LEAD, SECOND, LEAD_POOL,
# SECOND_POOL), or a place for the entry, a skill, the bond or one of the bond's skills.
const SLOTS: Array[Array] = [
	[&"link_in", 0.0, 0.15, SECOND], [&"link_out", 0.0, 0.21, LEAD], [&"entry", 0.0, 0.27, ENTRY],
	[&"inner_1", 0.0, 0.33, LEAD], [&"inner_2", 0.0, 0.39, SECOND],
	[&"inner_left", -5.0, 0.42, LEAD_POOL], [&"inner_right", 5.0, 0.42, SECOND_POOL],
	[&"mid_l15", -15.0, 0.5, SECOND], [&"n_left", -12.0, 0.5, SKILL],
	[&"mid_l9", -9.0, 0.5, LEAD], [&"mid_l5", -5.0, 0.5, SECOND_POOL],
	[&"n_centre", 0.0, 0.5, SKILL], [&"mid_r5", 5.0, 0.5, LEAD_POOL],
	[&"mid_r9", 9.0, 0.5, SECOND], [&"n_right", 12.0, 0.5, SKILL], [&"mid_r15", 15.0, 0.5, LEAD],
	[&"column_1", 0.0, 0.57, LEAD], [&"column_2", 0.0, 0.63, SECOND_POOL],
	[&"gift", 0.0, 0.69, BOND],
	[&"f_left", -4.0, 0.77, BOND_SKILL], [&"f_right", 4.0, 0.77, BOND_SKILL],
	[&"f_top", 0.0, 0.83, BOND_SKILL],
]

# Which slots of a wedge touch which.
const LINKS: Array[Array] = [
	[&"link_in", &"link_out"], [&"link_out", &"entry"], [&"entry", &"inner_1"],
	[&"inner_1", &"inner_2"], [&"inner_2", &"inner_left"], [&"inner_2", &"inner_right"],
	[&"inner_2", &"n_centre"], [&"inner_left", &"mid_l9"], [&"inner_right", &"mid_r9"],
	[&"mid_l15", &"n_left"], [&"n_left", &"mid_l9"], [&"mid_l9", &"mid_l5"],
	[&"mid_l5", &"n_centre"], [&"n_centre", &"mid_r5"], [&"mid_r5", &"mid_r9"],
	[&"mid_r9", &"n_right"], [&"n_right", &"mid_r15"],
	[&"n_centre", &"column_1"], [&"column_1", &"column_2"], [&"column_2", &"gift"],
	[&"gift", &"f_left"], [&"gift", &"f_right"], [&"f_left", &"f_top"], [&"f_right", &"f_top"],
]

# -------------------------------------------------------------------------------------------------

@export var principia: Array[Principium] = []
@export var bridges: Array[Skill] = []

# -------------------------------------------------------------------------------------------------

var nodes: Dictionary[StringName, SkillNode] = {}

static var _built: SkillTree = null

# =================================================================================================
# METHODS
# =================================================================================================

# The tree, laid out once and kept.
static func tree() -> SkillTree:
	if _built == null:
		_built = load(PATH) as SkillTree
		if _built == null:
			_built = SkillTree.new()
		_built._build()
	return _built

# The node with that key, or null.
static func node(key: StringName) -> SkillNode:
	return tree().nodes.get(key, null)

# Where a Character starts: their race's principium's entry, or the Dream for the Dreamer.
static func start_of(character: Character) -> StringName:
	var home: Principium = character.principium()
	return StringName("%s/entry" % home.key) if home != null else DREAM

# Every node a Character holds: their start and every node they took that the tree still has.
static func held_by(character: Character) -> Array[SkillNode]:
	var found: Array[SkillNode] = []
	var start: SkillNode = node(start_of(character))
	if start != null:
		found.append(start)
	for key: StringName in character.taken:
		var one: SkillNode = node(key)
		if one != null and not found.has(one):
			found.append(one)
	return found

# What the next node costs someone at a level, in Sora: more for every node already taken
# (Roberto, November 2026: levels are bought with Sora on the tree). Placeholder numbers.
static func cost_of(level: int) -> int:
	return COST_BASE + COST_STEP * maxi(level, 0)

# The Sora every node up to a level cost, which the Tonic of Rebirth gives back.
static func paid_by(level: int) -> int:
	var sum: int = 0
	for rank: int in range(maxi(level, 0)):
		sum += SkillTree.cost_of(rank)
	return sum

# How many nodes a Character has taken on the tree, which is their level.
static func spent_by(character: Character) -> int:
	var count: int = 0
	for key: StringName in character.taken:
		if node(key) != null:
			count += 1
	return count

# The features the skills a Character holds have brought them (a creature, a beast, a shape).
static func features_of(character: Character) -> Array[StringName]:
	var found: Array[StringName] = []
	for one: SkillNode in held_by(character):
		if one.skill != null and not one.skill.brings.is_empty():
			found.append(one.skill.brings)
	return found

# Whether a Character may take a node now: one the tree has, not held, touching a node they
# hold, and not a form of a feature they hold another form of. What it costs is the run's to
# pay (`SaveData.buy_node()`).
static func may_take(character: Character, key: StringName) -> bool:
	var one: SkillNode = node(key)
	if one == null or one.kind == SkillNode.Kind.START:
		return false
	var held: Array[SkillNode] = held_by(character)
	if held.has(one):
		return false
	var touching: bool = false
	for other: SkillNode in held:
		if other.links.has(key):
			touching = true
			break
	if not touching:
		return false
	var form: StringName = one.skill.form_of if one.skill != null else &""
	if form.is_empty():
		return true
	for other: SkillNode in held:
		if other.skill != null and other.skill.form_of == form:
			return false
	return true

# Whether a held skill works for a Character: one that needs features works only once every
# one of them has been brought by another.
static func working(character: Character, given: Skill) -> bool:
	if given.needs.is_empty():
		return true
	var had: Array[StringName] = features_of(character)
	for wanted: StringName in given.needs:
		if not had.has(wanted):
			return false
	return true

# What the nodes a Character holds add to their attributes: their entry's and those between
# skills.
static func boost_of(character: Character) -> Attributes:
	var made: Attributes = Attributes.new()
	for one: SkillNode in held_by(character):
		if one.boost != null:
			made = made.plus(one.boost)
	return made

# Every skill a Character holds, working or not, in the order they were taken.
static func skills_of(character: Character) -> Array[Skill]:
	var found: Array[Skill] = []
	for one: SkillNode in held_by(character):
		if one.skill != null:
			found.append(one.skill)
	return found

# The keys of the skills a Character holds that work: what a walker dressed as them knows.
static func known_by(character: Character) -> Array[StringName]:
	var found: Array[StringName] = []
	for one: Skill in skills_of(character):
		if working(character, one):
			found.append(one.key)
	return found

# Every passive the nodes a Character holds give: Life and Energy from the nodes between
# skills, and what their working skills bring to walk with them.
static func passives_of(character: Character) -> Array[Passive]:
	var found: Array[Passive] = []
	for one: SkillNode in held_by(character):
		if one.pool_gift != null:
			found.append(one.pool_gift)
		if one.skill != null and one.skill.passive != null and working(character, one.skill):
			found.append(one.skill.passive)
	return found

# What the skills a Character holds, and that work, change about the spells they cast.
static func spell_modifiers_of(character: Character) -> Array[SpellModifier]:
	var found: Array[SpellModifier] = []
	for one: Skill in skills_of(character):
		if one.spell_modifier != null and working(character, one):
			found.append(one.spell_modifier)
	return found

# What the skills a Character holds, and that work, change about the sword's swings, as one.
static func sword_of(character: Character) -> SwordSkill:
	var roll: Array[SwordSkill] = []
	for one: Skill in skills_of(character):
		if one.sword != null and working(character, one):
			roll.append(one.sword)
	return SwordSkill.merged(roll)

# The ten principia as they are always listed (Principium.order), which is not the order they
# stand in round the ring.
static func listed() -> Array[Principium]:
	var found: Array[Principium] = tree().principia.duplicate()
	found.sort_custom(func(one: Principium, other: Principium) -> bool:
			return one.order < other.order)
	return found

# A point at an angle (0 at the top, on clockwise) and a radius of the tree.
static func polar(angle: float, radius: float) -> Vector2:
	return Vector2(sin(angle), -cos(angle)) * radius

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Lays the whole tree out: the Dream, every wedge, and the bridges between them.
func _build() -> void:
	nodes.clear()
	_lay_dream()
	for one: Principium in principia:
		_lay_wedge(one)
	for index: int in range(bridges.size()):
		_lay_bridge(index)
	pass

# The Dream: its start at the centre, and four nodes in a ring round it, one an attribute.
func _lay_dream() -> void:
	var start: SkillNode = _add(DREAM, SkillNode.Kind.START, null, Vector2.ZERO)
	var ring: Array[StringName] = []
	for kind: Attributes.Kind in Attributes.NAMES:
		var key: StringName = StringName("dream/%s" % String(Attributes.NAMES[kind]).to_lower())
		var angle: float = deg_to_rad(45.0 + 90.0 * float(kind))
		var made: SkillNode = _add(key, SkillNode.Kind.DREAM, null, SkillTree.polar(angle,
				DREAM_RADIUS))
		made.boost = Attributes.new().shifted(kind, 1)
		_link(start.key, key)
		ring.append(key)
	for index: int in range(ring.size()):
		_link(ring[index], ring[(index + 1) % ring.size()])
	pass

# One principium's wedge, from the template: every slot a node, every link made, its skills,
# its bond and the bond's skills put in their places (a place with none is an attribute node,
# and a bond's place with none is left out), and the wedge joined to the Dream's nodes nearest
# it.
func _lay_wedge(home: Principium) -> void:
	var middle: float = WEDGE_DEGREES * float(home.place)
	for slot: Array in SLOTS:
		var name: StringName = slot[0]
		var sort: int = slot[3]
		var given: Skill = _slot_skill(name, home)
		if sort == BOND_SKILL and given == null:
			continue
		var kind: SkillNode.Kind = SkillNode.Kind.ENTRY if sort == ENTRY \
				else (SkillNode.Kind.SKILL if given != null else SkillNode.Kind.MINOR)
		var at: Vector2 = SkillTree.polar(deg_to_rad(middle + float(slot[1])), float(slot[2]))
		var made: SkillNode = _add(StringName("%s/%s" % [home.key, name]), kind, home, at)
		made.skill = given
		if sort == ENTRY:
			made.boost = Attributes.new().shifted(home.lead, 1).shifted(home.second, 1)
		elif given == null:
			_minor(made, home, sort if sort >= 0 else LEAD)
	for pair: Array in LINKS:
		_link(StringName("%s/%s" % [home.key, pair[0]]), StringName("%s/%s" % [home.key,
				pair[1]]))
	var inward: StringName = StringName("%s/link_in" % home.key)
	for kind: Attributes.Kind in Attributes.NAMES:
		var dream_angle: float = 45.0 + 90.0 * float(kind)
		var gap: float = absf(wrapf(dream_angle - middle, -180.0, 180.0))
		if gap <= 45.0:
			_link(inward, StringName("dream/%s" % String(Attributes.NAMES[kind]).to_lower()))
	pass

# The skill that stands in a slot of a wedge, or null: the principium's skills in the skill
# slots in order, its bond at the column's head, and the bond's own skills past it.
func _slot_skill(name: StringName, home: Principium) -> Skill:
	if name == &"gift":
		return home.bond
	var at: int = SKILL_SLOTS.find(name)
	if at >= 0:
		return home.skills[at] if at < home.skills.size() else null
	at = BOND_SLOTS.find(name)
	if at >= 0:
		return home.bond_skills[at] if at < home.bond_skills.size() else null
	return null

# Makes a node an attribute node of one sort: +1 to the principium's lead or second
# attribute, or what that attribute raises where it raises something of its own (Strength a
# tenth more Life, Dexterity a charge of Energy); Intellect and Psyche raise nothing of their
# own, so theirs is a point of the attribute.
func _minor(made: SkillNode, home: Principium, sort: int) -> void:
	var kind: Attributes.Kind = home.lead if sort in [LEAD, LEAD_POOL] else home.second
	var pooled: bool = sort in [LEAD_POOL, SECOND_POOL] \
			and kind in [Attributes.Kind.STRENGTH, Attributes.Kind.DEXTERITY]
	if not pooled:
		made.boost = Attributes.new().shifted(kind, 1)
		return
	var pool: Passive = Passive.new()
	if kind == Attributes.Kind.STRENGTH:
		pool.life_share = LIFE_SHARE
	else:
		pool.energy_bonus = 1
	made.pool_gift = pool
	pass

# The bridge on the border between the principia at places `index` and `index + 1`, joining the
# outermost nodes of their rows.
func _lay_bridge(index: int) -> void:
	var left: Principium = _at_place(index)
	var right: Principium = _at_place((index + 1) % 10)
	if left == null or right == null or bridges[index] == null:
		return
	var angle: float = deg_to_rad(WEDGE_DEGREES * (float(index) + 0.5))
	var made: SkillNode = _add(StringName("bridge/%s" % bridges[index].key),
			SkillNode.Kind.BRIDGE, left, SkillTree.polar(angle, BRIDGE_RADIUS))
	made.skill = bridges[index]
	_link(made.key, StringName("%s/mid_r15" % left.key))
	_link(made.key, StringName("%s/mid_l15" % right.key))
	pass

# The principium standing at one place of the ring, or null.
func _at_place(place: int) -> Principium:
	for one: Principium in principia:
		if one.place == place:
			return one
	return null

# Adds one node.
func _add(key: StringName, kind: SkillNode.Kind, home: Principium, at: Vector2) -> SkillNode:
	var made: SkillNode = SkillNode.new()
	made.key = key
	made.kind = kind
	made.principium = home
	made.at = at
	nodes[key] = made
	return made

# Joins two nodes, both ways, when both are there.
func _link(first: StringName, second: StringName) -> void:
	if not nodes.has(first) or not nodes.has(second):
		return
	if not nodes[first].links.has(second):
		nodes[first].links.append(second)
	if not nodes[second].links.has(first):
		nodes[second].links.append(first)
	pass
