class_name Armament
extends Article

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Span { MELEE, LONG }

# -------------------------------------------------------------------------------------------------

const WEIGHT_BONUS: Array[int] = [0, 2, 4]
const WEIGHT_COST: Array[int] = [2, 3, 4]
const MELEE_BONUS: int = 2

# -------------------------------------------------------------------------------------------------

@export var attribute: Attributes.Kind = Attributes.Kind.STRENGTH
@export var weight: Article.Weight = Article.Weight.MEDIUM
@export var span: Span = Span.MELEE
@export var base: int = 4

# =================================================================================================
# METHODS
# =================================================================================================

# Whether the weapon swings off a physical attribute rather than a mental one.
func physical() -> bool:
	return Attributes.physical(attribute)

# The energy one swing costs, set by how heavy the weapon is.
func cost() -> int:
	return WEIGHT_COST[weight]

# The damage this deals for a bearer at a tier: base plus attribute, weight, level and reach.
func damage(bearer: Character, tier: int) -> int:
	var bonus: int = bearer.attributes().value(attribute) + WEIGHT_BONUS[weight] + bearer.level
	if span == Span.MELEE:
		bonus += MELEE_BONUS
	return base + bonus * tier

# =================================================================================================
# HOOKS
# =================================================================================================

# Armaments fill the armament slot.
func slot() -> Article.Slot:
	return Article.Slot.ARMAMENT

# The display category an item list groups this under.
func category() -> String:
	return "Armament"
