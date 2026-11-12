class_name Principium
extends Resource

# One of the ten laws of the universe the races' Olrúns are tied to (SOURCE.md, The web of
# principia): its name, its Olrún, the two attributes it leads and seconds, where it stands on the
# ring (`place`, 0 at the top and on clockwise in tenths of the circle, each across from its
# duality), its colour on the web, and its Traits: its gift, its six notables and its two
# keystones (those that need its feature lie past the gift). Its wedge of the web is laid out from
# it (TraitWeb). `order` is where it stands whenever the ten are listed (Roberto, November 2026:
# Creation, Calamity, Regression, Perpetuity, Change, Equilibrium, Revocation, Domination,
# Divergence, Convergence, "always in that order"), which is not where it stands on the ring.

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

# -------------------------------------------------------------------------------------------------

@export var gift: WebTrait = null
@export var notables: Array[WebTrait] = []
@export var keystones: Array[WebTrait] = []
