class_name SpellCompiler
extends RefCounted

# Where what a spell does is decided, and nowhere else (compute, preview, apply: the Grimoire's
# words and the cast come from the one value this makes). For now it holds only what the
# attributes give a mage (Roberto, November 2026: Intellect shortens cooldowns, Psyche raises
# what a spell does), which the profile shows; the shares are placeholders, his to set.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const HASTE_SHARE: float = 0.04
const HASTE_MOST: float = 0.6
const POTENCY_SHARE: float = 0.08

# =================================================================================================
# METHODS
# =================================================================================================

# The share of a spell's cooldown a mage's Intellect takes off: so much a point, never more
# than most of it.
static func haste(intellect: int) -> float:
	return clampf(float(maxi(intellect, 0)) * HASTE_SHARE, 0.0, HASTE_MOST)

# How many times over a spell does what it does for a mage's Psyche: one, and so much more a
# point.
static func potency(psyche: int) -> float:
	return 1.0 + float(maxi(psyche, 0)) * POTENCY_SHARE
