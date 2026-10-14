class_name PoolChange
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

var unit: Entity = null
var pool: Vitals.Pool = Vitals.Pool.LIFE
var amount: int = 0
var attribute: Attributes.Kind = Attributes.Kind.STRENGTH
var note: String = ""
var beyond: bool = false
var forced: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Taking from one of a unit's pools.
static func drain(whom: Entity, which: Vitals.Pool, much: int, why: String = "") -> PoolChange:
	var made: PoolChange = PoolChange.new()
	made.unit = whom
	made.pool = which
	made.amount = -absi(much)
	made.note = why
	return made

# Giving back to one of a unit's pools.
static func restore(whom: Entity, which: Vitals.Pool, much: int, why: String = "") -> PoolChange:
	var made: PoolChange = PoolChange.new()
	made.unit = whom
	made.pool = which
	made.amount = absi(much)
	made.note = why
	return made

# Barriers of Guard gained, standing even above the whole (a Ward's).
static func shield(whom: Entity, much: int, why: String = "") -> PoolChange:
	var made: PoolChange = PoolChange.restore(whom, Vitals.Pool.GUARD, much, why)
	made.beyond = true
	return made

# -------------------------------------------------------------------------------------------------

# The preview text: who gains or loses how much of which pool, and why.
func line() -> String:
	return "%s  %+d %s%s" % [unit.title(), amount, Vitals.POOLS[pool].to_lower(),
			" (%s)" % note if not note.is_empty() else ""]
