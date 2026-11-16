class_name WorldBiome
extends Resource

# One rectangle of the placeholder world (WorldLayout): what ground it is, painted onto the
# terrain's maps by the plain maker. Where it stands (`area`, in world metres, X east and Z
# south) and what the ground map holds there (TerrainSnapshot.laid_at(): `rock`, `damp`,
# `life` and the `region` the music, the grass and the trees read: 1 the desert, 0.5 the
# canyon's golden grass, 0.2 the green hills, 0 the forest), its colour seen from above
# (`colour`, sRGB), and how much both are stirred by a slow noise so it is not one flat tone
# (`life_swing`, `colour_swing`). A biome later in the layout's list is painted over the ones
# before it, which is how a stone floor is laid under a city on the hills. Every number is a
# placeholder of mine for Roberto, who moves and resizes these in the inspector.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export var area: Rect2 = Rect2(-50.0, -50.0, 100.0, 100.0)
@export_range(0.0, 1.0) var region: float = 1.0
@export_range(0.0, 1.0) var life: float = 0.0
@export_range(0.0, 1.0) var life_swing: float = 0.0
@export_range(0.0, 1.0) var rock: float = 0.0
@export_range(0.0, 1.0) var damp: float = 0.0
@export var colour: Color = Color(0.9, 0.91, 0.92)
@export_range(0.0, 0.5) var colour_swing: float = 0.03
