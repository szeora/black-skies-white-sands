class_name ElementDose
extends Resource

# Stacks of one element an Action lays on each target (GAME.md, Elements).

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var element: Element = null
@export var stacks: int = 1

# =================================================================================================
# METHODS
# =================================================================================================

# One dose of an element, made on the spot.
static func of(kind: Element, count: int) -> ElementDose:
	var made: ElementDose = ElementDose.new()
	made.element = kind
	made.stacks = count
	return made
