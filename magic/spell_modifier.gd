class_name SpellModifier
extends Resource

# What a ring worn or a Trait of the web changes about the spells its bearer casts (Roberto,
# November 2026: a ring that makes a spell arc to the foes near the one it strikes, a passive
# that has created magic followed by little copies of itself). It is applied to the plan as it
# is compiled (`shape()`), so the Grimoire's words and the cast both carry it. The plain kinds
# are numbers set on the resource; one with a rule of its own extends this and overrides
# `shape()`. `only_first` keeps it to spells begun with one Principium; `weight` is the seconds
# it adds to the cooldown. Placeholders, both of them.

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

# =================================================================================================
# METHODS
# =================================================================================================

# Whether this changes a spell: any, or only one begun with its Principium.
func applies(spell: Spell) -> bool:
	return only_first.is_empty() or (not spell.steps.is_empty() and spell.steps[0] == only_first)

# =================================================================================================
# HOOKS
# =================================================================================================

# Changes a plan being compiled: the most arcs and copies any modifier gives, and its potency
# over the others'.
func shape(plan: SpellPlan) -> void:
	plan.potency *= potency
	if arcs > plan.arcs:
		plan.arcs = arcs
		plan.arc_reach = arc_reach
		plan.arc_share = arc_share
	if copies > plan.copies:
		plan.copies = copies
		plan.copy_share = copy_share
	pass
