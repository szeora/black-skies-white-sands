class_name Stats
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LIFE_BASE: int = 20
const LIFE_PER_LEVEL: int = 10
const POOL_BASE: int = 4
const POOL_STEP: int = 2
const GUARD_STEP: int = 2

# =================================================================================================
# METHODS
# =================================================================================================

# A Character's fundamentals from their attributes and level (GAME.md, Fundamentals): Life from
# Strength, Power from Intellect, Essence from Psyche and Guard from Dexterity, plus whatever
# their passives add to Life (a ring's vigour). How many barriers a score gives is a placeholder
# (`barriers()`), Roberto's to set.
static func derive(character: Character) -> Vitals:
	var made: Vitals = Vitals.new()
	var score: Attributes = character.attributes()
	var extra: int = 0
	for one: Passive in character.passives():
		extra += one.vigor
	made.life = maxi(LIFE_BASE + (LIFE_PER_LEVEL + score.strength) * character.level + extra, 1)
	made.power = Stats.pool(score.intellect)
	made.essence = Stats.pool(score.psyche)
	made.guard = Stats.barriers(score.dexterity)
	made.initiative = score.dexterity
	return made

# A pool's size from the score behind it.
static func pool(score: int) -> int:
	return POOL_BASE + floori(float(maxi(score, 0)) / float(POOL_STEP))

# How many barriers of Guard a Dexterity gives: one for every `GUARD_STEP` points, the last odd
# point counting, so anyone with any Dexterity has one.
static func barriers(score: int) -> int:
	return ceili(float(maxi(score, 0)) / float(GUARD_STEP))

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
