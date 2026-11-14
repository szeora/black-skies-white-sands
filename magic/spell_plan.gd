class_name SpellPlan
extends RefCounted

# What a spell does, worked out (SpellCompiler) and not yet done: its parts (`root`, the first
# of them, and what hangs off it: SpellPart), the damage of one whole blow, the cooldown, what
# the modifiers add, and the lines that say it all. The Grimoire prints the lines and the cast
# runs the parts, both off this one value, so what is read is what is cast. It is never
# changed after it is made. Its element is on it too (`element`): pure Rún, which is gold,
# unless the spell has one or a modifier named one.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const REFUND_MOST: float = 0.5
const RUNE: SpellElement = preload("res://magic/elements/regular.tres")

# -------------------------------------------------------------------------------------------------

var spell: Spell = null
var sound: bool = false
var root: SpellPart = null
var lines: PackedStringArray = []
var notes: PackedStringArray = []
var modifiers: Array[SpellModifier] = []
var cooldown: float = 0.0
var potency: float = 1.0
var damage: int = 0
var arcs: int = 0
var arc_reach: float = 0.0
var arc_share: float = 0.0
var copies: int = 0
var copy_share: float = 0.0
var siphon: float = 0.0
var per_foe: float = 0.0
var silence: float = 0.0
var homing: float = 0.0
var splits: int = 0
var draw_scale: float = 1.0
var field_scale: float = 1.0
var burst_repeats: int = 0
var burst_repeat_share: float = 0.0
var pierces: bool = false
var linger: float = 0.0
var linger_share: float = 0.0
var refund: float = 0.0
var staggers: bool = false
var push: float = 0.0
var status: StringName = &""
var status_time: float = 0.0
var status_tick: float = 0.0
var status_share: float = 0.0
var element: SpellElement = RUNE

# =================================================================================================
# METHODS
# =================================================================================================

# Every line of what the spell does, in order: its shape, its steps, then what its modifiers
# add. They are the templates as written, for whoever shows them to translate.
func describe() -> PackedStringArray:
	return lines + notes

# Every part of the plan, the first first; none for a plan that is not sound.
func parts() -> Array[SpellPart]:
	var none: Array[SpellPart] = []
	return root.every() if root != null else none

# What one blow lands at a share of the spell's damage, never less than one.
func blow(share: float) -> int:
	return maxi(roundi(float(damage) * share), 1)

# What sets this plan apart from any other, as text: its parts, what its modifiers add and
# how it looks. A picture of the spell is kept under it (SpellStudio).
func signature() -> String:
	if root == null:
		return ""
	return "%s|%s|%d|%d|%s" % [root.signature(), element.key if element != null else &"",
			arcs, copies, pierces]
