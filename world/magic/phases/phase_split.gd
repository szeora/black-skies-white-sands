class_name PhaseSplit
extends SpellPhase

# The spell splits where it is into `parts`, spread `spread` degrees apart: each lands this
# phase's share of what it did, goes on its own way a little (`onward`, a flight) and then
# does whatever steps were still to come. The spell's plan may add parts to every split. The
# split is shown where it happens (`LOOK`), and every part is a little smaller than the whole.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LOOK: StringName = &"split"
const SHRINKS: float = 0.8

# -------------------------------------------------------------------------------------------------

@export var parts: int = 3
@export var spread: float = 25.0
@export var onward: SpellPhase = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Makes the others beside it and sends every part on.
func begin(body: Node3D) -> void:
	var bolt: SpellBody = body as SpellBody
	for one: int in range(1, parts + bolt.plan.splits):
		var side: float = 1.0 if one % 2 == 1 else -1.0
		bolt.twin(side * spread * ceilf(float(one) / 2.0), share, onward)
	bolt.lesser *= share
	bolt.girth *= SHRINKS
	bolt.display(LOOK)
	if onward != null:
		bolt.run_next(onward)
	pass
