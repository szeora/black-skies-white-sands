class_name Spell
extends Resource

# A spell as the mage wrote it in the Grimoire (Roberto, November 2026): a nature and the ten
# Principia of Thaumaturgy applied in succession, none twice, as many of them as the journey
# has steps open for (two at first, ten at most: `SaveData.steps_open`). It is only the
# recipe, and the only part of a spell a save keeps: what it does is worked out from it each
# time (SpellCompiler), so a rule rewritten or a ring put on changes every spell already
# written. A spell has no name of its own: it is called by its Principia, in their order.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Nature { OFFENSIVE, DEFENSIVE, CONTROL, SUMMON }

# -------------------------------------------------------------------------------------------------

const STEPS_MOST: int = 10
const STEPS_FIRST: int = 2
const NATURES: Dictionary[Nature, String] = {
	Nature.OFFENSIVE: "Offensive", Nature.DEFENSIVE: "Defensive", Nature.CONTROL: "Control",
	Nature.SUMMON: "Summon",
}
const KEYS: Dictionary[Nature, StringName] = {
	Nature.OFFENSIVE: &"offensive", Nature.DEFENSIVE: &"defensive", Nature.CONTROL: &"control",
	Nature.SUMMON: &"summon",
}

# -------------------------------------------------------------------------------------------------

@export var nature: Nature = Nature.OFFENSIVE
@export var steps: Array[StringName] = []

# =================================================================================================
# METHODS
# =================================================================================================

# A spell of a nature with its Principia in the order given.
static func of(kind: Nature, principia: Array[StringName]) -> Spell:
	var made: Spell = Spell.new()
	made.nature = kind
	made.steps = principia.duplicate()
	return made

# Whether a Principium can be applied next: there is room for a step, of as many as are open,
# and it was not used yet.
func can_take(principium: StringName, open: int = STEPS_MOST) -> bool:
	return steps.size() < mini(open, STEPS_MOST) and not steps.has(principium)

# Applies a Principium as the next step, of as many as are open; false when it cannot be.
func take(principium: StringName, open: int = STEPS_MOST) -> bool:
	if not can_take(principium, open):
		return false
	steps.append(principium)
	return true

# Whether this is a spell that can be cast at all: at least one step, no more than there
# can ever be, none twice, and a rule for each in its nature.
func sound() -> bool:
	if steps.is_empty() or steps.size() > STEPS_MOST:
		return false
	for index: int in range(steps.size()):
		if steps.find(steps[index]) != index or StepRule.find(nature, steps[index]) == null:
			return false
	return true

# Whether another spell is the same recipe.
func same_as(other: Spell) -> bool:
	return other != null and other.nature == nature and other.steps == steps

# What a save keeps of the spell.
func packed() -> Dictionary:
	var keys: Array[String] = []
	for step: StringName in steps:
		keys.append(String(step))
	return {"nature": String(KEYS[nature]), "steps": keys}

# A spell from what a save kept of it, or null when that is not one.
static func unpacked(raw: Variant) -> Spell:
	if not raw is Dictionary:
		return null
	var entry: Dictionary = raw as Dictionary
	var kind: Variant = KEYS.find_key(StringName(str(entry.get("nature", ""))))
	if kind == null or not entry.get("steps", null) is Array:
		return null
	var principia: Array[StringName] = []
	for step: Variant in entry["steps"] as Array:
		principia.append(StringName(str(step)))
	var made: Spell = Spell.of(kind as Nature, principia)
	return made if made.sound() else null
