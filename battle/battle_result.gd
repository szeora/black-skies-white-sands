class_name BattleResult
extends RefCounted

# What a finished battle hands the run: who won, who fell and to what (a fall scars the attribute
# of the blow that caused it), what every Character has left, and the spoils.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var won: bool = false
var rounds: int = 0
var slain: int = 0
var lost: int = 0
var currency: int = 0
var survivors: PackedStringArray = []
var goals: PackedStringArray = []

# -------------------------------------------------------------------------------------------------

var experience: int = 0
var loot: Array[Item] = []
var banished: bool = false
var perished: bool = false
var lost_forever: Array[Character] = []
var left: Dictionary[Character, Vitals] = {}
var fell: Dictionary[Character, Attributes.Kind] = {}
var scars: PackedStringArray = []

# =================================================================================================
# METHODS
# =================================================================================================

# Reads a finished battle into a plain record: who lived, what fell and to what, and the spoils.
# A summoned creature is nobody's to keep: it is left out.
static func of(battle: Battle, victory: bool) -> BattleResult:
	var made: BattleResult = BattleResult.new()
	made.won = victory
	made.rounds = battle.cycle.round_number
	made.slain = battle.fallen(Entity.Team.FOE)
	made.lost = battle.fallen(Entity.Team.ALLY)
	for unit: Entity in battle.side(Entity.Team.ALLY):
		if unit.summon == null:
			made.survivors.append(unit.title())
	for goal: Objective in battle.goals():
		made.goals.append(goal.progress())
	for child: Node in battle.entities.get_children():
		var unit: Entity = child as Entity
		if unit == null or unit.summon != null:
			continue
		elif unit.nightmare != null:
			if not unit.alive():
				made.experience += unit.nightmare.experience
				made.currency += unit.nightmare.currency
				for spoil: Item in unit.nightmare.loot:
					made.loot.append(spoil.duplicate() as Item)
			continue
		elif unit.team != Entity.Team.ALLY:
			continue
		var kept: Vitals = Vitals.new()
		kept.life = unit.life
		kept.essence = unit.essence
		made.left[unit.character] = kept
		if not unit.alive():
			made.fell[unit.character] = unit.fell_to
	return made
