class_name FoeChase
extends FoeState

# =================================================================================================
# HOOKS
# =================================================================================================

# Closes on whoever of the party is nearest, and decides what to do about them: back off, hurt
# enough and not having done so lately; strike, with a blow that fits and a token free; run in
# to where a rested blow would reach, while a token is free to strike with; otherwise come no
# nearer than its ring, and circle until its turn. Back to its place when
# the band stops fighting or nobody stands.
func physics(delta: float) -> State:
	var prey: Walker = foe.pick_target()
	if prey == null or not foe.fighting():
		return keep
	foe.target = prey
	var gap: float = foe.gap_to(prey)
	foe.face(prey.global_position, delta)
	if retreat != null and foe.life_share() < foe.temper.retreat_at \
			and (retreat as FoeRetreat).ready():
		return retreat
	var move: AttackMove = foe.choose_blow(gap, prey)
	if move != null and AttackTokens.take(foe):
		foe.blow = move
		return strike
	var near: float = foe.ready_reach(gap) if AttackTokens.out() < AttackTokens.MOST else 0.0
	if gap > (near if near > 0.0 else foe.temper.ring + 1.0):
		foe.step(Walker.flat(prey.global_position - foe.global_position).normalized()
				* foe.band.chase_speed, delta)
		return null
	return circle
