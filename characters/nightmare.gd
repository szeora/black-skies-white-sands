class_name Nightmare
extends Resource

# A monster (SOURCE.md, Nightmares): set fundamentals and attributes rather than a sheet, its own
# Actions (at least one costing no Power, so it can always act), the elements it is weak to
# (which wear its poise) or resists (which land at half), the Conditions it is immune to, its
# poise, the elements its empowered Actions lay (`affinities`), and how many Actions it takes a
# turn: one, and a boss two (`actions_per_turn`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var tint: Color = Color(0.6, 0.6, 0.6)
@export var portrait: Texture2D = null
@export var model: PackedScene = null
@export var stature: float = 1.0

# -------------------------------------------------------------------------------------------------

@export var life: int = 16
@export var power: int = 4
@export var essence: int = 0
@export var guard: int = 0
@export var scores: Attributes = null
@export var poise: int = 0
@export var heavy_blow: int = 0
@export var resists: Array[StringName] = []
@export var weak_to: Array[StringName] = []
@export var immunities: Array[Condition] = []

# -------------------------------------------------------------------------------------------------

@export var actions: Array[Action] = []
@export var affinities: Array[StringName] = []
@export var actions_per_turn: int = 1
@export var tactics: Tactics = null
@export var temper: FoeTemper = null
@export var experience: int = 20
@export var currency: int = 0
@export var loot: Array[Item] = []

# =================================================================================================
# METHODS
# =================================================================================================

# The damage one blow must deal to wear its poise: its own, or a quarter of its Life.
func heavy() -> int:
	return heavy_blow if heavy_blow > 0 else maxi(roundi(float(life) / 4.0), 1)
