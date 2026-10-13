class_name Element
extends Resource

# One of the ten elements (GAME.md, Elements). Laid on an enemy, an element leaves stacks of
# itself, at most STACK_CAP; a dose that would take it past that bursts every stack there and
# every stack laid, however many: a blow that grows as a triangular number of the stacks burst
# (Light's burst heals whoever set it off instead), and the element's Condition at a level of
# that many. Who wears that Condition follows its nature and nothing else: a boon goes to
# whoever set the burst off, a harm to whoever burst (`boon()`). The stacks live on the Entity
# (Entity.stacks), in the order they were first laid, which is the order they burst in
# (ElementBrew).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const KEYS: Array[StringName] = [&"earth", &"water", &"fire", &"air", &"bolt", &"poison",
		&"bramble", &"blood", &"dark", &"light"]
const FOLDER: String = "res://battle/elements/%s.tres"
const STACK_CAP: int = 3
const BURST_SHARE: float = 0.5
const CHAIN_STEP: float = 0.5

# -------------------------------------------------------------------------------------------------

@export var key: StringName = &""
@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var tint: Color = Color(1.0, 1.0, 1.0)
@export var icon: Texture2D = null
@export var attribute: Attributes.Kind = Attributes.Kind.STRENGTH
@export var condition: Condition = null
@export var heals: bool = false
@export var worth: float = 4.0

# -------------------------------------------------------------------------------------------------

static var _found: Dictionary[StringName, Element] = {}
static var _harms: Array[Condition] = []

# =================================================================================================
# METHODS
# =================================================================================================

# The element resource with that key, or null, each looked up once and kept: a load() of a
# resource already in memory still costs a tenth of a millisecond, and the planner asks thousands
# of times a turn.
static func of(wanted: StringName) -> Element:
	if _found.has(wanted):
		return _found[wanted]
	var path: String = FOLDER % wanted
	var found: Element = null
	if not wanted.is_empty() and ResourceLoader.exists(path):
		found = load(path) as Element
	_found[wanted] = found
	return found

# Whether a Condition is one of the harms the elements leave (Fracture, Blaze, Spark, Miasma,
# Entanglement, Night), and not a boon or a Condition of some other kind.
static func is_harm(worn: Condition) -> bool:
	if _harms.is_empty():
		for each: StringName in KEYS:
			var kind: Element = Element.of(each)
			if kind != null and kind.condition != null and not kind.boon():
				_harms.append(kind.condition)
	return _harms.has(worn)

# An element's display name in the player's language, falling back to the key capitalised.
static func named(wanted: StringName) -> String:
	var found: Element = Element.of(wanted)
	return tr_of(found.display_name) if found != null else String(wanted).capitalize()

# A word in the player's language, from a static function, where tr() cannot be reached.
static func tr_of(word: String) -> String:
	return String(TranslationServer.translate(word))

# The triangular number of a count of stacks: 4 comes to 10, 5 to 15, 6 to 21.
static func triangular(stacks: int) -> int:
	@warning_ignore("integer_division")
	return stacks * (stacks + 1) / 2

# -------------------------------------------------------------------------------------------------

# Whether the Condition this bursts into is a boon, which goes to whoever set the burst off, and
# not a harm, which goes to whoever burst.
func boon() -> bool:
	return condition != null and not condition.bane

# What one burst of this element deals (or, for Light, heals its burster) before Guard meets
# it: the triangular number of the stacks burst times the burster's unit (half the attribute
# driving the Action that set it off, `driver`, or this element's own for what no Action set
# off, -1), half again more for each burst before it that the same Action set off on the same
# target (double, for a burster whose chains run harder: Chain).
func burst_amount(burster: Entity, stacks: int, chained: int, driver: int = -1) -> int:
	var kind: Attributes.Kind = attribute if driver < 0 else driver as Attributes.Kind
	var unit: int = maxi(roundi(float(burster.score(kind)) * BURST_SHARE), 1) \
			if burster != null else 1
	var chain: float = 1.0 + CHAIN_STEP
	if burster != null and burster.gift().chain_factor > 0.0:
		chain = burster.gift().chain_factor
	return roundi(float(Element.triangular(stacks) * unit) * pow(chain, chained))
