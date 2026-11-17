class_name SpellElement
extends Resource

# The element of a spell: what it is made of besides Rún, set by the mage at the spell's base
# (Roberto, November 2026, after the elements of his prototype, which are SOURCE.md's ten:
# Earth, Water, Fire, Air, Bolt, Poison, Bramble, Blood, Dark and Light). A file an element
# (`magic/elements/<key>.tres`), found by its key; a spell of none is pure Rún (`regular`),
# which is gold and does nothing but its blow.
#
# An element is two things. **What the spell looks like**: three tones (a core, a body, and a
# contrast tone darker than the ground, which is what makes a light colour show on the white
# sand), the light it throws on the world, and a layer of its own over every form the spell
# takes (`flourish`: the forks that crackle over a bolt of lightning). Its tones colour the
# spell's shell and trail; **the spell's heart stays the gold of Rún whatever its element**
# (Effect.heart()). **What it does**: a modifier of its own (`effect`), read as a ring's or a
# skill's is, so that an element arcs, gives Life back or leaves a status on a foe by the
# same fields those do and nothing branches on an element's key. What it adds to a spell's
# price is its `price`, in Sora (Spell.price(); pure Rún adds none). Every name, colour and
# number here is a placeholder of mine for Roberto to rewrite.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const PATH: String = "res://magic/elements/%s.tres"
const NONE: StringName = &"regular"
const ORDER: Array[StringName] = [&"regular", &"earth", &"water", &"fire", &"air", &"bolt",
		&"poison", &"bramble", &"blood", &"dark", &"light"]

# -------------------------------------------------------------------------------------------------

@export var key: StringName = &""
@export var display_name: String = ""
@export_multiline var line: String = ""
@export var mark: Texture2D = null

# -------------------------------------------------------------------------------------------------

@export var core: Color = Color.WHITE
@export var body: Color = Color.WHITE
@export var shade: Color = Color.BLACK
@export var light: Color = Color.WHITE
@export var flourish: PackedScene = null

# -------------------------------------------------------------------------------------------------

@export var effect: SpellModifier = null
@export var price: int = 4

# =================================================================================================
# METHODS
# =================================================================================================

# The element of a key, pure Rún for no key at all, or null when there is none of that key.
static func find(wanted: StringName) -> SpellElement:
	var path: String = PATH % (wanted if not wanted.is_empty() else NONE)
	return load(path) as SpellElement if ResourceLoader.exists(path) else null

# The elements a mage may choose from, in the order they are shown, pure Rún first.
static func listed() -> Array[SpellElement]:
	var found: Array[SpellElement] = []
	for wanted: StringName in ORDER:
		var one: SpellElement = find(wanted)
		if one != null:
			found.append(one)
	return found

# Whether this is no element at all: pure Rún.
func plain() -> bool:
	return key == NONE
