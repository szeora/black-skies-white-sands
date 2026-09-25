class_name ControlIdle
extends State

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets go of everything, since it is nobody's turn to give orders.
func enter() -> void:
	(machine as PlayerController).release()
	pass
