class_name Element
extends Resource

# One of the ten elements (GAME.md, Elements). Laid on a combatant, an element leaves stacks of
# itself, at most STACK_CAP; a dose that would take it past that bursts every stack there and
# every stack laid, however many: a blow (or, for Light, a mend) that grows as a triangular number
# of the stacks burst, and the element's Condition at a level of that many, on the target or on
# whoever set the burst off. The stacks live on the Entity (Entity.stacks), in the order they were
# first laid, which is the order they burst in (ElementBrew).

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
@export var attribute: Attributes.Kind = Attributes.Kind.STRENGTH
@export var condition: Condition = null
@export var to_burster: bool = false
@export var heals: bool = false
@export var bane: bool = true
@export var worth: float = 4.0

# -------------------------------------------------------------------------------------------------

static var _found: Dictionary[StringName, Element] = {}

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

# What one burst of this element deals (or, for Light, heals) before Guard: the triangular number
# of the stacks burst times the burster's unit (their attribute for this element, halved), half
# again more for each burst before it that the same Action set off on the same target.
func burst_amount(burster: Entity, stacks: int, chained: int) -> int:
	var unit: int = maxi(roundi(float(burster.score(attribute)) * BURST_SHARE), 1) \
			if burster != null else 1
	return roundi(float(Element.triangular(stacks) * unit) * pow(1.0 + CHAIN_STEP, chained))
