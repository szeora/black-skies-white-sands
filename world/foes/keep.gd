class_name FoeKeep
extends FoeState

# =================================================================================================
# ELEMENTS
# =================================================================================================

const NEAR: float = 0.5
const CATCH_UP: float = 1.5

# =================================================================================================
# HOOKS
# =================================================================================================

# Keeps with its band: the leader walks where the band marches at the band's pace, the rest to
# their places behind it, a little faster when they have fallen behind; they look where the
# band looks, or the way they go. Once the band has come to blows and someone stands to be
# fought, it leaves its place to fight.
func physics(delta: float) -> State:
	if foe.fighting() and foe.pick_target() != null:
		return chase
	var band: EnemyGroup = foe.band
	var spot: Vector3 = band.slot_of(foe)
	var away: Vector3 = Walker.flat(spot - foe.global_position)
	var want: Vector3 = Vector3.ZERO
	if away.length() > NEAR:
		var pace: float = maxf(band.march_pace, band.walk_speed) if band.march_to.is_finite() \
				else band.walk_speed
		want = away.normalized() * minf(pace * (CATCH_UP if away.length() > 3.0 else 1.0),
				away.length() * Foe.GRIP)
	if band.look_to.is_finite():
		foe.face(band.look_to, delta)
	elif want.length() > 0.5:
		foe.face(foe.global_position + want, delta)
	foe.step(want, delta)
	return null
