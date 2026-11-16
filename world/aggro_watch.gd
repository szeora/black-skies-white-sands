class_name AggroWatch
extends Node

# Whether anything out in the world is after the party (Roberto, November 2026: the HUD is
# there only when it is needed, as Elden Ring's is, and aggro is what sets the battle music).
# It asks every band each tick (`EnemyGroup.hunting()`) and says when a fight begins and,
# once nothing has been after the party for a moment (`grace`), when it is over: a band that
# loses the party and finds it again a breath later does not end the fight and begin another.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal began()
signal ended()

# -------------------------------------------------------------------------------------------------

const GROUP: StringName = &"aggro_watch"

# -------------------------------------------------------------------------------------------------

@export var grace: float = 3.0

# -------------------------------------------------------------------------------------------------

var on: bool = false

var _calm: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Whether a fight is on in the world running now, for what may not be done in one (travel):
# false where there is no world.
static func fight_on(tree: SceneTree) -> bool:
	var watch: AggroWatch = tree.get_first_node_in_group(GROUP) as AggroWatch
	return watch != null and watch.on

# Whether any band is after the party right now.
func hunted() -> bool:
	for node: Node in get_tree().get_nodes_in_group(EnemyGroup.GROUP):
		var band: EnemyGroup = node as EnemyGroup
		if band != null and band.hunting():
			return true
	return false

# =================================================================================================
# HOOKS
# =================================================================================================

# Stands where whoever asks whether a fight is on can find it.
func _ready() -> void:
	add_to_group(GROUP)
	pass

# Begins a fight the tick a band is after the party, and ends it once none has been for a
# moment.
func _physics_process(delta: float) -> void:
	if hunted():
		_calm = 0.0
		if not on:
			on = true
			began.emit()
		return
	if not on:
		return
	_calm += delta
	if _calm >= grace:
		on = false
		ended.emit()
	pass
