class_name Stats
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LIFE_BASE: int = 30
const ENERGY_BASE: int = 1

# =================================================================================================
# METHODS
# =================================================================================================

# A Character's Life and Energy whole, from their attributes and level: Life is 30 and Strength
# for every level, Energy a charge and one more for every point of Dexterity; then whatever
# what they carry adds to each (a node of the tree, a ring), Life by a share of itself as well.
# The numbers are placeholders for Roberto to rewrite.
static func derive(character: Character) -> Vitals:
	var made: Vitals = Vitals.new()
	var score: Attributes = character.attributes()
	var gift: Passive = character.gift()
	var life: float = float(LIFE_BASE + score.strength * character.level) \
			* (1.0 + gift.life_share)
	made.life = maxi(roundi(life) + gift.vigor, 1)
	made.energy = maxi(ENERGY_BASE + score.dexterity + gift.energy_bonus, 0)
	return made
