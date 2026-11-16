class_name SpellCasting
extends RefCounted

# One cast of a spell out in the world (SpellBook.loose(), a swing's spell): every body it
# makes, now and later, its own and its copies', what its parts end in and what they are made
# again as (SpellBody.cast() and every body's `_close()` add them here), so that whoever cast it
# can ask what of it is still held from the hand. A held shape (`SpellShape.held`: the beam;
# Roberto, November 2026) roots its caster for as long as any body of it is held: waiting its
# moment, doing what it does or coming back. The caster's cast turns them meanwhile by no more
# than the quickest held part may turn (`turn_rate()`), leaning toward what a seeking part is
# cast at (`seeking()`, `target()`), and a blow that reels the caster puts it all out
# (`put_out()`). It keeps, too, where the several of a part close on one point to become one
# (`gathering_for()`, SpellGathering): one gathering a part whose several join, in each making
# of the spell and each copy of it, so the copies' and the second making's several join apart.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var bodies: Array[SpellBody] = []

var _gatherings: Dictionary[String, SpellGathering] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# Counts a body as this cast's.
func add(body: SpellBody) -> void:
	bodies.append(body)
	pass

# Where the several of a part close on one point in one making of the spell (`lineage`, which
# also tells its copies apart), made the first time it is asked for, expecting so many.
func gathering_for(part: SpellPart, lineage: int, many: int) -> SpellGathering:
	var key: String = "%d:%d" % [part.get_instance_id(), lineage]
	if not _gatherings.has(key):
		_gatherings[key] = SpellGathering.new(part, many, lineage)
	return _gatherings[key]

# Whether any body of the cast is still held from its caster's hand.
func holding() -> bool:
	return not held_bodies().is_empty()

# The bodies of the cast still held from the hand.
func held_bodies() -> Array[SpellBody]:
	var found: Array[SpellBody] = []
	for body: SpellBody in bodies:
		if is_instance_valid(body) and not body.is_queued_for_deletion() and body.holds_caster():
			found.append(body)
	return found

# How fast the caster of what is held may turn it, in degrees a second: as fast as the
# quickest held part, a quicker part turning quicker.
func turn_rate() -> float:
	var most: float = 0.0
	for body: SpellBody in held_bodies():
		most = maxf(most, body.part.shape.turn * body.part.speed)
	return most

# How strongly what is held seeks its foe: the most any held part does.
func seeking() -> float:
	var most: float = 0.0
	for body: SpellBody in held_bodies():
		most = maxf(most, body.part.seeks)
	return most

# What what is held was cast at, or none.
func target() -> Node3D:
	for body: SpellBody in held_bodies():
		if is_instance_valid(body.target):
			return body.target
	return null

# Puts out everything still held: its caster let go of it, a blow reeling them.
func put_out() -> void:
	for body: SpellBody in held_bodies():
		body.finish()
	pass
