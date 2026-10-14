class_name Hit
extends RefCounted

# One blow of an outcome: who it lands on, whose it is and which action's, what it deals (`raw`,
# and `amount` once a critical is rolled), and what it wears off poise. A blow meets its target's
# Guard when it is written into an outcome (Outcome.strike()), never before: a barrier still
# standing by then takes its share of it and is spent when it lands (`barred`), unless the blow
# is one that goes past Guard (`pierces`); a blow of an action aimed at a whole side (`sweep`)
# is taken as such by whoever stands differently against one. A blow may land on someone in
# another's place (`instead_of`: a guardian standing before them), and a blow a guard was ready
# for lands at a share and is answered (`parried`).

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
var crit_scale: float = CRIT_SCALE
var critical: bool = false
var overkill: int = 0
var reflex: bool = false
var fanged: bool = false
var pierces: bool = false
var sweep: bool = false
var barred: bool = false
var parried: bool = false
var riposte: Ability = null
var instead_of: Entity = null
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

# A barrier of the target's takes its share of this blow, which will spend it when it lands.
func bar(share: float) -> void:
	barred = true
	raw = roundi(float(raw) * (1.0 - clampf(share, 0.0, 1.0)))
	amount = raw
	pass

# The target's guard was ready for this blow: it lands at a share, and the target answers it with
# the strike its guard holds.
func parry(share: float, answer: Ability) -> void:
	parried = true
	riposte = answer
	raw = roundi(float(raw) * clampf(share, 0.0, 1.0))
	amount = raw
	remarks.append(TranslationServer.translate("parried"))
	pass

# Whether this would put the target down, which it would not on one who endures a fall (Lucid)
# or whose mount takes it (Mounted).
func lethal() -> bool:
	return target != null and target.life + target.buffer() <= amount \
			and not target.would_endure()

# What this would deal on a critical.
func crit_amount() -> int:
	return roundi(float(raw) * crit_scale)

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
