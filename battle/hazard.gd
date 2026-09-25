class_name Hazard
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Look { EMBER, SHEET, SHROUD, BLOOM, THORNS }

# -------------------------------------------------------------------------------------------------

@export var display_name: String = ""
@export var rounds: int = 2
@export var tint: Color = Color(1.0, 1.0, 1.0, 0.25)

# -------------------------------------------------------------------------------------------------

@export var look: Look = Look.EMBER
@export var vfx_tint: Color = Color(1.0, 0.55, 0.18)
@export var vfx_deep: Color = Color(0.4, 0.08, 0.02)
@export var vfx_strength: float = 1.0
@export var vfx_speed: float = 1.0
@export var vfx_grain: float = 3.0
@export var vfx_motes: int = 48
@export var vfx_life: float = 1.6
@export var vfx_rise: float = 1.6
@export var vfx_gravity: float = 0.4
@export var vfx_spread: float = 25.0
@export var vfx_swirl: float = 0.6
@export var vfx_curl: float = 0.0
@export var vfx_embers: int = 0
@export var vfx_reach: float = 1.0
@export var vfx_erosion: float = 0.55
@export var vfx_density: float = 0.4
@export var vfx_light: float = 0.0

# -------------------------------------------------------------------------------------------------

@export var ward: int = 0
@export var condition: Condition = null
@export var mend: int = 0
@export var cleanse: bool = false
@export var spare_source: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# What this hazard does, as one readable clause list for the preview.
func describe() -> String:
	var marks: PackedStringArray = []
	if condition != null:
		marks.append("lays %s on whoever stands there" % condition.display_name)
	if mend > 0:
		marks.append("mends %d Life a round for allies" % mend)
	if cleanse:
		marks.append("clears their banes")
	if ward > 0:
		marks.append("wards %d" % ward)
	return "; ".join(marks)
