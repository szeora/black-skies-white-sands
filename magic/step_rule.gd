class_name StepRule
extends Resource

# What one Principium does to a spell of one nature: a file a nature and Principium
# (`magic/library/<nature>/<principium>.tres`), found by those two names, so a rule is rewritten
# by editing its file and a nature is filled by adding its ten. A rule **changes the spell as
# it stands** (Roberto, November 2026: each step talks with those before it and blends with
# them, and their order matters): it is handed the part the spell has come to (SpellPart) and
# changes it, in terms every shape understands, and hands back the part the next step is to
# change. Most hand back the one they were given; one that gives the spell a new stage (a
# burst where it ends) hands that stage on, so what follows changes the burst and not what
# burst. A kind of rule is a script of its own extending this one (`magic/rules/`), its
# numbers as exports set on the file; `line` is what the Grimoire says of it, `weight` the
# seconds it adds to the cooldown and `price` the Sora it adds to writing a spell
# (Spell.price()). Placeholder rules, words and numbers, Roberto's to rewrite.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const PATH: String = "res://magic/library/%s/%s.tres"

# -------------------------------------------------------------------------------------------------

@export var principium: StringName = &""
@export var weight: float = 1.0
@export var price: int = 4
@export_multiline var line: String = ""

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

# =================================================================================================
# HOOKS
# =================================================================================================

# Changes the part the spell has come to, for a plan being compiled, and gives the part the
# next step is to change.
func apply(_plan: SpellPlan, part: SpellPart) -> SpellPart:
	return part
