class_name Nightmare
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var tint: Color = Color(0.6, 0.6, 0.6)
@export var portrait: Texture2D = null
@export var row: BattleArea.Row = BattleArea.Row.VAN
@export var stature: float = 1.0
@export var alone: bool = false

# -------------------------------------------------------------------------------------------------

@export var life: int = 16
@export var energy: int = 4
@export var power: int = 0
@export var essence: int = 0
@export var initiative: int = 4
@export var guard: int = 0
@export var poise: int = 0
@export var scores: Attributes = null
@export var resists: Array[StringName] = []
@export var weak_to: Array[StringName] = []
@export var immunities: Array[Condition] = []
@export var loot: Array[Item] = []

# -------------------------------------------------------------------------------------------------

@export var actions: Array[Action] = []
@export var tactics: Tactics = null
@export var experience: int = 20
@export var currency: int = 0

# =================================================================================================
# METHODS
# =================================================================================================

# A Nightmare's skill rating, which is just the attribute behind it.
func skill(kind: Skills.Kind) -> int:
	return scores.value(Skills.attribute_of(kind)) if scores != null else 0
