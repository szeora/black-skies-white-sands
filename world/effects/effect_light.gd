class_name EffectLight
extends OmniLight3D

# The light an effect casts on the world: a spell throws its colour on the sand and on whoever
# stands by, which shows over white where the spell's own glow cannot. It casts no shadows. Its
# colour is its effect's; what is set here is when it comes on (`delay`), how long it lasts
# (`time`, or as long as its effect) and how bright it is from first to last (`from_energy` to
# `to_energy`). In an effect that is sustained it comes up over its time, holds, and goes out
# as the effect dies.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var delay: float = 0.0
@export var time: float = 0.0
@export var from_energy: float = 4.0
@export var to_energy: float = 0.0
@export var energy_ease: float = 0.5

# =================================================================================================
# METHODS
# =================================================================================================

# Shows the light as it stands at an age of its effect, which lasts a time or is sustained,
# and is so far gone in its dying.
func show_at(age: float, whole: float, sustained: bool, dying: float) -> void:
	var own: float = age - delay
	var lasts: float = time if time > 0.0 else maxf(whole - delay, 0.001)
	visible = own >= 0.0 and (sustained or own <= lasts)
	if not visible:
		return
	var share: float = clampf(own / lasts, 0.0, 1.0)
	light_energy = lerpf(from_energy, to_energy, ease(share, energy_ease)) * (1.0 - dying) \
			if sustained else lerpf(from_energy, to_energy, ease(share, energy_ease))
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Casts no shadows.
func _ready() -> void:
	shadow_enabled = false
	pass
