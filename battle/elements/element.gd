class_name Element
extends Resource

# One of the ten elements. Applied to a unit, an element leaves stacks of a Condition of its own
# name, and what those stacks do is the element's effect (GAME.md, Elements). The stacks live on
# the Entity (Entity.stacks); how two elements meet is the reaction table (ElementReactions).

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Effect { EARTH, WATER, FIRE, AIR, BOLT, POISON, BRAMBLE, BLOOD, DARK, LIGHT }

const KEYS: Array[StringName] = [&"earth", &"water", &"fire", &"air", &"bolt", &"poison",
		&"bramble", &"blood", &"dark", &"light"]
const FOLDER: String = "res://battle/elements/%s.tres"

# -------------------------------------------------------------------------------------------------

@export var key: StringName = &""
@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var tint: Color = Color(1.0, 1.0, 1.0)
@export var effect: Effect = Effect.EARTH

# -------------------------------------------------------------------------------------------------

@export var bane: bool = true
@export var decay: int = 1
@export var worth: float = 4.0
@export var attribute: Attributes.Kind = Attributes.Kind.STRENGTH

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

# An element's display name, falling back to the key capitalised.
static func named(wanted: StringName) -> String:
	var found: Element = Element.of(wanted)
	return found.display_name if found != null else String(wanted).capitalize()
