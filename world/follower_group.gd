class_name FollowerGroup
extends Node3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

const FOLLOWER: PackedScene = preload("res://world/follower.tscn")
const FLANKS: Array[float] = [1.0, -1.0]

# =================================================================================================
# METHODS
# =================================================================================================

# Forms the trail: one follower body per party member behind the leader, keeping the body of
# anyone already following where they stand (so crossing a threshold or coming back from a fight
# moves nobody) and making the rest at their places. Out in the world (`afield`), each has what
# its archetypes bring (a Knight on their mount, a Druid with a shape to take), and after the
# people comes the creature of everyone who summons one, and beside everyone who keeps an animal,
# the animal; indoors the party is only its people, on foot, out of any shape.
func form(leader: PlayerBody, party: Array[Character], afield: bool = false) -> void:
	var following: Dictionary[StringName, Follower] = {}
	for old: Node in get_children():
		var walker: Follower = old as Follower
		if walker != null and walker.called == null and walker.record != null:
			following[walker.record.id] = walker
			continue
		remove_child(old)
		old.queue_free()
	var bodies: Array[Walker] = [leader]
	for index: int in range(1, party.size()):
		var body: Follower = following.get(party[index].id) as Follower
		if body != null:
			following.erase(party[index].id)
			body.place = index
		else:
			body = FOLLOWER.instantiate() as Follower
			body.name = "Follower%d" % index
			add_child(body)
			body.setup(party[index], leader, index)
		body.indoors = not afield
		body.ways(party[index].ridden(), party[index].worn_shape())
		if not afield:
			body.take_shape(null)
		bodies.append(body)
	for gone: Follower in following.values():
		remove_child(gone)
		gone.queue_free()
	if not afield:
		return
	var place: int = party.size()
	var kept: int = 0
	for index: int in range(party.size()):
		var kit: Summon = party[index].summoned()
		if kit != null:
			var creature: Follower = FOLLOWER.instantiate() as Follower
			creature.name = "Summon%d" % (index + 1)
			add_child(creature)
			creature.setup(null, leader, place)
			creature.call_as(kit)
			place += 1
		var animal: Beast = party[index].kept()
		if animal != null:
			var beside_them: Companion = Companion.new()
			beside_them.name = "Companion%d" % (index + 1)
			add_child(beside_them)
			beside_them.setup(bodies[index], animal, FLANKS[kept % FLANKS.size()])
			kept += 1
	pass

# Stands everyone in the trail at their places behind the leader at once: the lift carried the
# leader alone.
func regroup() -> void:
	for child: Node in get_children():
		var one: Follower = child as Follower
		if one != null:
			one.rejoin()
	pass

# The party's own follower bodies in the trail: its people, and nothing they summoned.
func walkers() -> Array[Follower]:
	var found: Array[Follower] = []
	for child: Node in get_children():
		var one: Follower = child as Follower
		if one != null and one.called == null:
			found.append(one)
	return found

# The creatures the party's Summoners called, following behind the people.
func summoned() -> Array[Follower]:
	var found: Array[Follower] = []
	for child: Node in get_children():
		var one: Follower = child as Follower
		if one != null and one.called != null:
			found.append(one)
	return found

# The animals walking beside the party's Hunters.
func companions() -> Array[Companion]:
	var found: Array[Companion] = []
	for child: Node in get_children():
		var one: Companion = child as Companion
		if one != null:
			found.append(one)
	return found
