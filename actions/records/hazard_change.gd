class_name HazardChange
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

var area: BattleArea = null
var hazard: Hazard = null
var rounds: int = 0
var source: Entity = null
var note: String = ""

# =================================================================================================
# METHODS
# =================================================================================================

# Laying a hazard over an area for a number of rounds; no rounds means clearing it.
static func over(where: BattleArea, what: Hazard, span: int) -> HazardChange:
	var made: HazardChange = HazardChange.new()
	made.area = where
	made.hazard = what if span > 0 else null
	made.rounds = span if what != null else 0
	return made

# Taking whatever hazard stands over an area away.
static func cleared(where: BattleArea) -> HazardChange:
	return HazardChange.over(where, null, 0)
