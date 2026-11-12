class_name FollowerGroup
extends Node3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

const FOLLOWER: PackedScene = preload("res://world/follower.tscn")
const FLANKS: Array[float] = [1.0, -1.0]
const ALIGHT_GAP: float = 2.0

# =================================================================================================
# METHODS
# =================================================================================================

# Forms the trail: one follower body per party member behind the leader, keeping the body of
# anyone already following where they stand (so crossing a threshold or coming back from a fight
# moves nobody) and making the rest at their places. Each has what is theirs to bring: after
# the people comes the creature of everyone who summons one, and beside everyone who keeps an
# animal, the animal, indoors and out alike, kept too while their summoner or keeper is; a
# mounts of their own only outside when travel mode is not managing the party.
func form(leader: PlayerBody, party: Array[Character], afield: bool = false) -> void:
	var following: Dictionary[StringName, Follower] = {}
	var called_before: Array[Follower] = []
	var kept_before: Dictionary[int, Companion] = {}
	for old: Node in get_children():
		var walker: Follower = old as Follower
		var animal: Companion = old as Companion
		if walker != null and walker.called == null and walker.record != null:
			following[walker.record.id] = walker
		elif walker != null and walker.called != null:
			called_before.append(walker)
		elif animal != null and is_instance_valid(animal.master):
			kept_before[animal.master.get_instance_id()] = animal
		else:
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
		body.travel_mode = leader.travel_mode
		body.ways(party[index].ridden(), party[index].worn_shape())
		bodies.append(body)
	var place: int = party.size()
	var kept: int = 0
	for index: int in range(party.size()):
		var kit: Summon = party[index].summoned()
		if kit != null:
			var creature: Follower = _called_again(called_before, kit)
			if creature == null:
				creature = FOLLOWER.instantiate() as Follower
				creature.name = "Summon%d" % (index + 1)
				add_child(creature)
				creature.setup(null, leader, place)
				creature.call_as(kit)
			creature.place = place
			place += 1
		var beast: Beast = party[index].kept()
		if beast != null:
			var keeper: int = bodies[index].get_instance_id()
			var beside_them: Companion = kept_before.get(keeper) as Companion
			if beside_them != null and beside_them.creature.beast == beast:
				kept_before.erase(keeper)
				beside_them.flank = FLANKS[kept % FLANKS.size()]
			else:
				beside_them = Companion.new()
				beside_them.name = "Companion%d" % (index + 1)
				add_child(beside_them)
				beside_them.setup(bodies[index], beast, FLANKS[kept % FLANKS.size()])
			kept += 1
	var gone: Array[Node] = []
	gone.append_array(following.values())
	gone.append_array(called_before)
	gone.append_array(kept_before.values())
	for one: Node in gone:
		remove_child(one)
		one.queue_free()
	pass

# Stands everyone in the trail at their places behind the leader at once: the lift carried the
# leader alone.
func regroup() -> void:
	for child: Node in get_children():
		if child is Follower:
			(child as Follower).rejoin()
	for child: Node in get_children():
		if child is Companion:
			(child as Companion).rejoin()
	pass

# Seats every follower on foot and every summoned creature on the Tower's lift, each at the next
# of its seats (`TowerLift.seats()`).
func board(ride: TowerLift, seats: PackedVector3Array) -> void:
	var riders: Array[Follower] = walkers() + summoned()
	for index: int in range(riders.size()):
		riders[index].take_seat(ride, seats[index % maxi(seats.size(), 1)])
	pass

# Whether everyone given a seat stands at it.
func seated() -> bool:
	for one: Follower in walkers() + summoned():
		if not one.at_seat():
			return false
	return true

# Puts everyone not yet at their seat there at once.
func seat_stragglers() -> void:
	for one: Follower in walkers() + summoned():
		if not one.at_seat():
			one.sit_at_once()
	pass

# Lets everyone go of their seats, to follow the leader again; anyone not carried along with them
# (on another floor) rejoins them at once.
func alight(leader: Node3D) -> void:
	for one: Follower in walkers() + summoned():
		one.leave_seat()
		if absf(one.global_position.y - leader.global_position.y) > ALIGHT_GAP:
			one.rejoin()
	for one: Companion in companions():
		if absf(one.global_position.y - leader.global_position.y) > ALIGHT_GAP:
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

# The creatures the party called, following behind the people.
func summoned() -> Array[Follower]:
	var found: Array[Follower] = []
	for child: Node in get_children():
		var one: Follower = child as Follower
		if one != null and one.called != null:
			found.append(one)
	return found

# The beasts walking beside their owners in the party.
func companions() -> Array[Companion]:
	var found: Array[Companion] = []
	for child: Node in get_children():
		var one: Companion = child as Companion
		if one != null:
			found.append(one)
	return found

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Takes a summoned creature of a kind out of those already following, to call again; null for
# none.
func _called_again(before: Array[Follower], kit: Summon) -> Follower:
	for one: Follower in before:
		if one.called == kit:
			before.erase(one)
			return one
	return null
