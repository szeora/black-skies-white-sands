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
var amount: int = 0
var chance: float = 0.0
var critical: bool = false
var missed: bool = false
var reflex: bool = false
var attribute: Attributes.Kind = Attributes.Kind.STRENGTH
var remarks: PackedStringArray = []

# =================================================================================================
# METHODS
# =================================================================================================

# One blow of damage against a unit, driven by an attribute, which is what a fall to it scars.
static func upon(whom: Entity, from: Entity, harm: int,
		driven: Attributes.Kind = Attributes.Kind.STRENGTH) -> Hit:
	var made: Hit = Hit.new()
	made.target = whom
	made.source = from
	made.raw = maxi(harm, 0)
	made.amount = made.raw
	made.attribute = driven
	return made

# -------------------------------------------------------------------------------------------------

# Turns this blow into a miss, so nothing of it lands.
func miss() -> void:
	missed = true
	raw = 0
	amount = 0
	chance = 0.0
	pass

# Whether this would put the target down.
func lethal() -> bool:
	return target != null and target.life <= amount

# What this would deal on a critical.
func crit_amount() -> int:
	return roundi(float(raw) * CRIT_SCALE)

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
