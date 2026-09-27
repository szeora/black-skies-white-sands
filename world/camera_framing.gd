class_name CameraFraming
extends Resource

# How a walking camera frames the party, shared by every place it walks so each is seen alike:
# its tilt over the horizon (`angle`, degrees, below zero looking up from under the party), its
# bearing, the length of its arm at that tilt (`distance`, running from `near_distance` at the
# lowest tilt it takes to `distance` at the highest, so looking up brings it in to the party's
# feet), its lens and how far over the leader's feet it looks (`lift`: higher sets them lower on
# the screen, and shows more of the world ahead).

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var angle: float = 36.0
@export var bearing: float = 45.0
@export var distance: float = 30.0
@export var near_distance: float = 30.0
@export var fov: float = 26.0
@export var lift: float = 1.0
