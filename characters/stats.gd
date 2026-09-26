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

# A Character's fundamentals from their attributes and level, plus whatever their passives add
# to Life (a ring's vigour).
static func derive(character: Character) -> Vitals:
	var made: Vitals = Vitals.new()
	var score: Attributes = character.attributes()
	var extra: int = 0
	for one: Passive in character.passives():
		extra += one.vigor
	made.life = maxi(LIFE_BASE + (LIFE_PER_LEVEL + score.strength) * character.level + extra, 1)
	made.energy = Stats.pool(score.dexterity)
	made.power = Stats.pool(score.intellect)
	made.essence = Stats.pool(score.psyche)
	made.initiative = score.dexterity
	return made

# A pool's size from the score behind it.
static func pool(score: int) -> int:
	return POOL_BASE + floori(float(maxi(score, 0)) / float(POOL_STEP))

# A Nightmare's fundamentals, which are authored outright, and its initiative, which is its
# Dexterity like anyone's.
static func of_nightmare(nightmare: Nightmare) -> Vitals:
	var made: Vitals = Vitals.new()
	made.life = nightmare.life
	made.energy = nightmare.energy
	made.power = nightmare.power
	made.essence = nightmare.essence
	made.initiative = nightmare.scores.dexterity if nightmare.scores != null else 0
	return made
