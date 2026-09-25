class_name Positioning
extends Rule

# The rule every unit fights under: where they stand. Walking out of an area shared with a foe
# gives that foe a free Attack (Engagement), and striking a Flanked foe brings one ally standing
# to its side in with a follow-up at the Flanked Condition's share (a pincer). Every unit carries
# it (Entity.rules()); the rest of positioning is in the Formation: the lighter Long attack of an
# Engaged unit, the cover a Vanguard gives its Rearguard (Formation.position_share()), and the
# Conditions that show all three (Formation.refresh_placements()).

# =================================================================================================
# HOOKS
# =================================================================================================

# A free Attack at whoever walks out of the bearer's own area under their own power.
func on_move_seen(bearer: Entity, step: Step, battle: Battle) -> Outcome:
	if step.forced or step.unit == bearer or not bearer.alive() or bearer.skips():
		return null
	elif not bearer.hostile(step.unit) or not step.unit.alive() or step.unit.hidden():
		return null
	elif step.from == null or step.from != bearer.area:
		return null
	var lance: OffensiveAction = bearer.primary() as OffensiveAction
	if lance == null or lance.whole_area or bearer.impaired(lance):
		return null
	elif not battle.formation.reaches(bearer, bearer.reach_of(lance), step.from):
		return null
	var blow: Hit = lance.blow_on(bearer, step.unit)
	blow.remarks.append("Engaged")
	var made: Outcome = Outcome.natural()
	made.blows.append(blow)
	return made

# A follow-up from an ally at another side of a Flanked foe the bearer just struck: the pincer
# closes from where the bearer is not.
func on_hit_landed(bearer: Entity, blow: Hit, battle: Battle) -> Outcome:
	var deed: OffensiveAction = blow.deed as OffensiveAction
	if deed == null or deed.whole_area or blow.reflex or blow.target == null:
		return null
	elif not blow.target.alive():
		return null
	var sides: Array[BattleArea] = battle.formation.flankers(blow.target)
	if sides.size() < 2:
		return null
	for ally: Entity in battle.units():
		if ally == bearer or ally.hostile(bearer) or not ally.alive() or ally.skips():
			continue
		elif not sides.has(ally.area) or ally.area == bearer.area:
			continue
		var lance: OffensiveAction = ally.primary() as OffensiveAction
		if lance == null or lance.whole_area or ally.impaired(lance):
			continue
		elif not battle.formation.reaches(ally, ally.reach_of(lance), blow.target.area):
			continue
		var follow: Hit = lance.blow_on(ally, blow.target,
				Formation.placement_mark(Condition.Placement.FLANKED).placement_share)
		follow.reflex = true
		follow.remarks.append("Pincer")
		var made: Outcome = Outcome.natural()
		made.blows.append(follow)
		return made
	return null
