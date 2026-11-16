class_name SpellBook
extends Node

# The four spells a mage has ready, and their cooldowns (Roberto, November 2026: four set
# spells on the D-pad's Down, Up, Right and Left, each with a cooldown of its own; on a
# keyboard they are 1 Left, 2 Up, 3 Right and 4 Down, as the pad lays them). It is a
# node of the walker who casts; it keeps no spell of its own, only which the run has equipped
# (`learn()`), and compiles one as it is cast, with what its mage wears and holds at that
# moment, so the cast is always the plan the Grimoire shows. Casting has the plan's first
# part cast from the mage (`SpellBody.cast()`: as many bodies as it has of itself, where its
# shape stands them), then the lesser copies a modifier gives beside it, and starts the slot's
# cooldown.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal cast(slot: int, plan: SpellPlan)
signal changed()

# -------------------------------------------------------------------------------------------------

const SLOTS: int = 4
const AIM_REACH: float = 30.0
const AIM_CONE: float = 0.5
const COPY_ASIDE: float = 0.7
const CAST: StringName = &"cast"
const HAND: Vector3 = Vector3(0.0, 0.1, -0.7)

# -------------------------------------------------------------------------------------------------

var mage: Character = null
var spells: Array[Spell] = [null, null, null, null]

var _left: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _whole: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _gave_back: Array[bool] = [false, false, false, false]
var _casts: Array[int] = [0, 0, 0, 0]

# =================================================================================================
# METHODS
# =================================================================================================

# Takes the spells a mage has equipped, a slot each; a slot whose spell changed is ready.
func learn(who: Character, equipped: Array[Spell]) -> void:
	mage = who
	for slot: int in range(SLOTS):
		var given: Spell = equipped[slot] if slot < equipped.size() else null
		if (given == null) != (spells[slot] == null) \
				or (given != null and not given.same_as(spells[slot])):
			_left[slot] = 0.0
			_whole[slot] = 0.0
		spells[slot] = given
	changed.emit()
	pass

# The spell in a slot, or none.
func spell_at(slot: int) -> Spell:
	return spells[slot] if slot >= 0 and slot < SLOTS else null

# The plan of the spell in a slot as its mage would cast it now, or none for an empty slot.
func plan_at(slot: int) -> SpellPlan:
	var spell: Spell = spell_at(slot)
	return mage.plan_of(spell) if spell != null and mage != null else null

# Whether a slot holds a spell that can be cast now.
func rested(slot: int) -> bool:
	return spell_at(slot) != null and mage != null and _left[slot] <= 0.0

# How many seconds a slot's cooldown has still to run.
func cooldown_left(slot: int) -> float:
	return _left[slot] if slot >= 0 and slot < SLOTS else 0.0

# How much of a slot's cooldown has still to run, from all of it to none.
func cooldown_share(slot: int) -> float:
	if slot < 0 or slot >= SLOTS or _whole[slot] <= 0.0:
		return 0.0
	return clampf(_left[slot] / _whole[slot], 0.0, 1.0)

# Casts the spell in a slot for a walker: its body is set off at their hand, heading the way
# they face and aimed at what they are locked on or the foe most nearly ahead, the copies its
# plan has beside it; and the slot begins its cooldown. The bodies made, or none when the slot
# is empty, still resting, or its spell not sound.
func loose(slot: int, caster: Walker) -> Array[SpellBody]:
	var made: Array[SpellBody] = []
	if not rested(slot) or caster == null:
		return made
	var plan: SpellPlan = plan_at(slot)
	if plan == null or not plan.sound or plan.root == null:
		return made
	made = _launch(plan, caster, 1.0)
	_whole[slot] = plan.cooldown
	_left[slot] = plan.cooldown
	_gave_back[slot] = false
	_casts[slot] += 1
	if plan.refund > 0.0:
		for body: SpellBody in made:
			body.tree_exiting.connect(_on_body_gone.bind(body, slot, _casts[slot],
					plan.refund), CONNECT_ONE_SHOT)
	cast.emit(slot, plan)
	return made

# Looses a spell out of a swing of the sword (a skill of the tree's): the spell itself, as its
# mage would cast it, at a share of what it does, with no slot and no cooldown of its own.
func loose_from_swing(spell: Spell, caster: Walker, share: float) -> Array[SpellBody]:
	var none: Array[SpellBody] = []
	if spell == null or mage == null or caster == null:
		return none
	var plan: SpellPlan = mage.plan_of(spell)
	if not plan.sound or plan.root == null:
		return none
	return _launch(plan, caster, share)

# Ends every cooldown at once.
func rest_all() -> void:
	for slot: int in range(SLOTS):
		_left[slot] = 0.0
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Runs the cooldowns down.
func _physics_process(delta: float) -> void:
	for slot: int in range(SLOTS):
		_left[slot] = maxf(_left[slot] - delta, 0.0)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Casts a plan from a walker, heading the way they face and aimed at what they are locked on
# or the foe most nearly ahead: the spell and the copies its plan has beside it, each landing
# a share of what it does, all one casting (SpellCasting, which every body made knows). The
# cast is shown at the hand (`CAST`).
func _launch(plan: SpellPlan, caster: Walker, share: float) -> Array[SpellBody]:
	var made: Array[SpellBody] = []
	var room: Node = caster.get_parent()
	var at: Node3D = _aim(caster)
	var casting: SpellCasting = SpellCasting.new()
	for copy: int in range(plan.copies + 1):
		var off: float = 0.0
		if copy > 0:
			off = COPY_ASIDE * ceilf(float(copy) / 2.0) * (1.0 if copy % 2 == 1 else -1.0)
		made.append_array(SpellBody.cast(plan, plan.root, caster, at,
				SpellBody.origin_of(caster, off), true,
				share * (1.0 if copy == 0 else plan.copy_share), room, off, casting, copy))
	if not made.is_empty():
		made[0].displayed.emit(CAST, 1.0, SpellBody.origin_of(caster) * HAND)
	return made

# A body of a spell that gives cooldown back is gone (asked as it leaves the tree, after its
# last blow has looked): if it struck anything, the slot it was cast from has that share of
# what is left of its cooldown taken off, once a cast, and only while that cast is still the
# slot's latest.
func _on_body_gone(body: SpellBody, slot: int, cast_of: int, share: float) -> void:
	if cast_of != _casts[slot] or body.struck.is_empty() or _gave_back[slot]:
		return
	_gave_back[slot] = true
	_left[slot] *= 1.0 - share
	pass

# What a spell cast by a walker is aimed at: the foe they are locked on, or else the nearest
# foe within reach that stands roughly the way they face; none when there is none.
func _aim(caster: Walker) -> Node3D:
	if is_instance_valid(caster.quarry):
		var held: Node3D = caster.quarry
		while held != null and not held is Foe:
			held = held.get_parent() as Node3D
		return held if held != null else caster.quarry
	var found: Foe = null
	var nearest: float = AIM_REACH
	for node: Node in get_tree().get_nodes_in_group(Foe.GROUP):
		var foe: Foe = node as Foe
		if foe == null or not foe.lockable():
			continue
		var off: Vector3 = Walker.flat(foe.global_position - caster.global_position)
		if off.length() < nearest and off.normalized().dot(caster.heading) >= AIM_CONE:
			nearest = off.length()
			found = foe
	return found
