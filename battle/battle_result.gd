class_name BattleResult
extends RefCounted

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
var fled: bool = false
var lost_forever: Array[Character] = []
var left: Dictionary[Character, Vitals] = {}
var fell: Array[Character] = []
var broken: Array[Character] = []

# =================================================================================================
# METHODS
# =================================================================================================

# Reads a finished battle into a plain record: who lived, what fell, the loot and the spoils.
static func of(battle: Battle, victory: bool) -> BattleResult:
	var made: BattleResult = BattleResult.new()
	made.won = victory
	made.rounds = battle.cycle.round_number
	made.slain = battle.fallen(Entity.Team.FOE)
	made.lost = battle.fallen(Entity.Team.ALLY)
	for unit: Entity in battle.side(Entity.Team.ALLY):
		made.survivors.append(unit.title())
	for goal: Objective in battle.goals():
		made.goals.append(goal.progress())
	for child: Node in battle.entities.get_children():
		var unit: Entity = child as Entity
		if unit == null:
			continue
		elif unit.nightmare != null:
			if not unit.alive():
				made.experience += unit.nightmare.experience
				made.currency += unit.purse
				for spoil: Item in unit.nightmare.loot:
					made.loot.append(spoil.duplicate() as Item)
			continue
		var kept: Vitals = Vitals.new()
		kept.life = unit.life
		kept.power = unit.power
		kept.essence = unit.essence
		made.left[unit.character] = kept
		if not unit.alive():
			made.fell.append(unit.character)
		if unit.essence <= 0 and unit.vitals().essence > 0:
			made.broken.append(unit.character)
	return made
