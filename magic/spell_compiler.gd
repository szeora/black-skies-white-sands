class_name SpellCompiler
extends RefCounted

# Where what a spell does is decided, and nowhere else (compute, preview, apply: the Grimoire's
# words and the cast come from the one plan this makes). It is pure: the same spell, modifiers
# and attributes give the same plan, and nothing out in the world is read or changed.
#
# A spell is its base and its steps (Roberto, November 2026). The base says how it is cast:
# its Shape gives the plan its first part (SpellShape, SpellPart). Then every step is read in
# the order it was written, and its rule **changes the part the spell has come to** and says
# which part the next step changes (StepRule.apply()): a step never adds a thing of its own
# beside what was there, which is what makes the steps blend and their order matter. What the
# spell's element gives, then what the caster's modifiers give (rings, skills), is gathered
# first, so a rule may read it (one part
# more to a split), and what they have every part do is laid on at the end. The cooldown is a
# base, what the shape, each step and each modifier weigh, less the share Intellect takes off;
# what it does is raised by Psyche. Every number here is a placeholder, his to set.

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
# sound (no shape, a step twice, a nature with no rule for one) gives a plan that says so and
# has nothing to cast.
static func compile(spell: Spell, modifiers: Array[SpellModifier], intellect: int,
		psyche: int) -> SpellPlan:
	var plan: SpellPlan = SpellPlan.new()
	plan.spell = spell
	if spell == null or not spell.sound():
		return plan
	var shape: SpellShape = SpellShape.find(spell.shape)
	plan.sound = true
	plan.potency = potency(psyche)
	var weight: float = BASE_COOLDOWN + shape.weight
	plan.element = SpellElement.find(spell.element)
	plan.lines.append(shape.line)
	if plan.element.effect != null:
		plan.element.effect.shape(plan)
		plan.lines.append(plan.element.line)
		weight += plan.element.effect.weight
	for modifier: SpellModifier in modifiers:
		if modifier == null or not modifier.applies(spell):
			continue
		modifier.shape(plan)
		plan.modifiers.append(modifier)
		plan.notes.append(modifier.line)
		weight += modifier.weight
	plan.root = SpellPart.of(shape)
	var part: SpellPart = plan.root
	for step: StringName in spell.steps:
		var rule: StepRule = StepRule.find(spell.nature, step)
		part = rule.apply(plan, part)
		plan.lines.append(rule.line)
		weight += rule.weight
	_lay_on(plan, part)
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

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Lays on a plan's parts what its modifiers have every part do (pass through, seek), and on
# the part the spell came to last what they have it end in (staying a while).
static func _lay_on(plan: SpellPlan, last: SpellPart) -> void:
	for part: SpellPart in plan.parts():
		part.pierces = part.pierces or plan.pierces
		part.seeks = maxf(part.seeks, plan.homing)
	if plan.linger > 0.0:
		last.linger += plan.linger * plan.field_scale
		last.linger_share = maxf(last.linger_share, plan.linger_share)
	pass
