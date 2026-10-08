class_name OutcomeApplier
extends RefCounted

# The one place an outcome changes the field (compute, preview, apply): its blows land (rolled
# with the battle's dice when they are handed in, at their plain amount for a play-out), its pools
# move, its element stacks are laid, its Conditions and its changes to what an archetype keeps
# land; a blow a barrier took its share of spends that barrier (Outcome.strike());
# a stack of an element a Nightmare is weak to wears a point of its poise, and a burst of
# one as many points as the stacks it burst (GAME.md, Break), a blow wears what its action says,
# and the last point Breaks it, which, when the action says so, gives the striker back what it
# paid. The runner applies an outcome with it and then shows and answers what it says happened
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
		blow.target.wound(blow.amount)
		if not blow.target.alive():
			blow.target.fell_to = blow.attribute
		var paid: int = 0
		if _wear_poise(blow.target, _blow_wear(blow), applied):
			paid = _refund(blow, outcome.cost)
		applied.blows.append(blow)
		applied.refunds.append(paid)
		applied.touched.append(blow.target)
	for flow: PoolChange in outcome.flows:
		if not flow.unit.alive():
			continue
		flow.unit.flow(flow.pool, flow.amount)
		if not flow.unit.alive():
			flow.unit.fell_to = flow.attribute
		applied.flows.append(flow)
		applied.touched.append(flow.unit)
	for dose: ElementChange in outcome.doses:
		if not dose.unit.alive():
			continue
		dose.unit.add_stacks(dose.key, dose.amount)
		applied.doses.append(dose)
		if dose.unit.weak_to(dose.key):
			_wear_poise(dose.unit, dose.burst if dose.burst > 0 else maxi(dose.amount, 0),
					applied)
	for charm: ConditionChange in outcome.effects:
		if not charm.unit.alive():
			continue
		charm.land()
		applied.charms.append(charm)
	for change: StateChange in outcome.changes:
		change.land()
		applied.changes.append(change)
	return applied

# =================================================================================================
# OPERATIONS
# =================================================================================================

# How much poise one landed blow costs: what its action wears outright, one for a critical, and one
# for a blow heavy enough on its own.
static func _blow_wear(blow: Hit) -> int:
	if blow.amount <= 0:
		return 0
	var wear: int = blow.wear + (1 if blow.critical else 0)
	if blow.target.heavy() > 0 and blow.amount >= blow.target.heavy():
		wear += 1
	return wear

# Wears a Nightmare's poise (GAME.md, Break), noting it, and says whether that Broke it. With none
# left it is Broken: it loses its next turn and takes half again the damage until then, and the
# cycle makes its poise whole after.
static func _wear_poise(mark: Entity, wear: int, applied: AppliedOutcome) -> bool:
	var broken: Condition = Entity.broken_mark()
	if wear <= 0 or mark.poise <= 0 or not mark.alive() or mark.wears(broken):
		return false
	mark.poise = maxi(mark.poise - wear, 0)
	if mark.poise > 0:
		applied.worn.append(mark)
		applied.wear.append(wear)
		return false
	mark.adorn(broken, broken.turns)
	applied.broken.append(mark)
	return true

# Gives a blow's striker back the Power its action was paid with, when the action says a Break does
# (Sunder): what was paid, after any discount, and nothing for an action given free. Returns what
# it gave back.
static func _refund(blow: Hit, paid: int) -> int:
	var action: Ability = blow.action as Ability
	if action == null or not action.break_refund or blow.source == null or not blow.source.alive() \
			or paid <= 0:
		return 0
	blow.source.refund(paid)
	return paid
