class_name Armor
extends Article

# =================================================================================================
# ELEMENTS
# =================================================================================================

const HEAVY_FINESSE: int = -5

# -------------------------------------------------------------------------------------------------

@export var weight: Article.Weight = Article.Weight.MEDIUM
@export var base: int = 2

# =================================================================================================
# METHODS
# =================================================================================================

# The Guard this grants a bearer at a tier, off the attribute its weight leans on.
func guard(bearer: Character, tier: int) -> int:
	var score: Attributes = bearer.attributes()
	var bonus: int = score.dexterity
	match weight:
		Article.Weight.MEDIUM:
			bonus = score.strength
		Article.Weight.HEAVY:
			bonus = score.strength * 2
	return base + (bonus + bearer.level) * tier

# The Finesse penalty heavy armor carries, and nothing for anything else.
func penalty(kind: Skills.Kind) -> int:
	return HEAVY_FINESSE if weight == Article.Weight.HEAVY and kind == Skills.Kind.FINESSE else 0

# =================================================================================================
# HOOKS
# =================================================================================================

# Armor fills the armor slot.
func slot() -> Article.Slot:
	return Article.Slot.ARMOR

# The display category an item list groups this under.
func category() -> String:
	return "Armor"
