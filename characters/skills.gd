class_name Skills
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Kind {
	FEROCITY, ENDURANCE, INSTINCT, CONNECTION,
	REFLEX, FINESSE, PERCEPTION, INTERACTION,
	LOGIC, WISDOM, RHETORIC, DECEPTION,
	VOLITION, EMPATHY, INTIMIDATION, PERFORMANCE,
}

const NAMES: Dictionary[Kind, String] = {
	Kind.FEROCITY: "Ferocity", Kind.ENDURANCE: "Endurance", Kind.INSTINCT: "Instinct",
	Kind.CONNECTION: "Connection", Kind.REFLEX: "Reflex", Kind.FINESSE: "Finesse",
	Kind.PERCEPTION: "Perception", Kind.INTERACTION: "Interaction", Kind.LOGIC: "Logic",
	Kind.WISDOM: "Wisdom", Kind.RHETORIC: "Rhetoric", Kind.DECEPTION: "Deception",
	Kind.VOLITION: "Volition", Kind.EMPATHY: "Empathy", Kind.INTIMIDATION: "Intimidation",
	Kind.PERFORMANCE: "Performance",
}

const PER_ATTRIBUTE: int = 4

# =================================================================================================
# METHODS
# =================================================================================================

# The attribute a skill sits under, four skills to each.
static func attribute_of(kind: Kind) -> Attributes.Kind:
	@warning_ignore("integer_division")
	return (int(kind) / PER_ATTRIBUTE) as Attributes.Kind

# The four skills belonging to one attribute.
static func under(attribute: Attributes.Kind) -> Array[Kind]:
	var found: Array[Kind] = []
	for kind: Kind in NAMES:
		if attribute_of(kind) == attribute:
			found.append(kind)
	return found
