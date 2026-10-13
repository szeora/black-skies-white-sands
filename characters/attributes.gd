class_name Attributes
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Kind { STRENGTH, DEXTERITY, INTELLECT, PSYCHE }

const NAMES: Dictionary[Kind, String] = {
	Kind.STRENGTH: "Strength",
	Kind.DEXTERITY: "Dexterity",
	Kind.INTELLECT: "Intellect",
	Kind.PSYCHE: "Psyche",
}

const TAGS: Dictionary[Kind, String] = {
	Kind.STRENGTH: "STR",
	Kind.DEXTERITY: "DEX",
	Kind.INTELLECT: "INT",
	Kind.PSYCHE: "PSY",
}

const BLURBS: Dictionary[Kind, String] = {
	Kind.STRENGTH: "Raises Life, and the effects of ferocity Actions, Traits and rings.",
	Kind.DEXTERITY: "Raises Guard and decides turn order, and the effects of finesse Actions, "
			+ "Traits and rings.",
	Kind.INTELLECT: "Raises Power, and the effects of magic Actions, Traits and rings.",
	Kind.PSYCHE: "Raises Essence, and the effects of divinity Actions, Traits and rings.",
}

const TINTS: Dictionary[Kind, Color] = {
	Kind.STRENGTH: Color(0.86, 0.30, 0.28),
	Kind.DEXTERITY: Color(0.36, 0.72, 0.40),
	Kind.INTELLECT: Color(0.34, 0.52, 0.90),
	Kind.PSYCHE: Color(0.94, 0.80, 0.30),
}

# -------------------------------------------------------------------------------------------------

@export var strength: int = 0
@export var dexterity: int = 0
@export var intellect: int = 0
@export var psyche: int = 0

# =================================================================================================
# METHODS
# =================================================================================================

# One set of the four scores.
static func rolled(strong: int, deft: int, sharp: int, deep: int) -> Attributes:
	var made: Attributes = Attributes.new()
	made.strength = strong
	made.dexterity = deft
	made.intellect = sharp
	made.psyche = deep
	return made

# -------------------------------------------------------------------------------------------------

# One score by its kind.
func value(kind: Kind) -> int:
	match kind:
		Kind.STRENGTH:
			return strength
		Kind.DEXTERITY:
			return dexterity
		Kind.INTELLECT:
			return intellect
	return psyche

# These scores added to another set, as a new set; a null other just copies.
func plus(other: Attributes) -> Attributes:
	if other == null:
		return Attributes.rolled(strength, dexterity, intellect, psyche)
	return Attributes.rolled(strength + other.strength, dexterity + other.dexterity,
			intellect + other.intellect, psyche + other.psyche)

# A copy with one score moved by an amount, which is how a scar takes its toll.
func shifted(kind: Kind, amount: int) -> Attributes:
	var made: Attributes = plus(null)
	match kind:
		Kind.STRENGTH:
			made.strength += amount
		Kind.DEXTERITY:
			made.dexterity += amount
		Kind.INTELLECT:
			made.intellect += amount
		Kind.PSYCHE:
			made.psyche += amount
	return made

# The four scores as one short line of tags.
func line() -> String:
	return tr("STR %d  DEX %d  INT %d  PSY %d") % [strength, dexterity, intellect, psyche]
