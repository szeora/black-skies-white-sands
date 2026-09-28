class_name Flora
extends Resource

# One kind of plant: where it grows (the ground it wants), how thick, and what its blades look like
# and how they move. Every blade is built along a curve from a handful of numbers
# (assets/shaders/blade.gdshaderinc), so the same look drives the grass field on the land
# (GrassField, where `density` times `blades` is the blades a square metre of the most alive
# ground) and the weed and seagrass Vegetation scatters in patches (`density` patches a square
# metre, `blades` a patch). The weed and seagrass wear their tints in the desert and their wild
# tints everywhere else. Every value is a placeholder for Roberto to tune.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Ground { FERTILE, RIVERBED, SEABED }
enum Motion { WIND, CURRENT, SWELL }

# -------------------------------------------------------------------------------------------------

@export var display_name: String = ""
@export var ground: Ground = Ground.FERTILE
@export var motion: Motion = Motion.WIND
@export var density: float = 3.0
@export var spread: float = 7.0
@export var deepest: float = 0.0
@export var shallowest: float = 0.0

# -------------------------------------------------------------------------------------------------

@export var blades: int = 14
@export var patch_reach: float = 0.3
@export var height: float = 0.45
@export var height_swing: float = 0.45
@export var width: float = 0.035
@export var lean: float = 0.35
@export var root_tint: Color = Color(0.13, 0.16, 0.12)
@export var tip_tint: Color = Color(0.52, 0.58, 0.44)
@export var dry_tint: Color = Color(0.62, 0.58, 0.46)
@export var wild_root_tint: Color = Color(0.05, 0.12, 0.06)
@export var wild_tip_tint: Color = Color(0.3, 0.52, 0.24)
@export var wild_dry_tint: Color = Color(0.55, 0.62, 0.35)
@export var sway: float = 0.35
@export var flutter: float = 0.04
