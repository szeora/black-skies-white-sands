class_name SpellAspect
extends Resource

# What a spell looks like: the colours every one of its effects is drawn in. Magic is gold, the
# colour of Rún (Roberto, November 2026), and stays gold unless a modifier makes it otherwise:
# a ring or a skill may name an aspect of its own (`SpellModifier.aspect`), which the compiler
# writes on the plan as it does everything else a modifier gives, and whoever draws the spell
# out in the world asks the plan for it. An aspect is colours and nothing of what the spell
# does: three tones (a core that goes past white, a body, and a contrast tone darker than the
# ground, which is what makes a light colour show on the white sand) and the light it throws on
# the world. It may add a layer of its own over every form the spell takes (`flourish`: the
# arcs that crackle over lightning). Every colour here is a placeholder for Roberto to repaint.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var key: StringName = &""
@export var display_name: String = ""
@export var core: Color = Color.WHITE
@export var body: Color = Color.WHITE
@export var shade: Color = Color.BLACK
@export var light: Color = Color.WHITE
@export var flourish: PackedScene = null
