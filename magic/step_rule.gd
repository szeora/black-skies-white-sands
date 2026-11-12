class_name StepRule
extends Resource

# What one Principium does in a spell of one nature: a file a nature and Principium
# (`magic/library/<nature>/<principium>.tres`), found by those two names, so a rule is rewritten
# by editing its file and a nature is filled by adding its ten. Order is meaning, so a rule
# says two things: what the Principium does when the spell begins with it (`first`: how the
# spell comes to be) and what it does applied after another (`later`: what then happens to the
# spell). A first step that makes something to be sent (a bolt) names what that does when no
# later step sends it anywhere (`loosed`), so no spell is written that does nothing. Each has
# its line for the Grimoire, and `weight` is the seconds the step adds to the cooldown.
# Placeholder rules and words, Roberto's to rewrite.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const PATH: String = "res://magic/library/%s/%s.tres"

# -------------------------------------------------------------------------------------------------

@export var principium: StringName = &""
@export var weight: float = 1.0
@export var first: SpellPhase = null
@export_multiline var first_line: String = ""
@export var later: SpellPhase = null
@export_multiline var later_line: String = ""
@export var loosed: SpellPhase = null
@export_multiline var loosed_line: String = ""

# =================================================================================================
# METHODS
# =================================================================================================

# The rule of a Principium in a nature, or null when that nature has none for it yet.
static func find(nature: Spell.Nature, key: StringName) -> StepRule:
	var path: String = PATH % [Spell.KEYS[nature], key]
	return load(path) as StepRule if ResourceLoader.exists(path) else null

# Whether a nature has a rule for anything at all: one with none cannot be written in yet.
static func written(nature: Spell.Nature) -> bool:
	return DirAccess.dir_exists_absolute("res://magic/library/%s" % Spell.KEYS[nature])
