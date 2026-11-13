class_name SpellPlan
extends RefCounted

# What a spell does, worked out (SpellCompiler) and not yet done: its phases in the order they
# run, the damage of one whole blow, the cooldown, what the modifiers add, and the lines that
# say it all. The Grimoire prints the lines and the cast runs the phases, both off this one
# value, so what is read is what is cast. It is never changed after it is made: a body is
# given copies of the phases (`fresh_phases()`). What the spell looks like is on it too
# (`aspect`): the gold of RÃºn, unless a modifier named another.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const REFUND_MOST: float = 0.5
const RUNE: SpellAspect = preload("res://magic/aspects/rune.tres")

# -------------------------------------------------------------------------------------------------

var spell: Spell = null
var sound: bool = false
var phases: Array[SpellPhase] = []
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
var refund: float = 0.0
var aspect: SpellAspect = RUNE


# =================================================================================================
# METHODS
# =================================================================================================

# Every line of what the spell does, in order: its steps, then what its modifiers add. They
# are the templates as written, for whoever shows them to translate.
func describe() -> PackedStringArray:
	return lines + notes

# Copies of the phases for one body to run and count in, from one of them on.
func fresh_phases(from: int = 0) -> Array[SpellPhase]:
	var made: Array[SpellPhase] = []
	for index: int in range(from, phases.size()):
		made.append(phases[index].duplicate() as SpellPhase)
	return made

# What one blow lands at a share of the spell's damage, never less than one.
func blow(share: float) -> int:
	return maxi(roundi(float(damage) * share), 1)
