class_name Passive
extends Resource

# What a Character carries all the while: a skill's of the tree, and one from every ring worn.
# Each is plain numbers, off unless set, so a Passive is authored in the inspector, and a
# Character reads them all summed into one (`merged()`): what it adds to their attributes,
# their Life, their Energy and the blows of their weapon, and what it brings to walk with them
# (their mount, the beast or the creature at their side, the shape they take), each a
# placeholder a Character may replace with their own (`Character.mount` and the like).

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var per_tier: bool = false

# -------------------------------------------------------------------------------------------------

@export var boost: Attributes = null
@export var vigor: int = 0
@export var life_share: float = 0.0
@export var energy_bonus: int = 0
@export var might: int = 0

# -------------------------------------------------------------------------------------------------

@export var mount: Beast = null
@export var companion: Beast = null
@export var summon: Summon = null
@export var shape: Shape = null

# =================================================================================================
# METHODS
# =================================================================================================

# This passive as a ring of that tier carries it: every number it grants multiplied by the tier
# when it grows with one, as a copy so the authored file is never written to.
func at_tier(tier: int) -> Passive:
	if not per_tier or tier <= 1:
		return self
	var made: Passive = duplicate() as Passive
	made.boost = boost.scaled(tier) if boost != null else null
	made.vigor = vigor * tier
	made.life_share = life_share * float(tier)
	made.energy_bonus = energy_bonus * tier
	made.might = might * tier
	return made

# Every number of a roll of passives as one: the numbers summed, and the first mount, beast,
# creature and shape among them.
static func merged(roll: Array[Passive]) -> Passive:
	var made: Passive = Passive.new()
	made.boost = Attributes.new()
	for one: Passive in roll:
		made.boost = made.boost.plus(one.boost)
		made.vigor += one.vigor
		made.life_share += one.life_share
		made.energy_bonus += one.energy_bonus
		made.might += one.might
		if made.mount == null:
			made.mount = one.mount
		if made.companion == null:
			made.companion = one.companion
		if made.summon == null:
			made.summon = one.summon
		if made.shape == null:
			made.shape = one.shape
	return made
