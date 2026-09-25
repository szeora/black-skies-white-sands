class_name FollowerGroup
extends Node3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

const FOLLOWER: PackedScene = preload("res://world/follower.tscn")

# =================================================================================================
# METHODS
# =================================================================================================

# Rebuilds the trail: one follower body per party member behind the leader.
func form(leader: PlayerBody, party: Array[Character]) -> void:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	for index: int in range(1, party.size()):
		var body: Follower = FOLLOWER.instantiate() as Follower
		body.name = "Follower%d" % index
		add_child(body)
		body.setup(party[index], leader, index)
	pass

# The follower bodies currently in the trail.
func walkers() -> Array[Follower]:
	var found: Array[Follower] = []
	for child: Node in get_children():
		var one: Follower = child as Follower
		if one != null:
			found.append(one)
	return found
