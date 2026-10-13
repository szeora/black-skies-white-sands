class_name StealPassive
extends Passive

# Taking what glitters (Amora's Identity Passive): every critical hit the bearer lands takes one
# boon its target wears onto the bearer.

# =================================================================================================
# HOOKS
# =================================================================================================

# Takes the first boon the struck enemy wears.
func on_critical(bearer: Entity, blow: Hit, _battle: Battle) -> Outcome:
	var mark: Entity = blow.target
	if mark == null or not mark.alive() or not mark.hostile(bearer):
		return null
	for worn: Condition in mark.worn():
		if worn.bane:
			continue
		var made: Outcome = Outcome.natural()
		made.effects.append(ConditionChange.off(mark, worn))
		made.effects.append(ConditionChange.at_level(bearer, worn,
				maxi(mark.level_of(worn), 1)).by(bearer) if worn.levelled()
				else ConditionChange.upon(bearer, worn).by(bearer))
		return made
	return null
