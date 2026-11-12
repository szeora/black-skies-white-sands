class_name SpellPhase
extends Resource

# One thing a spell does, for as long as it takes: a flight, a burst, a stay. A spell's body
# out in the world (SpellBody) runs its phases one after another, each on the body where the
# last one left it, which is why the order a spell was written in changes what it does. A kind
# of phase is a script of its own extending this one (`world/magic/phases/`), with its numbers
# as exports set on the rule that names it (StepRule); a new kind is a new file, and nothing
# here is edited for it. A phase keeps what it counts in itself, so every body is given copies
# of its own. `share` is how much of the spell's damage a blow of this phase lands.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var share: float = 1.0

# =================================================================================================
# METHODS
# =================================================================================================

# Whether this phase carries the spell somewhere: a bolt no step sends is loosed of itself.
func travels() -> bool:
	return false

# =================================================================================================
# HOOKS
# =================================================================================================

# The phase begins on a body, where the one before it left it.
func begin(_body: Node3D) -> void:
	pass

# One physics tick of the phase; true once it is over and the next may begin.
func tick(_body: Node3D, _delta: float) -> bool:
	return true

# A blow of the body's landed on a hurt box while this phase lasted.
func on_hit(_body: Node3D, _hurt: Area3D) -> void:
	pass

# The phase is over, or the body is ending in the middle of it.
func end(_body: Node3D) -> void:
	pass
