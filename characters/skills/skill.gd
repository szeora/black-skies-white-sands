class_name Skill
extends Resource

# One skill of the tree (Roberto, November 2026: the web of principia reformulated as a tree
# of skills, whose paths lead toward four things: attributes, movement, sword combat and spell
# casting). Its name and its words, what kind of thing it is, and what it gives, each through
# a mechanism of its own, so a skill is data and never a branch in someone else's code:
#
# - a way of moving has nothing here but its key: the motion state it opens names that key
#   (`MotionState.skill`), and is skipped by every table until the walker knows it;
# - what it changes about the sword's swings is a SwordSkill (`sword`);
# - what it changes about the spells cast is a SpellModifier (`spell_modifier`), as a ring's;
# - what it brings to walk with its bearer (a creature, a beast, a mount, a shape) is a
#   Passive's (`passive`). Such a skill may bring a feature (`brings`); one that needs a
#   feature names it (`needs`) and does nothing without the skill that brings it; one that is
#   a form of a feature (`form_of`) excludes the other forms of it.
#
# An attribute is no Skill: the nodes between skills give those of themselves (SkillNode).
# The tree lays the skills out (SkillTree); a skill knows nothing of where it stands.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Kind { MOVEMENT, SWORD, SPELL, BOND }

const KINDS: Array[String] = ["Movement", "Sword", "Spell", "Bond"]

# -------------------------------------------------------------------------------------------------

@export var key: StringName = &""
@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var kind: Kind = Kind.SPELL

# -------------------------------------------------------------------------------------------------

@export var sword: SwordSkill = null
@export var spell_modifier: SpellModifier = null
@export var passive: Passive = null

# -------------------------------------------------------------------------------------------------

@export var brings: StringName = &""
@export var needs: Array[StringName] = []
@export var form_of: StringName = &""
