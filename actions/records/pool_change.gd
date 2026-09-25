class_name PoolChange
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

var unit: Entity = null
var pool: Vitals.Pool = Vitals.Pool.LIFE
var amount: int = 0

# =================================================================================================
# METHODS
# =================================================================================================

# Taking from one of a unit's pools.
static func drain(whom: Entity, which: Vitals.Pool, much: int) -> PoolChange:
	var made: PoolChange = PoolChange.new()
	made.unit = whom
	made.pool = which
	made.amount = -absi(much)
	return made

# Giving back to one of a unit's pools.
static func restore(whom: Entity, which: Vitals.Pool, much: int) -> PoolChange:
	var made: PoolChange = PoolChange.new()
	made.unit = whom
	made.pool = which
	made.amount = absi(much)
	return made

# -------------------------------------------------------------------------------------------------

# Whether this drain would take the last of a unit's Life.
func lethal() -> bool:
	return pool == Vitals.Pool.LIFE and amount < 0 and unit.life + amount <= 0

# The preview text: who gains or loses how much of which pool.
func line() -> String:
	return "%s  %+d %s" % [unit.title(), amount, Vitals.POOLS[pool].to_lower()]
