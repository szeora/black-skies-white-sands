class_name Nightmare
extends Resource

# A monster (GAME.md, Nightmares): set fundamentals and attributes rather than a sheet, its own
# actions, spells and defiances, the elements it is weak to (which wear its poise) or resists
# (which land at half), and its poise.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var tint: Color = Color(0.6, 0.6, 0.6)
@export var portrait: Texture2D = null
@export var stature: float = 1.0

# -------------------------------------------------------------------------------------------------

@export var life: int = 16
@export var energy: int = 3
@export var power: int = 0
@export var essence: int = 0
@export var scores: Attributes = null
@export var poise: int = 0
@export var heavy_blow: int = 0
@export var resists: Array[StringName] = []
@export var weak_to: Array[StringName] = []
@export var immunities: Array[Condition] = []

# -------------------------------------------------------------------------------------------------

@export var actions: Array[Action] = []
@export var tactics: Tactics = null
@export var experience: int = 20
@export var currency: int = 0
@export var loot: Array[Item] = []

# =================================================================================================
# METHODS
# =================================================================================================

# A Nightmare's skill rating, which is just the attribute behind it.
func skill(kind: Skills.Kind) -> int:
	return scores.value(Skills.attribute_of(kind)) if scores != null else 0

# The damage one blow must deal to wear its poise: its own, or a quarter of its Life.
func heavy() -> int:
	return heavy_blow if heavy_blow > 0 else maxi(roundi(float(life) / 4.0), 1)
