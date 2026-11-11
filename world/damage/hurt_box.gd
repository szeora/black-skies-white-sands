class_name HurtBox
extends Area3D

# The receiving side of a blow: a volume a HitBox can find, on the layer of whose it is
# (`PhysicsLayers.FOE_HURT`, `PARTY_HURT`). It decides nothing: it says it was struck
# (`damaged`) and its owner answers. One that is not `active` is passed through, which is how
# its owner stops being hittable for a while.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal damaged(hit: HitBox)

# -------------------------------------------------------------------------------------------------

var active: bool = true

# =================================================================================================
# METHODS
# =================================================================================================

# Makes the box hittable, or lets blows pass through it.
func set_active(on: bool) -> void:
	active = on
	pass

# A hit box found this one: says so, for its owner to answer.
func take_hit(hit: HitBox) -> void:
	damaged.emit(hit)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# A hurt box is found and finds nothing itself.
func _ready() -> void:
	monitoring = false
	pass
