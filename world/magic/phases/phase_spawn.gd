class_name PhaseSpawn
extends SpellPhase

# Another of the spell is made where it is, and goes its own way: a lesser body landing this
# phase's share, running the one phase named here (`sent`, a flight) and nothing after. The
# spell itself goes straight on to its next step.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var sent: SpellPhase = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Makes the other.
func begin(body: Node3D) -> void:
	if sent != null:
		(body as SpellBody).twin(0.0, share, sent, false)
	pass
