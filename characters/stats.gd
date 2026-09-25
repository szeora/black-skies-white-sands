class_name Stats
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LIFE_BASE: int = 20
const LIFE_PER_LEVEL: int = 10
const POOL_BASE: int = 3
const POOL_STEP: int = 2

# =================================================================================================
# METHODS
# =================================================================================================

# A Character's vitals from their attributes, level and gear.
static func derive(character: Character) -> Vitals:
	var made: Vitals = Vitals.new()
	var score: Attributes = character.attributes()
	made.life = maxi(LIFE_BASE + (LIFE_PER_LEVEL + score.strength) * character.level, 1)
	made.energy = Stats.pool(score.dexterity)
	made.power = Stats.pool(score.intellect)
	made.essence = Stats.pool(score.psyche)
	made.initiative = score.dexterity
	made.guard = character.guard()
	return made

# A pool's size from the score behind it.
static func pool(score: int) -> int:
	return POOL_BASE + floori(float(maxi(score, 0)) / float(POOL_STEP))

# A Nightmare's vitals, which are authored outright rather than derived.
static func of_nightmare(nightmare: Nightmare) -> Vitals:
	var made: Vitals = Vitals.new()
	made.life = nightmare.life
	made.energy = nightmare.energy
	made.power = nightmare.power
	made.essence = nightmare.essence
	made.initiative = nightmare.initiative
	made.guard = nightmare.guard
	return made
