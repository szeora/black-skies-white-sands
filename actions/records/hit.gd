class_name Hit
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

const CRIT_SCALE: float = 1.5

# -------------------------------------------------------------------------------------------------

var target: Entity = null
var source: Entity = null
var deed: Action = null
var raw: int = 0
var guard: int = 0
var amount: int = 0
var chance: float = 0.0
var critical: bool = false
var missed: bool = false
var reflex: bool = false
var remarks: PackedStringArray = []

# =================================================================================================
# METHODS
# =================================================================================================

# One blow of raw damage against a soak, already reduced to what would land.
static func upon(whom: Entity, from: Entity, harm: int, soak: int = 0) -> Hit:
	var made: Hit = Hit.new()
	made.target = whom
	made.source = from
	made.raw = harm
	made.guard = maxi(soak, 0)
	made.amount = maxi(harm - made.guard, 0)
	return made

# -------------------------------------------------------------------------------------------------

# Turns this blow into a miss, so nothing of it lands.
func miss() -> void:
	missed = true
	raw = 0
	amount = 0
	chance = 0.0
	pass

# Whether this would put the target down, counting their shell and anything that spares them.
func lethal() -> bool:
	if target == null or target.undying() or target.can_spare():
		return false
	return target.life + target.shell <= amount

# What this would deal on a critical, after the same soak.
func crit_amount() -> int:
	return maxi(roundi(float(raw) * CRIT_SCALE) - guard, 0)

# The damage this is worth on average, weighted by the chance of a critical.
func expected() -> float:
	return lerpf(float(amount), float(crit_amount()), clampf(chance, 0.0, 1.0))

# Rolls for a critical and raises the damage if it comes up.
func roll(rolls: RandomNumberGenerator) -> void:
	if chance <= 0.0 or rolls.randf() >= chance:
		return
	critical = true
	amount = crit_amount()
	pass
