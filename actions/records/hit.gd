class_name Hit
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

const CRIT_SCALE: float = 1.5

# -------------------------------------------------------------------------------------------------

var target: Entity = null
var source: Entity = null
var action: Action = null
var raw: int = 0
var amount: int = 0
var chance: float = 0.0
var critical: bool = false
var reflex: bool = false
var fanged: bool = false
var wear: int = 0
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

# Whether this would put the target down, which it would not on one who endures a fall (Lucid)
# or whose mount takes it (Mounted).
func lethal() -> bool:
	return target != null and target.life + target.buffer() <= amount \
			and not target.would_endure()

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
