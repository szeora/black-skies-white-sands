class_name Shape
extends Resource

# The beast a Druid changes into (GAME.md, Archetypes; KITS.md, Wild Shape): the body they wear,
# the two Skills that take their class's place while they wear it, the attribute that stands in
# for another (Strength for Psyche), and how much more of a blow each barrier of their Guard
# takes (`guard_scale`). A placeholder until each Character has their own.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export var beast: Beast = null
@export var skills: Array[Action] = []
@export var stands_in: Attributes.Kind = Attributes.Kind.STRENGTH
@export var stands_for: Attributes.Kind = Attributes.Kind.PSYCHE
@export var guard_scale: float = 1.5
@export var pace_scale: float = 1.25
