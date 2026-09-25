class_name Step
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

var unit: Entity = null
var from: BattleArea = null
var to: BattleArea = null
var forced: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# A unit moving to an area under its own power.
static func across(who: Entity, there: BattleArea) -> Step:
	var made: Step = Step.new()
	made.unit = who
	made.from = who.area
	made.to = there
	return made

# A unit driven to an area against its will, which steadfastness may resist.
static func shove(who: Entity, there: BattleArea) -> Step:
	var made: Step = Step.across(who, there)
	made.forced = true
	return made
