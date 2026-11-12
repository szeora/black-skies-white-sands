class_name FoeState
extends State

# One thing a foe of a pack does on its own once the pack is fighting: keeping its place in
# the wedge, closing on someone of the party, striking, reeling. The same State and
# StateMachine pair a walker has, a node each under the foe's `Machine` (`world/foe.tscn`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

var foe: Foe = null
var keep: FoeState = null
var chase: FoeState = null
var strike: FoeState = null
var stagger: FoeState = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Learns the foe it moves and its sibling states.
func init() -> void:
	foe = actor as Foe
	keep = machine.find(&"Keep") as FoeState
	chase = machine.find(&"Chase") as FoeState
	strike = machine.find(&"Strike") as FoeState
	stagger = machine.find(&"Stagger") as FoeState
	pass
