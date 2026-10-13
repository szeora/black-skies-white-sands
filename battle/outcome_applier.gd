class_name OutcomeApplier
extends RefCounted

# The one place an outcome changes the field (compute, preview, apply): its blows land (rolled
# with the battle's dice when they are handed in, at their plain amount for a play-out), its pools
# move, its element stacks are laid, its Conditions and its changes to what an archetype keeps
# land; a blow a barrier took its share of spends that barrier (Outcome.strike());
# a stack of an element a Nightmare is weak to wears a point of its poise, and a burst of
# one as many points as the stacks it burst (SOURCE.md, Break), a blow wears what its action
# says, and the last point Breaks it. The runner applies an outcome with it and then shows and answers what it says happened
# (AppliedOutcome); the planner plays its declared turns out with it on a quiet field
# (Tactics.suppose()), so a play-out never drifts from what really happens. It touches no view
# and emits nothing. The party's bag (an item spent) and the turn order (a unit hastened) are the
# runner's to change, being no unit's.

# =================================================================================================
# METHODS
# =================================================================================================

# Lands one outcome on the units it names, rolling its blows with `rolls` (or not, when null), and
# says what it did.
static func apply(outcome: Outcome, rolls: RandomNumberGenerator) -> AppliedOutcome:
	var applied: AppliedOutcome = AppliedOutcome.new()
	for blow: Hit in outcome.blows:
		if not blow.target.alive():
			continue
		if rolls != null:
			blow.roll(rolls)
		if blow.barred:
			blow.target.spend_guard()
		_note_blow(blow)
		if _soul_bound(blow):
			continue
		var before: int = blow.target.life
		blow.overkill = maxi(blow.amount - blow.target.life - blow.target.buffer(), 0)
		blow.target.wound(blow.amount)
		blow.target.last_taken = maxi(before - blow.target.life, 0)
		if not blow.target.alive():
			blow.target.fell_to = blow.attribute
		_wear_poise(blow.target, _blow_wear(blow), applied, blow.source)
		applied.blows.append(blow)
		applied.touched.append(blow.target)
	for flow: PoolChange in outcome.flows:
		if not flow.unit.alive():
			continue
		flow.unit.flow(flow.pool, flow.amount, flow.beyond, flow.forced)
		if not flow.unit.alive():
			flow.unit.fell_to = flow.attribute
		applied.flows.append(flow)
		applied.touched.append(flow.unit)
	for dose: ElementChange in outcome.doses:
		if not dose.unit.alive():
			continue
		dose.unit.add_stacks(dose.key, dose.amount, dose.layer)
		applied.doses.append(dose)
		if dose.unit.weak_to(dose.key):
			_wear_poise(dose.unit, dose.burst if dose.burst > 0 else maxi(dose.amount, 0),
					applied, dose.layer)
	for charm: ConditionChange in outcome.effects:
		if not charm.unit.alive():
			continue
		charm.land()
		applied.charms.append(charm)
	for change: StateChange in outcome.changes:
		change.land()
		applied.changes.append(change)
		if change.kind == StateChange.Kind.AVERT and change.amount > 0:
			_wear_poise(change.target, change.amount, applied, change.unit)
	return applied

# =================================================================================================
# OPERATIONS
# =================================================================================================

# A blow that would put down one whose creature stands lands on the creature instead, and they
# still take the Scar (Soul Bound); says whether it did.
static func _soul_bound(blow: Hit) -> bool:
	var mark: Entity = blow.target
	if not mark.gift().soul_bound or mark.battle == null \
			or blow.amount < mark.life + mark.buffer():
		return false
	for creature: Entity in mark.battle.servants_of(mark):
		if creature.alive():
			creature.wound(blow.amount)
			mark.soul_scars += 1
			return true
	return false

# What a blow landing leaves on whoever it lands on, beyond its damage: a guardian's guard spent
# by the blow it took in another's place, a ready guard spent by the blow it parried, and, from
# an enemy, the count of blows taken since the bearer's last turn and who struck them this round.
static func _note_blow(blow: Hit) -> void:
	var mark: Entity = blow.target
	for worn: Condition in mark.worn():
		if (blow.instead_of != null and worn.covers) or (blow.parried and worn.parry_share > 0.0):
			mark.lift(worn)
	if blow.parried:
		mark.parried += 1
	if blow.source == null or not blow.source.hostile(mark):
		return
	mark.blows_taken += 1
	if not mark.struck_by.has(blow.source):
		mark.struck_by.append(blow.source)
	blow.source.last_struck = mark
	blow.source.last_dealt = blow.amount
	pass

# How much poise one landed blow costs: what its action wears outright, one for a critical, and one
# for a blow heavy enough on its own.
static func _blow_wear(blow: Hit) -> int:
	if blow.amount <= 0:
		return 0
	var wear: int = blow.wear + (1 if blow.critical else 0)
	if blow.target.heavy() > 0 and blow.amount >= blow.target.heavy():
		wear += 1
	return wear

# Wears a Nightmare's poise (SOURCE.md, Break), noting it, and says whether that Broke it. With none
# left it is Broken: it loses its next turn and takes half again the damage until then, and the
# cycle makes its poise whole after.
static func _wear_poise(mark: Entity, wear: int, applied: AppliedOutcome,
		by: Entity = null) -> bool:
	var broken: Condition = Entity.broken_mark()
	if wear <= 0 or mark.poise <= 0 or not mark.alive() or mark.wears(broken):
		return false
	mark.poise = maxi(mark.poise - wear, 0)
	if mark.poise > 0:
		applied.worn.append(mark)
		applied.wear.append(wear)
		return false
	mark.adorn(broken, broken.turns + (1 if by != null and is_instance_valid(by)
			and by.gift().long_break else 0))
	applied.broken.append(mark)
	return true
