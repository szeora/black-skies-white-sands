class_name Spell
extends Resource

# A spell as the mage wrote it in the Grimoire (Roberto, November 2026): a base the mage sets
# and the Principia applied to it. The base is its name (`title`, theirs to give), its nature,
# its **Shape**, which is how it is cast (SpellShape: a bolt, a beam, a wave, a circle, a
# glyph), and its element, when it has one. On that base the ten Principia of Thaumaturgy are
# applied in succession, none twice, as many of them as the journey has steps open for (two at
# first, ten at most: `SaveData.steps_open`), each changing the spell as the ones before left
# it; a spell of no step at all is its shape alone, and can be cast. It is only the recipe,
# and the only part of a spell a save keeps: what it does is worked out from it each time
# (SpellCompiler), so a rule rewritten or a ring put on changes every spell already written.
# Writing one costs what it is made of (`price()`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Nature { OFFENSIVE, DEFENSIVE, CONTROL, SUMMON }

# -------------------------------------------------------------------------------------------------

const STEPS_MOST: int = 10
const STEPS_FIRST: int = 2
const TITLE_MOST: int = 24
const NATURES: Dictionary[Nature, String] = {
	Nature.OFFENSIVE: "Offensive", Nature.DEFENSIVE: "Defensive", Nature.CONTROL: "Control",
	Nature.SUMMON: "Summon",
}
const KEYS: Dictionary[Nature, StringName] = {
	Nature.OFFENSIVE: &"offensive", Nature.DEFENSIVE: &"defensive", Nature.CONTROL: &"control",
	Nature.SUMMON: &"summon",
}
const SHAPES_BEFORE: Dictionary[StringName, StringName] = {
	&"creation": &"bolt", &"calamity": &"circle", &"regression": &"circle",
	&"perpetuity": &"circle", &"change": &"wave", &"equilibrium": &"circle",
	&"revocation": &"bolt", &"domination": &"bolt", &"divergence": &"bolt",
	&"convergence": &"glyph",
}

# -------------------------------------------------------------------------------------------------

@export var title: String = ""
@export var nature: Nature = Nature.OFFENSIVE
@export var shape: StringName = SpellShape.FIRST
@export var element: StringName = &""
@export var steps: Array[StringName] = []

# =================================================================================================
# METHODS
# =================================================================================================

# A spell of a nature, cast in a shape, with its Principia in the order given.
static func of(kind: Nature, principia: Array[StringName],
		cast_as: StringName = SpellShape.FIRST, named: String = "") -> Spell:
	var made: Spell = Spell.new()
	made.nature = kind
	made.shape = cast_as
	made.steps = principia.duplicate()
	made.title = named
	return made

# A copy of the spell, to be changed apart from it.
func copied() -> Spell:
	var made: Spell = Spell.of(nature, steps, shape, title)
	made.element = element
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

# Moves the step at a place one earlier or one later in the spell; false when it cannot go.
func move_step(at: int, later: bool) -> bool:
	var to: int = at + (1 if later else -1)
	if at < 0 or at >= steps.size() or to < 0 or to >= steps.size():
		return false
	var held: StringName = steps[at]
	steps[at] = steps[to]
	steps[to] = held
	return true

# Whether this is a spell that can be cast at all: a shape there is, an element there is (or
# none), no more steps than there can ever be, none twice, and a rule for each in its nature.
func sound() -> bool:
	if SpellShape.find(shape) == null or SpellElement.find(element) == null \
			or steps.size() > STEPS_MOST:
		return false
	for index: int in range(steps.size()):
		if steps.find(steps[index]) != index or StepRule.find(nature, steps[index]) == null:
			return false
	return true

# Whether another spell is the same recipe, whatever either is called.
func same_as(other: Spell) -> bool:
	return other != null and other.nature == nature and other.shape == shape \
			and other.element == element and other.steps == steps

# What writing the spell costs, in Sora (Roberto, November 2026: creating a spell has a price):
# what its shape, its element and each of its steps cost, as their files set them; nothing for
# one that is not sound.
func price() -> int:
	if not sound():
		return 0
	var sum: int = SpellShape.find(shape).price + SpellElement.find(element).price
	for step: StringName in steps:
		sum += StepRule.find(nature, step).price
	return sum

# What a save keeps of the spell.
func packed() -> Dictionary:
	var keys: Array[String] = []
	for step: StringName in steps:
		keys.append(String(step))
	return {"title": title, "nature": String(KEYS[nature]), "shape": String(shape),
			"element": String(element), "steps": keys}

# A spell from what a save kept of it, or null when that is not one. One kept before spells
# had a shape (a save of version 15) is given the shape its first Principium made then.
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
	var cast_as: StringName = StringName(str(entry.get("shape", "")))
	if cast_as.is_empty():
		cast_as = SHAPES_BEFORE.get(principia[0], SpellShape.FIRST) if not principia.is_empty() \
				else SpellShape.FIRST
	var made: Spell = Spell.of(kind as Nature, principia, cast_as,
			str(entry.get("title", "")).left(TITLE_MOST))
	made.element = StringName(str(entry.get("element", "")))
	return made if made.sound() else null
