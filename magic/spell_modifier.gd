class_name SpellModifier
extends Resource

# What a ring worn or a skill of the tree changes about the spells its bearer casts (Roberto,
# November 2026: a ring that makes a spell arc to the foes near the one it strikes, a passive
# that has created magic followed by little copies of itself; the skills of the tree are
# modifiers themselves). It is applied to the plan as it is compiled (`shape()`), so the
# Grimoire's words and the cast both carry it. The plain kinds are numbers set on the
# resource, each off unless set: arcs to foes near the one struck, copies beside the spell,
# Life given back for what a blow takes (`siphon`), more for every foe struck (`per_foe`),
# the struck foe's blows held back (`silence`, in seconds), flights that seek (`homing`), one
# more part to every split (`splits`), draws that reach further (`draw_scale`), fields that
# last longer (`field_scale`), bursts that break out again (`burst_repeats`), spells that pass
# through what they strike (`pierces`), a spell that stays a while where it ends and strikes
# on (`linger`, in seconds, at `linger_share` a beat), and a share of the cooldown given back
# when the spell struck (`refund`). They are written on the plan before its steps are read, so
# a step's rule may read them, and the compiler lays on the parts what is every part's. It may
# leave something on a foe it strikes: its blows stagger through a wind-up (`staggers`), throw
# the foe back (`push`, in metres a second), or have it bear a status for a while (`status`,
# `status_time`; one that wears Life away takes `status_share` of the blow every
# `status_tick`: FoeStatus). An element is such a modifier (SpellElement.effect). It may
# also change what a spell of pure Rún is made of (`element`: gold is what magic is until one
# does; the last modifier to name one has it, and a spell that has an element of its own
# keeps that). One with a rule of its own extends this and overrides `shape()`. `only_first`
# keeps it to spells begun with one Principium; `weight` is the seconds it adds to the
# cooldown. Placeholders, all of them.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var line: String = ""
@export var only_first: StringName = &""
@export var weight: float = 0.0
@export var potency: float = 1.0
@export var arcs: int = 0
@export var arc_reach: float = 6.0
@export var arc_share: float = 0.5
@export var copies: int = 0
@export var copy_share: float = 0.35

# -------------------------------------------------------------------------------------------------

@export var siphon: float = 0.0
@export var per_foe: float = 0.0
@export var silence: float = 0.0
@export var homing: float = 0.0
@export var splits: int = 0
@export var draw_scale: float = 1.0
@export var field_scale: float = 1.0
@export var burst_repeats: int = 0
@export var burst_repeat_share: float = 0.5
@export var pierces: bool = false
@export var linger: float = 0.0
@export var linger_share: float = 0.25
@export var refund: float = 0.0
@export var element: SpellElement = null

# -------------------------------------------------------------------------------------------------

@export var staggers: bool = false
@export var push: float = 0.0
@export var status: StringName = &""
@export var status_time: float = 0.0
@export var status_tick: float = 0.0
@export var status_share: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Whether this changes a spell: any, or only one begun with its Principium.
func applies(spell: Spell) -> bool:
	return only_first.is_empty() or (not spell.steps.is_empty() and spell.steps[0] == only_first)

# =================================================================================================
# HOOKS
# =================================================================================================

# Changes a plan being compiled: the most arcs and copies any modifier gives, its potency
# over the others', its numbers added to or multiplied over theirs, the longest stay any gives
# the spell's end, what it leaves on a foe (the last status any names), and its element in
# place of the pure Rún of a plan that has none of its own.
func shape(plan: SpellPlan) -> void:
	plan.potency *= potency
	if arcs > plan.arcs:
		plan.arcs = arcs
		plan.arc_reach = arc_reach
		plan.arc_share = arc_share
	if copies > plan.copies:
		plan.copies = copies
		plan.copy_share = copy_share
	plan.siphon += siphon
	plan.per_foe += per_foe
	plan.silence += silence
	plan.homing = maxf(plan.homing, homing)
	plan.splits += splits
	plan.draw_scale *= draw_scale
	plan.field_scale *= field_scale
	if burst_repeats > plan.burst_repeats:
		plan.burst_repeats = burst_repeats
		plan.burst_repeat_share = burst_repeat_share
	plan.pierces = plan.pierces or pierces
	plan.refund = minf(plan.refund + refund, SpellPlan.REFUND_MOST)
	if linger > plan.linger:
		plan.linger = linger
		plan.linger_share = linger_share
	plan.staggers = plan.staggers or staggers
	plan.push = maxf(plan.push, push)
	if not status.is_empty():
		plan.status = status
		plan.status_time = status_time
		plan.status_tick = status_tick
		plan.status_share = status_share
	if element != null and plan.element.plain():
		plan.element = element
	pass

