class_name TraitWeb
extends Resource

# The web of principia (SOURCE.md, The web of principia): one web of Traits shared by everyone,
# laid out in a circle like the passive tree of Path of Exile, the ten principia standing round
# it each in its wedge, across from its duality, and the Dream at its centre. The authored part
# is this resource (`web.tres`): the principia, each with its gift, notables and keystones, and
# the bridges on the borders between neighbours (`bridges[i]` between the principia at places i
# and i + 1). Everything else — every node, where it stands and what it touches — is laid out
# here, once, from one template a wedge (`_lay_wedge()`), so a node's key never changes when its
# Trait does, and a save keeps keys.
#
# A wedge, from the centre out: two minors joining the Dream to the entry, where the race's two
# characters start (+1 to each of the principium's attributes, free); an inner row; a middle row
# from border to border, a bridge at each end; a column up to the gift; an outer row on either
# side of it; the keystones on the rim; and, for a principium with a feature, a cluster past the
# gift where that feature's Traits lie. About three points from the entry to the first notable,
# six to the gift, eight to ten to a keystone, six or seven to a bridge, nine to the first
# notable across the Dream.
#
# The rules (SOURCE.md): a node is taken only when it touches one already taken or the
# character's start; a Trait that needs a feature does nothing until that feature's gift is
# taken; forms of one feature exclude each other; every node but the start costs Sora, more
# for each one taken (`cost_of()`), and the nodes taken are the level.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const PATH: String = "res://characters/web/web.tres"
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
const NOTABLE_SLOTS: Array[StringName] = [&"n_centre", &"n_inner", &"n_left", &"n_right",
		&"n_outer_left", &"n_outer_right"]
const FEATURE_SLOTS: Array[StringName] = [&"f_left", &"f_right", &"f_top"]

# Every slot of a wedge: its name, its angle off the wedge's middle in degrees, its radius, and
# what it is: a minor of one of the four sorts (LEAD, SECOND, LEAD_POOL, SECOND_POOL), or a
# place for the entry, a notable, the gift or a keystone.
const SLOTS: Array[Array] = [
	[&"link_in", 0.0, 0.15, SECOND], [&"link_out", 0.0, 0.21, LEAD], [&"entry", 0.0, 0.27, -1],
	[&"inner_1", 0.0, 0.33, LEAD], [&"inner_2", 0.0, 0.39, SECOND],
	[&"inner_left", -5.0, 0.42, LEAD_POOL], [&"n_inner", 5.0, 0.42, -2],
	[&"mid_l15", -15.0, 0.5, SECOND], [&"n_left", -12.0, 0.5, -2], [&"mid_l9", -9.0, 0.5, LEAD],
	[&"mid_l5", -5.0, 0.5, SECOND_POOL], [&"n_centre", 0.0, 0.5, -2],
	[&"mid_r5", 5.0, 0.5, LEAD_POOL], [&"mid_r9", 9.0, 0.5, SECOND], [&"n_right", 12.0, 0.5, -2],
	[&"mid_r15", 15.0, 0.5, LEAD],
	[&"column_1", 0.0, 0.57, LEAD], [&"column_2", 0.0, 0.63, SECOND_POOL],
	[&"gift", 0.0, 0.69, -3],
	[&"out_l12", -12.0, 0.69, SECOND], [&"n_outer_left", -9.0, 0.69, -2],
	[&"out_l5", -5.0, 0.69, LEAD], [&"out_r5", 5.0, 0.69, SECOND],
	[&"n_outer_right", 9.0, 0.69, -2], [&"out_r12", 12.0, 0.69, LEAD],
	[&"out_r15", 15.0, 0.73, SECOND_POOL],
	[&"rim_1", -9.0, 0.76, LEAD_POOL], [&"rim_2", -9.0, 0.82, SECOND],
	[&"key_left", -9.0, 0.9, -4], [&"key_right", 15.0, 0.9, -4],
	[&"f_left", -4.0, 0.77, -5], [&"f_right", 4.0, 0.77, -5], [&"f_top", 0.0, 0.83, -5],
	[&"key_feature", 0.0, 0.91, -4],
]

# Which slots of a wedge touch which.
const LINKS: Array[Array] = [
	[&"link_in", &"link_out"], [&"link_out", &"entry"], [&"entry", &"inner_1"],
	[&"inner_1", &"inner_2"], [&"inner_2", &"inner_left"], [&"inner_2", &"n_inner"],
	[&"inner_2", &"n_centre"], [&"inner_left", &"mid_l9"], [&"n_inner", &"mid_r9"],
	[&"mid_l15", &"n_left"], [&"n_left", &"mid_l9"], [&"mid_l9", &"mid_l5"],
	[&"mid_l5", &"n_centre"], [&"n_centre", &"mid_r5"], [&"mid_r5", &"mid_r9"],
	[&"mid_r9", &"n_right"], [&"n_right", &"mid_r15"],
	[&"n_centre", &"column_1"], [&"column_1", &"column_2"], [&"column_2", &"gift"],
	[&"out_l12", &"n_outer_left"], [&"n_outer_left", &"out_l5"], [&"out_l5", &"gift"],
	[&"gift", &"out_r5"], [&"out_r5", &"n_outer_right"], [&"n_outer_right", &"out_r12"],
	[&"out_r12", &"out_r15"], [&"n_left", &"out_l12"],
	[&"mid_l9", &"n_outer_left"], [&"mid_r9", &"n_outer_right"],
	[&"n_outer_left", &"rim_1"], [&"rim_1", &"rim_2"], [&"rim_2", &"key_left"],
	[&"out_r15", &"key_right"],
	[&"gift", &"f_left"], [&"gift", &"f_right"], [&"f_left", &"f_top"], [&"f_right", &"f_top"],
	[&"f_top", &"key_feature"], [&"f_left", &"key_feature"], [&"f_right", &"key_feature"],
]

# -------------------------------------------------------------------------------------------------

@export var principia: Array[Principium] = []
@export var bridges: Array[WebTrait] = []

# -------------------------------------------------------------------------------------------------

var nodes: Dictionary[StringName, WebNode] = {}

static var _built: TraitWeb = null

# =================================================================================================
# METHODS
# =================================================================================================

# The web, laid out once and kept.
static func web() -> TraitWeb:
	if _built == null:
		_built = load(PATH) as TraitWeb
		if _built == null:
			_built = TraitWeb.new()
		_built._build()
	return _built

# The node with that key, or null.
static func node(key: StringName) -> WebNode:
	return web().nodes.get(key, null)

# Where a Character starts: their race's principium's entry, or the Dream for the Dreamer.
static func start_of(character: Character) -> StringName:
	var home: Principium = character.principium()
	return StringName("%s/entry" % home.key) if home != null else DREAM

# Every node a Character holds: their start and every node they took that the web still has.
static func held_by(character: Character) -> Array[WebNode]:
	var found: Array[WebNode] = []
	var start: WebNode = node(start_of(character))
	if start != null:
		found.append(start)
	for key: StringName in character.taken:
		var one: WebNode = node(key)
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
		sum += TraitWeb.cost_of(rank)
	return sum

# How many nodes a Character has taken on the web, which is their level.
static func spent_by(character: Character) -> int:
	var count: int = 0
	for key: StringName in character.taken:
		if node(key) != null:
			count += 1
	return count

# The features a Character's gifts have brought them (a creature, a shape, a beast, a decoy).
static func features_of(character: Character) -> Array[StringName]:
	var found: Array[StringName] = []
	for one: WebNode in held_by(character):
		if one.trait_given != null and not one.trait_given.brings.is_empty():
			found.append(one.trait_given.brings)
	return found

# Whether a Character may take a node now: one the web has, not held, touching a node they hold,
# and not a form of a feature they hold another form of. What it costs is the run's to pay
# (`SaveData.buy_node()`).
static func may_take(character: Character, key: StringName) -> bool:
	var one: WebNode = node(key)
	if one == null or one.kind == WebNode.Kind.START:
		return false
	var held: Array[WebNode] = held_by(character)
	if held.has(one):
		return false
	var touching: bool = false
	for other: WebNode in held:
		if other.links.has(key):
			touching = true
			break
	if not touching:
		return false
	var form: StringName = one.trait_given.form_of if one.trait_given != null else &""
	if form.is_empty():
		return true
	for other: WebNode in held:
		if other.trait_given != null and other.trait_given.form_of == form:
			return false
	return true

# Whether a held Trait works for a Character: one that needs features works only once every one
# of them has been brought by a gift.
static func working(character: Character, given: WebTrait) -> bool:
	if given.needs.is_empty():
		return true
	var had: Array[StringName] = features_of(character)
	for wanted: StringName in given.needs:
		if not had.has(wanted):
			return false
	return true

# What the nodes a Character holds add to their attributes: their entry's and their minors'.
static func boost_of(character: Character) -> Attributes:
	var made: Attributes = Attributes.new()
	for one: WebNode in held_by(character):
		if one.boost != null:
			made = made.plus(one.boost)
	return made

# Every passive the nodes a Character holds give: their minors' pools and their working Traits'.
static func passives_of(character: Character) -> Array[Passive]:
	var found: Array[Passive] = []
	for one: WebNode in held_by(character):
		if one.pool_gift != null:
			found.append(one.pool_gift)
		if one.trait_given != null and one.trait_given.passive != null \
				and working(character, one.trait_given):
			found.append(one.trait_given.passive)
	return found

# The ten principia as they are always listed (Principium.order), which is not the order they
# stand in round the ring.
static func listed() -> Array[Principium]:
	var found: Array[Principium] = web().principia.duplicate()
	found.sort_custom(func(one: Principium, other: Principium) -> bool:
			return one.order < other.order)
	return found

# What the Traits a Character holds, and that work, change about the spells they cast.
static func spell_modifiers_of(character: Character) -> Array[SpellModifier]:
	var found: Array[SpellModifier] = []
	for one: WebNode in held_by(character):
		if one.trait_given != null and one.trait_given.spell_modifier != null \
				and working(character, one.trait_given):
			found.append(one.trait_given.spell_modifier)
	return found

# Every Trait a Character holds, working or not, in the order they were taken.
static func traits_of(character: Character) -> Array[WebTrait]:
	var found: Array[WebTrait] = []
	for one: WebNode in held_by(character):
		if one.trait_given != null:
			found.append(one.trait_given)
	return found

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Lays the whole web out: the Dream, every wedge, and the bridges between them.
func _build() -> void:
	nodes.clear()
	_lay_dream()
	for one: Principium in principia:
		_lay_wedge(one)
	for index: int in range(bridges.size()):
		_lay_bridge(index)
	pass

# The Dream: its start at the centre, and its four minors in a ring round it, one an attribute.
func _lay_dream() -> void:
	var start: WebNode = _add(DREAM, WebNode.Kind.START, null, Vector2.ZERO)
	var ring: Array[StringName] = []
	for kind: Attributes.Kind in Attributes.NAMES:
		var key: StringName = StringName("dream/%s" % String(Attributes.NAMES[kind]).to_lower())
		var angle: float = deg_to_rad(45.0 + 90.0 * float(kind))
		var made: WebNode = _add(key, WebNode.Kind.DREAM, null, TraitWeb.polar(angle,
				DREAM_RADIUS))
		made.boost = Attributes.new().shifted(kind, 1)
		_link(start.key, key)
		ring.append(key)
	for index: int in range(ring.size()):
		_link(ring[index], ring[(index + 1) % ring.size()])
	pass

# One principium's wedge, from the template: every slot a node, every link made, the notables,
# the gift, the keystones and the feature's Traits put in their places, and the wedge joined to
# the Dream minors nearest it.
func _lay_wedge(home: Principium) -> void:
	var middle: float = WEDGE_DEGREES * float(home.place)
	var regular: Array[WebTrait] = []
	var featured: Array[WebTrait] = []
	for one: WebTrait in home.notables:
		if one != null:
			(regular if one.needs.is_empty() else featured).append(one)
	var keys_plain: Array[WebTrait] = []
	var key_featured: WebTrait = null
	for one: WebTrait in home.keystones:
		if one != null and not one.needs.is_empty() and key_featured == null:
			key_featured = one
		elif one != null:
			keys_plain.append(one)
	for slot: Array in SLOTS:
		var name: StringName = slot[0]
		var sort: int = slot[3]
		var given: WebTrait = _slot_trait(name, regular, featured, keys_plain, key_featured, home)
		if sort == -5 and given == null:
			continue
		if sort == -4 and given == null:
			continue
		var kind: WebNode.Kind = _slot_kind(sort, given)
		var at: Vector2 = TraitWeb.polar(deg_to_rad(middle + float(slot[1])), float(slot[2]))
		var made: WebNode = _add(StringName("%s/%s" % [home.key, name]), kind, home, at)
		made.trait_given = given
		if sort == -1:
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

# The Trait that stands in a slot of a wedge, or null: the notables without a feature in the
# notable slots in order, those with one in the feature slots past the gift, the gift, and the
# keystones (one that needs the feature past the feature's Traits).
func _slot_trait(name: StringName, regular: Array[WebTrait], featured: Array[WebTrait],
		keys_plain: Array[WebTrait], key_featured: WebTrait, home: Principium) -> WebTrait:
	if name == &"gift":
		return home.gift
	var at: int = NOTABLE_SLOTS.find(name)
	if at >= 0:
		return regular[at] if at < regular.size() else null
	at = FEATURE_SLOTS.find(name)
	if at >= 0:
		return featured[at] if at < featured.size() else null
	match name:
		&"key_left":
			return keys_plain[0] if not keys_plain.is_empty() else null
		&"key_right":
			return keys_plain[1] if keys_plain.size() > 1 else null
		&"key_feature":
			return key_featured
	return null

# What kind of node a slot makes: by its sort, and a notable slot with no Trait left for it is a
# minor.
func _slot_kind(sort: int, given: WebTrait) -> WebNode.Kind:
	match sort:
		-1:
			return WebNode.Kind.ENTRY
		-2:
			return WebNode.Kind.NOTABLE if given != null else WebNode.Kind.MINOR
		-3:
			return WebNode.Kind.GIFT if given != null else WebNode.Kind.MINOR
		-4:
			return WebNode.Kind.KEYSTONE
		-5:
			return WebNode.Kind.NOTABLE
	return WebNode.Kind.MINOR

# Makes a node a minor of one sort: +1 to the principium's lead or second attribute, or what
# that attribute raises where it raises a pool (Strength a tenth more Life, Dexterity a charge
# of Energy); Intellect and Psyche raise no pool, so theirs is a point of the attribute.
func _minor(made: WebNode, home: Principium, sort: int) -> void:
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
# outermost nodes of their middle rows.
func _lay_bridge(index: int) -> void:
	var left: Principium = _at_place(index)
	var right: Principium = _at_place((index + 1) % 10)
	if left == null or right == null or bridges[index] == null:
		return
	var angle: float = deg_to_rad(WEDGE_DEGREES * (float(index) + 0.5))
	var made: WebNode = _add(StringName("bridge/%s" % bridges[index].key), WebNode.Kind.BRIDGE,
			left, TraitWeb.polar(angle, BRIDGE_RADIUS))
	made.trait_given = bridges[index]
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
func _add(key: StringName, kind: WebNode.Kind, home: Principium, at: Vector2) -> WebNode:
	var made: WebNode = WebNode.new()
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

# A point at an angle (0 at the top, on clockwise) and a radius of the web.
static func polar(angle: float, radius: float) -> Vector2:
	return Vector2(sin(angle), -cos(angle)) * radius
