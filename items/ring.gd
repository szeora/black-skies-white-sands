class_name Ring
extends Article

# What a Character wears on the hand: its effect is a passive, and its tier, which a smith
# raises, multiplies what the passive grants. A ring may also, or instead, change the spells its
# bearer casts (`spell_modifier`, Roberto, November 2026: a ring that has spells arc to the foes
# near the one they strike).

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var passive: Passive = null
@export var spell_modifier: SpellModifier = null

# =================================================================================================
# METHODS
# =================================================================================================

# The passive this ring grants at a tier.
func effect_at(tier: int) -> Passive:
	return passive.at_tier(tier) if passive != null else null

# What raising this ring from a tier to the next costs, in Sora.
func raise_cost(tier: int) -> int:
	return value * tier

# =================================================================================================
# HOOKS
# =================================================================================================

# A ring is worn on the hand.
func slot() -> Slot:
	return Slot.RING

# The display category an item list groups this under.
func category() -> String:
	return "Ring"
