class_name Bond
extends Passive

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var form: Condition = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Live only while the bearer is not in the bonded form.
func applies(bearer: Entity) -> bool:
	return super(bearer) and (form == null or not bearer.wears(form))
