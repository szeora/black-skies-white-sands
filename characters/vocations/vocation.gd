class_name Vocation
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var tint: Color = Color(0.6, 0.6, 0.6)
@export var modifiers: Attributes = null
@export var row: BattleArea.Row = BattleArea.Row.VAN

# -------------------------------------------------------------------------------------------------

@export var passive: Passive = null
@export var actions: Array[Action] = []
