class_name FoeState
extends State

# One thing a foe does: keeping its place in the band, closing on someone of the party,
# circling them, striking, backing off, reeling. The same State and StateMachine pair a walker
# has, a node each under the foe's `Machine` (`world/foe.tscn`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

var foe: Foe = null
var keep: FoeState = null
var chase: FoeState = null
var circle: FoeState = null
var strike: FoeState = null
var retreat: FoeState = null
var stagger: FoeState = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Learns the foe it moves and its sibling states.
func init() -> void:
	foe = actor as Foe
	keep = machine.find(&"Keep") as FoeState
	chase = machine.find(&"Chase") as FoeState
	circle = machine.find(&"Circle") as FoeState
	strike = machine.find(&"Strike") as FoeState
	retreat = machine.find(&"Retreat") as FoeState
	stagger = machine.find(&"Stagger") as FoeState
	pass
