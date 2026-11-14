class_name Principium
extends Resource

# One of the ten laws of the universe the races' Olrúns are tied to: its name, its Olrún, the
# two attributes it leads and seconds, where it stands on the ring (`place`, 0 at the top and
# on clockwise in tenths of the circle, each across from its duality), its colour on the tree,
# and its skills: the three its path leads to (`skills`, in the order they are reached), and,
# where it has one, what it brings to walk with its bearer (`bond`, at the head of its
# column) and that bond's own skills past it (`bond_skills`). Its wedge of the tree is laid
# out from it (SkillTree). `mark` is the sign it is known by wherever it is shown small (a
# white line drawing the interface tints: a sprout for Creation, a skull for Calamity; a
# placeholder of mine, as all the marks are). `order` is where it stands whenever the ten
# are listed (Roberto, November 2026: Creation, Calamity, Regression, Perpetuity, Change,
# Equilibrium, Revocation, Domination, Divergence, Convergence, "always in that order"),
# which is not where it stands on the ring.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var key: StringName = &""
@export var display_name: String = ""
@export var olrun: String = ""
@export_multiline var blurb: String = ""
@export var lead: Attributes.Kind = Attributes.Kind.STRENGTH
@export var second: Attributes.Kind = Attributes.Kind.DEXTERITY
@export var place: int = 0
@export var order: int = 0
@export var tint: Color = Color.WHITE
@export var mark: Texture2D = null

# -------------------------------------------------------------------------------------------------

@export var skills: Array[Skill] = []
@export var bond: Skill = null
@export var bond_skills: Array[Skill] = []
