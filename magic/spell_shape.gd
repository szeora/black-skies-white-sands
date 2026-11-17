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
# A shape says these things. **How several of it stand** (`arrange()`): bolts fan, circles
# stand round the caster, glyphs lie in a row, which is what Divergence means to each, and
# **where several close on one point** (`meeting_point()`, `meeting_ahead()`), which is what
# Convergence means. **What one of it does** (`begin()`, `advance()`, `on_hit()`, `end()`),
# and where it ends (`end_point()`). **How it comes back**, when a step has it do so
# (`turn_back()`, `come_back()`); one with no way of its own strikes once more where it is.
# **How it stays**, when a step has it do so (`stay()`, `strike_on()`); one with no way of its
# own stays as a field. **What it is drawn as** in the spell's picture (`pieces()`). Every hook
# acts on what the spell is at that point, so a step always builds on what is there (Roberto,
# November 2026). A shape that is **held** (`held`: the beam; Roberto, November 2026) roots
# its caster in a casting pose for as long as it lasts, and is turned with the camera by no more
# than `turn` degrees a second (ActionCast). What it adds to a spell's price is its `price`, in
# Sora (Spell.price()). Every name and number is a placeholder of mine for Roberto.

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
@export var held: bool = false
@export var turn: float = 0.0
@export var meet: float = 0.6
@export var price: int = 8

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

# Every piece the nth of several of it is drawn as, from where the spell comes: where each
# stands and how large, as the spell's picture draws it. One piece where its shape stands it,
# as large as its look, unless the shape draws one of it in more (a beam that bends).
func pieces(part: SpellPart, index: int, origin: Transform3D) -> Array[Transform3D]:
	var at: Transform3D = arrange(part, index, origin, null)
	return [Transform3D(at.basis * Basis.from_scale(form_size(part)), at.origin)]

# How far ahead of where they come from several of it meet, for the one they become to begin
# there when it is held from the hand (a beam); nothing for a shape that is not.
func meeting_ahead(_part: SpellPart) -> float:
	return 0.0

# Where several of it close on one point (Convergence), given where they come from and what the
# spell was cast at: where they stand round, unless the shape says otherwise.
func meeting_point(_part: SpellPart, origin: Transform3D, _aim: Node3D) -> Vector3:
	return origin.origin

# Where one of it ends, on its body, for what it ends in to be made there: where the body is,
# unless the shape says otherwise (a beam's tip).
func end_point(body: Node3D) -> Vector3:
	return body.global_position

# Whether one of it that stays on (Perpetuity) stays as itself, its own way, rather than as a
# field round where it is: what its body and the spell's picture both go by.
func stays_as_itself() -> bool:
	return false

# One of it stays on where it is (Perpetuity), on its body, its own way when it stays as
# itself; false when it has none, and its body stays as a field round where it is.
func stay(_body: Node3D) -> bool:
	return stays_as_itself()

# One beat of one of it staying on, on its body; false when it has no way of its own, and its
# body strikes all round where it is.
func strike_on(_body: Node3D) -> bool:
	return false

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
