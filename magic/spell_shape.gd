class_name SpellShape
extends Resource

# How a spell is cast (Roberto, November 2026: a spell has a Shape, set by the player at its
# base, in place of the Principia deciding its form and range; after the forms of his
# prototype): a bolt, a beam, a wave, a circle round the caster, a glyph set on the ground. A
# file a shape (`magic/shapes/<key>.tres`), found by its key, with its numbers as exports and
# its behaviour in its own script (`world/magic/shapes/`), which overrides the hooks below: a
# new shape is a new file and a line of `ORDER`, and nothing here or in the spell's body is
# edited for it. The hooks are handed the body out in the world as a plain node, as this file
# knows nothing of the world.
#
# A shape says three things. **How several of it stand** (`arrange()`): bolts fan, circles
# stand round the caster, glyphs lie in a row, which is what Divergence means to each. **What
# one of it does** (`begin()`, `advance()`, `on_hit()`, `end()`). **How it comes back**, when
# a step has it do so (`turn_back()`, `come_back()`); one with no way of its own strikes once
# more where it is. Every name and number is a placeholder of mine for Roberto.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const PATH: String = "res://magic/shapes/%s.tres"
const ORDER: Array[StringName] = [&"bolt", &"beam", &"wave", &"circle", &"glyph"]
const FIRST: StringName = &"bolt"

# -------------------------------------------------------------------------------------------------

@export var key: StringName = &""
@export var display_name: String = ""
@export_multiline var line: String = ""
@export var mark: Texture2D = null
@export var look: StringName = &""
@export var weight: float = 0.0

# -------------------------------------------------------------------------------------------------

@export var share: float = 1.0
@export var radius: float = 1.0
@export var reach: float = 0.0
@export var speed: float = 0.0
@export var time: float = 0.0
@export var spread: float = 15.0

# =================================================================================================
# METHODS
# =================================================================================================

# The shape of a key, or null when there is none.
static func find(wanted: StringName) -> SpellShape:
	var path: String = PATH % wanted
	return load(path) as SpellShape if ResourceLoader.exists(path) else null

# The shapes a mage may choose from, in the order they are shown.
static func listed() -> Array[SpellShape]:
	var found: Array[SpellShape] = []
	for wanted: StringName in ORDER:
		var one: SpellShape = find(wanted)
		if one != null:
			found.append(one)
	return found

# =================================================================================================
# HOOKS
# =================================================================================================

# Where the nth of several of it stands and which way it heads, given where the spell comes
# from (`origin`: a point at the middle of whoever casts it, facing the way they face, or the
# point the part before it ended at) and what it is aimed at, if anything.
func arrange(_part: SpellPart, _index: int, origin: Transform3D, _aim: Node3D) -> Transform3D:
	return origin

# How large the look of one of it is drawn, for a part: the scale its form is given, out in
# the world and in the spell's picture alike.
func form_size(part: SpellPart) -> Vector3:
	return Vector3.ONE * part.size

# How far the look of one of it reaches from its middle, each way of its own, for a part:
# what a picture of the spell must hold of it.
func form_reach(part: SpellPart) -> Vector3:
	return form_size(part)

# Where the middle of the look of one of it lies, from where it stands, for a part.
func form_middle(_part: SpellPart) -> Vector3:
	return Vector3.ZERO

# One of it begins, on its body, where it was arranged.
func begin(_body: Node3D) -> void:
	pass

# One physics tick of it; true once what it does is done.
func advance(_body: Node3D, _delta: float) -> bool:
	return true

# A blow of its body's landed on a hurt box.
func on_hit(_body: Node3D, _hurt: Area3D) -> void:
	pass

# It turns to come back the way it came; false when it has no way of its own, and its body
# has it strike once more where it is.
func turn_back(_body: Node3D) -> bool:
	return false

# One physics tick of its way back; true once it is back.
func come_back(_body: Node3D, _delta: float) -> bool:
	return true

# It is over, or its body is ending in the middle of it.
func end(_body: Node3D) -> void:
	pass
