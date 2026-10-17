class_name PartyRiding
extends Node3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Phase { AFOOT, MOUNTING, MOUNTED, DISMOUNTING }

const HORSE: Beast = preload("res://characters/beasts/spectral_horse.tres")
const BOARD_TIME: float = 1.5
const ALIGHT_TIME: float = 1.25
const BASE_REACH: float = TowerBuilding.PLATFORM \
		+ TowerBuilding.STEP_DEPTH * float(TowerBuilding.STEPS - 1) + 2.0

var phase: Phase = Phase.AFOOT
var leader: PlayerBody = null
var trail: FollowerGroup = null
var tower: Tower = null
var record: SaveData = null

var _clock: float = 0.0
var _fading: Array[Creature] = []

# =================================================================================================
# METHODS
# =================================================================================================

# Enables party travel mounts, restoring the saved choice only outside the Tower's base.
func setup(body: PlayerBody, followers: FollowerGroup, home: Tower, run: SaveData) -> void:
	leader = body
	trail = followers
	tower = home
	record = run
	leader.mount_requested.connect(toggle)
	record.world_riding = record.world_riding and _clear()
	phase = Phase.MOUNTED if record.world_riding else Phase.AFOOT
	sync()
	pass

# Matches freshly dressed or newly enlisted party bodies to the shared travel mode.
func sync() -> void:
	if record == null:
		return
	if leader.indoors:
		record.world_riding = false
		phase = Phase.AFOOT
	for rider: Walker in riders():
		if record.world_riding and not rider.riding():
			rider.take_shape(null)
			rider.saddle(HORSE)
		elif not record.world_riding and rider.riding():
			rider.saddle(null)
	pass

# Toggles all party members together; held input, menus and midair requests cannot interrupt it.
func toggle() -> bool:
	if leader == null or busy() or leader.is_frozen() or leader.airborne \
			or leader.swimming or leader.sliding:
		return false
	if phase == Phase.AFOOT and not _clear():
		return false
	_begin(phase == Phase.AFOOT)
	return true

# Whether a summon or dismissal animation currently owns the movement hold.
func busy() -> bool:
	return phase == Phase.MOUNTING or phase == Phase.DISMOUNTING

# The actual party members, excluding their animals and summoned combat creatures.
func riders() -> Array[Walker]:
	var found: Array[Walker] = [leader]
	found.append_array(trail.walkers())
	return found

# =================================================================================================
# HOOKS
# =================================================================================================

# Steps one transition clock and automatically dismisses mounts before the Tower's steps.
func _physics_process(delta: float) -> void:
	if leader == null:
		return
	if not busy():
		if phase == Phase.MOUNTED and not leader.is_frozen() and not _clear():
			_begin(false)
		return
	_clock += delta
	var mounting: bool = phase == Phase.MOUNTING
	var duration: float = BOARD_TIME if mounting else ALIGHT_TIME
	var share: float = clampf(_clock / duration, 0.0, 1.0)
	for horse: Creature in _fading:
		if is_instance_valid(horse):
			horse.set_alpha(smoothstep(0.0, 0.6, share) if mounting \
					else 1.0 - smoothstep(0.25, 1.0, share))
	if _clock < duration + 0.1:
		return
	if not mounting:
		for horse: Creature in _fading:
			if is_instance_valid(horse):
				horse.queue_free()
	_fading.clear()
	phase = Phase.MOUNTED if mounting else Phase.AFOOT
	leader.thaw(PlayerBody.Hold.MOUNT)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Begins existing saddle entry or exit animations and spectral fades for every rider at once.
func _begin(mounting: bool) -> void:
	phase = Phase.MOUNTING if mounting else Phase.DISMOUNTING
	record.world_riding = mounting
	_clock = 0.0
	_fading.clear()
	leader.freeze(PlayerBody.Hold.MOUNT)
	var duration: float = BOARD_TIME if mounting else ALIGHT_TIME
	for rider: Walker in riders():
		rider.velocity = Vector3.ZERO
		if rider is Follower:
			(rider as Follower).pause(duration + 0.25)
		var horse: Creature = null
		if mounting:
			rider.take_shape(null)
			horse = Creature.new()
			horse.name = "Mount"
			add_child(horse)
			horse.wear(HORSE)
			horse.global_transform = rider.global_transform
			horse.global_position += rider.global_basis.x * Avatar.SADDLE_ASIDE
			rider.board(horse, duration)
			horse.set_alpha(0.0)
		else:
			horse = rider.alight(duration)
			if horse != null:
				horse.reparent(self)
		if horse != null:
			_fading.append(horse)
	AudioManager.play_press(&"equip" if mounting else &"unequip")
	pass

# All party members must stand outdoors clear of the Tower's stairs to summon their horses.
func _clear() -> bool:
	if leader.indoors:
		return false
	for rider: Walker in riders():
		if Walker.flat(rider.global_position - tower.global_position).length() < BASE_REACH:
			return false
	return true
