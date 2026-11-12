class_name SpellCompiler
extends RefCounted

# Where what a spell does is decided, and nowhere else (compute, preview, apply: the Grimoire's
# words and the cast come from the one plan this makes). It is pure: the same spell, modifiers
# and attributes give the same plan, and nothing out in the world is read or changed. A spell is
# read in the order it was written: the first step's rule says how it comes to be and each
# later one what then happens to it (StepRule); a bolt no later step sends is loosed right
# after it is made, so what follows happens where it lands. The modifiers of whoever casts it
# (rings, Traits) then shape the plan. The cooldown is a base, what each step and modifier
# weighs, less the share Intellect takes off; what it does is raised by Psyche (Roberto,
# November 2026). Every number here is a placeholder, his to set.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const BASE_DAMAGE: float = 12.0
const BASE_COOLDOWN: float = 2.0
const LEAST_COOLDOWN: float = 0.5
const HASTE_SHARE: float = 0.04
const HASTE_MOST: float = 0.6
const POTENCY_SHARE: float = 0.08

# =================================================================================================
# METHODS
# =================================================================================================

# The plan of a spell cast by someone with these modifiers and these scores. One that is not
# sound (no step, a step twice, a nature with no rule for one) gives a plan that says so and
# has nothing to run.
static func compile(spell: Spell, modifiers: Array[SpellModifier], intellect: int,
		psyche: int) -> SpellPlan:
	var plan: SpellPlan = SpellPlan.new()
	plan.spell = spell
	if spell == null or not spell.sound():
		return plan
	plan.sound = true
	var weight: float = BASE_COOLDOWN
	var carried: bool = false
	var opening: StepRule = StepRule.find(spell.nature, spell.steps[0])
	for index: int in range(spell.steps.size()):
		var rule: StepRule = StepRule.find(spell.nature, spell.steps[index])
		var phase: SpellPhase = rule.first if index == 0 else rule.later
		weight += rule.weight
		plan.lines.append(rule.first_line if index == 0 else rule.later_line)
		if phase != null:
			plan.phases.append(phase)
			carried = carried or (index > 0 and phase.travels())
	if opening.loosed != null and not carried:
		plan.phases.insert(mini(1, plan.phases.size()), opening.loosed)
		plan.lines.insert(1, opening.loosed_line)
	plan.potency = potency(psyche)
	for modifier: SpellModifier in modifiers:
		if modifier == null or not modifier.applies(spell):
			continue
		modifier.shape(plan)
		plan.modifiers.append(modifier)
		plan.notes.append(modifier.line)
		weight += modifier.weight
	plan.damage = maxi(roundi(BASE_DAMAGE * plan.potency), 1)
	plan.cooldown = maxf(weight * (1.0 - haste(intellect)), LEAST_COOLDOWN)
	return plan

# The share of a spell's cooldown a mage's Intellect takes off: so much a point, never more
# than most of it.
static func haste(intellect: int) -> float:
	return clampf(float(maxi(intellect, 0)) * HASTE_SHARE, 0.0, HASTE_MOST)

# How many times over a spell does what it does for a mage's Psyche: one, and so much more a
# point.
static func potency(psyche: int) -> float:
	return 1.0 + float(maxi(psyche, 0)) * POTENCY_SHARE
