class_name SwordSkill
extends Resource

# What a skill of the tree changes about the sword's swings (ActionAttack reads the sum of
# every one its walker knows, `merged()`): swings added to the end of the combo; a spell
# loosed by a swing, the last of the combo or every one (a spell of its own, or the one set
# in a slot of the Grimoire), at a share of what it does; a swing made out of a dash landing
# harder; the combo's count kept through a dash; blows too light to stop a swing; the
# combo's last swing breaking a wind-up; every swing striking a second time, lighter; and a
# heavy swing that ends the combo when attack is held through a swing (`charged`). Every
# number is a placeholder for Roberto to rewrite.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const NO_SLOT: int = -1

# -------------------------------------------------------------------------------------------------

@export var extra: Array[AttackMove] = []
@export var looses: Spell = null
@export var looses_slot: int = NO_SLOT
@export var loose_on_every: bool = false
@export var loose_share: float = 0.5
@export var opener_scale: float = 1.0
@export var keeps_chain: bool = false
@export var poise: int = 0
@export var breaks_on_last: bool = false
@export var echo_share: float = 0.0
@export var charged: AttackMove = null

# -------------------------------------------------------------------------------------------------

var loosing: Array[SwordSkill] = []

# =================================================================================================
# METHODS
# =================================================================================================

# Whether this looses a spell out of a swing at all.
func looses_any() -> bool:
	return looses != null or looses_slot != NO_SLOT

# Every one of a roll of sword skills as one: the swings added one after another, every one
# of them that looses a spell kept to be asked in its turn (`loosing`), the scales
# multiplied, the switches on when any turns them on, the largest poise and second strike,
# and the first heavy swing among them.
static func merged(roll: Array[SwordSkill]) -> SwordSkill:
	var made: SwordSkill = SwordSkill.new()
	for one: SwordSkill in roll:
		made.extra.append_array(one.extra)
		if one.looses_any():
			made.loosing.append(one)
		made.opener_scale *= one.opener_scale
		made.keeps_chain = made.keeps_chain or one.keeps_chain
		made.poise = maxi(made.poise, one.poise)
		made.breaks_on_last = made.breaks_on_last or one.breaks_on_last
		made.echo_share = maxf(made.echo_share, one.echo_share)
		if made.charged == null:
			made.charged = one.charged
	return made
