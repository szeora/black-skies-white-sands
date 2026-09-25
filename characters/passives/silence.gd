class_name Silence
extends Passive

# =================================================================================================
# HOOKS
# =================================================================================================

# Moving is free while the bearer is hidden.
func strides_free(bearer: Entity) -> bool:
	return stride_free or bearer.hidden()
