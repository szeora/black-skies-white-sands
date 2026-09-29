class_name SkillCheck
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Edge { NONE, ADVANTAGE, DISADVANTAGE }

const DIE: int = 20
const DC_BASE: int = 10

# -------------------------------------------------------------------------------------------------

var actor: Entity = null
var skill: Skills.Kind = Skills.Kind.FEROCITY
var edge: Edge = Edge.NONE
var shift: int = 0

var rival: Entity = null
var against: Skills.Kind = Skills.Kind.REFLEX
var rival_edge: Edge = Edge.NONE
var rival_shift: int = 0
var difficulty: int = 10

# -------------------------------------------------------------------------------------------------

var rolled: int = 0
var total: int = 0
var opposed: int = 0
var passed: bool = false
var critical: bool = false
var fumbled: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# A check against a fixed difficulty, taking the actor's own edge unless one is given.
static func test(who: Entity, kind: Skills.Kind, target: int,
		bent: Edge = Edge.NONE) -> SkillCheck:
	var made: SkillCheck = SkillCheck.new()
	made.actor = who
	made.skill = kind
	made.difficulty = target
	made.edge = who.edge(kind) if bent == Edge.NONE else bent
	return made

# A check rolled against another unit's skill, each side with its own edge.
static func contest(who: Entity, kind: Skills.Kind, versus: Entity,
		resist: Skills.Kind) -> SkillCheck:
	var made: SkillCheck = SkillCheck.new()
	made.actor = who
	made.skill = kind
	made.rival = versus
	made.against = resist
	made.edge = who.edge(kind)
	made.rival_edge = versus.edge(resist)
	return made

# The difficulty a caster sets, ten plus the attribute behind the spell.
static func difficulty_of(caster: Entity, kind: Attributes.Kind) -> int:
	return DC_BASE + caster.score(kind)

# The odds of each die face under an edge, since advantage and disadvantage reshape them.
static func faces(bent: Edge) -> Array[float]:
	var odds: Array[float] = [0.0]
	for face: int in range(1, DIE + 1):
		match bent:
			Edge.ADVANTAGE:
				odds.append(float(face * 2 - 1) / float(DIE * DIE))
			Edge.DISADVANTAGE:
				odds.append(float((DIE - face) * 2 + 1) / float(DIE * DIE))
			_:
				odds.append(1.0 / float(DIE))
	return odds

# -------------------------------------------------------------------------------------------------

# What the actor adds to the die: their skill and any shift.
func bonus() -> int:
	return actor.skill(skill) + shift

# What the rival adds against it, or nothing in an unopposed check.
func resistance() -> int:
	if rival == null:
		return 0
	return rival.skill(against) + rival_shift

# The odds this check passes, computed rather than sampled, so the preview can show them. A
# natural 20 always passes and a natural 1 always fails; any other face passes when it meets the
# difficulty, or when it beats every rival face below a line, which the rival's running odds
# answer in one read.
func chance() -> float:
	var mine: Array[float] = SkillCheck.faces(edge)
	var total_odds: float = mine[DIE]
	if rival == null:
		var needed: int = difficulty - bonus()
		for face: int in range(2, DIE):
			if face >= needed:
				total_odds += mine[face]
		return total_odds
	var at_most: Array[float] = SkillCheck._at_most(rival_edge)
	var lead: int = bonus() - resistance()
	for face: int in range(2, DIE):
		total_odds += mine[face] * at_most[clampi(face + lead - 1, 0, DIE)]
	return total_odds

# Rolls the check for real and records what happened.
func roll(rolls: RandomNumberGenerator) -> bool:
	rolled = SkillCheck._die(rolls, edge)
	total = rolled + bonus()
	critical = rolled == DIE
	fumbled = rolled == 1
	if rival == null:
		passed = critical or (not fumbled and total >= difficulty)
	else:
		opposed = SkillCheck._die(rolls, rival_edge) + resistance()
		passed = critical or (not fumbled and total > opposed)
	return passed

# What the roll reads as over the roller: never its numbers, only how it went, criticals marked.
func verdict() -> String:
	if critical:
		return tr("CRITICAL SUCCESS")
	elif fumbled:
		return tr("CRITICAL FAILURE")
	return tr("SUCCESS") if passed else tr("FAILURE")

# The check as it reads in a preview: who rolls which skill, and against what, never the
# difficulty itself.
func line() -> String:
	var kind: String = Skills.NAMES[skill]
	if rival == null:
		return tr("%s test (%s)") % [kind, actor.title()]
	return tr("%s vs %s") % [kind, Skills.NAMES[against]]

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The odds of a die showing each face or lower under an edge, from 0 at nothing to 1 at a 20.
static func _at_most(bent: Edge) -> Array[float]:
	var odds: Array[float] = SkillCheck.faces(bent)
	for face: int in range(1, DIE + 1):
		odds[face] += odds[face - 1]
	return odds

# One d20 under an edge: two rolls kept high for advantage, low for disadvantage.
static func _die(rolls: RandomNumberGenerator, bent: Edge) -> int:
	var first: int = rolls.randi_range(1, DIE)
	if bent == Edge.NONE:
		return first
	var second: int = rolls.randi_range(1, DIE)
	return maxi(first, second) if bent == Edge.ADVANTAGE else mini(first, second)
