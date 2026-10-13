class_name Stats
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LIFE_BASE: int = 30
const GUARD_BASE: int = 1
const POWER_BASE: int = 3
const ESSENCE_BASE: int = 3

# =================================================================================================
# METHODS
# =================================================================================================

# A Character's four pools whole, from their attributes and level (SOURCE.md, Fundamentals): Life
# is 30 and Strength for every level, Guard 1 and a barrier for every point of Dexterity, Power 3
# and Intellect, Essence 3 and Psyche; then whatever their passives add to each (the web's minor
# nodes, a ring), Life by a share of itself as well. Initiative is Dexterity.
static func derive(character: Character) -> Vitals:
	var made: Vitals = Vitals.new()
	var score: Attributes = character.attributes()
	var gift: Passive = character.gift()
	var life: float = float(LIFE_BASE + score.strength * character.level) \
			* (1.0 + gift.life_share)
	made.life = maxi(roundi(life) + gift.vigor, 1)
	made.guard = maxi(GUARD_BASE + score.dexterity + gift.guard_bonus, 0)
	made.power = 0 if gift.blood_magic else maxi(POWER_BASE + score.intellect
			+ gift.power_bonus, 0)
	made.essence = maxi(ESSENCE_BASE + score.psyche + gift.essence_bonus, 0)
	made.initiative = score.dexterity
	return made

# A pool's size from the score behind it, as Power and Essence grow: 3 and the score.
static func pool(score: int) -> int:
	return POWER_BASE + maxi(score, 0)

# A Nightmare's fundamentals, which are authored outright, and its initiative, which is its
# Dexterity like anyone's.
static func of_nightmare(nightmare: Nightmare) -> Vitals:
	var made: Vitals = Vitals.new()
	made.life = nightmare.life
	made.power = nightmare.power
	made.essence = nightmare.essence
	made.guard = nightmare.guard
	made.initiative = nightmare.scores.dexterity if nightmare.scores != null else 0
	return made
