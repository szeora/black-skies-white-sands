@tool
class_name ScatterKind
extends Resource

# One kind of thing the Scatter strews over the land (a tree, a bush, a weed, a root, a boulder):
# its models, where it grows, as what the ground map says there, how thick, how big, how far it is
# drawn and whether walkers bump into it. Every value is a placeholder, and a new kind is a new
# file in world/terrain/scatter/, listed on the Scatter node.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Look { FOLIAGE, ROCK, PLAIN }

# -------------------------------------------------------------------------------------------------

@export var display_name: String = ""
@export var models: Array[PackedScene] = []
@export var distant_views: Array[ShaderMaterial] = []
@export var look: Look = Look.FOLIAGE

@export_group("Where")
@export var regions: Vector2 = Vector2(0.0, 1.0)
@export var region_ease: float = 0.15
@export var life: Vector2 = Vector2(0.0, 0.0)
@export var life_most: float = 0.9
@export var rock_most: float = 0.25
@export var near_rock: Vector2 = Vector2(-1.0, 2.0)
@export var damp_most: float = 0.5
@export var steep_most: float = 30.0
@export var above_sea: float = 0.3

@export_group("How many")
@export var spacing: float = 4.0
@export var share: float = 1.0
@export var groves: float = 0.0
@export var grove_size: float = 40.0
@export var beside: ScatterKind = null
@export var beside_count: Vector2i = Vector2i(1, 2)
@export var beside_reach: Vector2 = Vector2(0.4, 1.4)

@export_group("How it looks")
@export var size: Vector2 = Vector2(0.8, 1.2)
@export var stretch: Vector2 = Vector2(1.0, 1.0)
@export var tilt: float = 0.08
@export var sink: float = 0.0
@export var follow_slope: bool = false
@export var tint: Color = Color(0.2, 0.3, 0.15)
@export var tint_swing: float = 0.15
@export var bark_tint: Color = Color(1.0, 1.0, 1.0)
@export var sway: float = 0.25
@export var flutter: float = 0.04
@export var pale: float = 0.0
@export var shadows: bool = false
@export var shadow_reach: float = 48.0
@export var reach: float = 60.0
@export var cell: float = 32.0

@export_group("Solid")
@export var solid: float = 0.0
@export var solid_height: float = 2.0
@export var solid_from: float = 0.0
