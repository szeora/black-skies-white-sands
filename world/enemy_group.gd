class_name EnemyGroup
extends Node3D

# A pack standing its ground, the way Baldur's Gate 3 places its fights: every foe of the
# encounter stands in the sands where it waits, facing the party once it is near, and the fight
# starts the moment the party comes within trigger_range. It never moves, so a fight is always
# fought on the ground it stands on; the court is turned to face the way the party came
# (Overworld._on_engaged()). A pack the party fled from waits until they have left its reach
# before it can start another.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal engaged(group: EnemyGroup)

# -------------------------------------------------------------------------------------------------

const FIGURE: PackedScene = preload("res://characters/avatar.tscn")
const SPACING: float = 2.0
const ROW_GAP: float = 3.0
const TURN_RATE: float = 4.0
const REARM_MARGIN: float = 2.0

# -------------------------------------------------------------------------------------------------

@export var key: StringName = &""
@export var encounter: Encounter = null
@export var trigger_range: float = 10.0
@export var notice_range: float = 16.0

var quarry: PlayerBody = null
var figures: Array[Avatar] = []

var _armed: bool = true

# =================================================================================================
# METHODS
# =================================================================================================

# Names the player body this pack watches for.
func watch(target: PlayerBody) -> void:
	quarry = target
	pass

# The flat distance from the pack's spot to a point, ignoring height.
func gap_to(point: Vector3) -> float:
	return Walker.flat(point - global_position).length()

# Whether the pack may start a fight right now: armed, and the party close enough and touchable.
func ready_to_engage() -> bool:
	return _armed and quarry != null and quarry.touchable() \
			and gap_to(quarry.global_position) <= trigger_range

# Holds the pack back until the party has walked out of its reach, after a fight it did not win.
func disarm() -> void:
	_armed = false
	pass

# Where each foe stands, in the encounter's order (its Nightmares, then its villains), which is
# where each walks on to the court from.
func spots() -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array()
	for figure: Avatar in figures:
		found.append(figure.global_position)
	return found

# Sets every figure down on the ground under where it stands.
func settle(ground: Terrain) -> void:
	for figure: Avatar in figures:
		figure.global_position = ground.ground_at(figure.global_position)
		figure.reset_physics_interpolation()
	pass

# Fades every figure together.
func set_alpha(alpha: float) -> void:
	for figure: Avatar in figures:
		figure.set_alpha(alpha)
	pass

# How faded the pack is, 1.0 being solid.
func faded() -> float:
	return figures[0].faded() if not figures.is_empty() else 1.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Stands one figure for every foe of the encounter, in the rows they will fight in.
func _ready() -> void:
	if encounter == null:
		return
	var roll: Array[Resource] = []
	for one: Nightmare in encounter.foes:
		roll.append(one)
	for one: Character in encounter.villains:
		roll.append(one)
	var spots_at: PackedVector3Array = _layout(roll)
	for index: int in range(roll.size()):
		var figure: Avatar = FIGURE.instantiate() as Avatar
		figure.name = "Figure%d" % (index + 1)
		add_child(figure)
		figure.position = spots_at[index]
		var beast: Nightmare = roll[index] as Nightmare
		if beast != null:
			figure.set_tint(beast.tint)
			figure.scale = Vector3.ONE * beast.stature
		else:
			figure.dress(roll[index] as Character)
		figures.append(figure)
	pass

# Turns the pack to face a party that has come near, re-arms it once they have gone, and starts
# the fight when they come within reach.
func _physics_process(delta: float) -> void:
	if quarry == null:
		return
	var gap: float = gap_to(quarry.global_position)
	if gap > trigger_range + REARM_MARGIN:
		_armed = true
	if gap <= notice_range:
		for figure: Avatar in figures:
			var way: Vector3 = Walker.flat(quarry.global_position - figure.global_position)
			if way.length() > 0.01:
				figure.rotation.y = lerp_angle(figure.rotation.y, atan2(-way.x, -way.z),
						minf(TURN_RATE * delta, 1.0))
	if ready_to_engage():
		engaged.emit(self)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Where each of a roll of foes stands, in the pack's own frame: its Vanguard in front, its
# Rearguard behind, its Flanks out to the sides, each row spread wide enough for its biggest body.
func _layout(roll: Array[Resource]) -> PackedVector3Array:
	var rows: Dictionary[BattleArea.Row, Array] = {}
	for index: int in range(roll.size()):
		var row: BattleArea.Row = _row_of(roll[index])
		if not rows.has(row):
			rows[row] = []
		rows[row].append(index)
	var found: PackedVector3Array = PackedVector3Array()
	found.resize(roll.size())
	for row: BattleArea.Row in rows:
		var line: Array = rows[row]
		var wide: float = SPACING
		for index: int in line:
			wide = maxf(wide, SPACING * _stature_of(roll[index]))
		for place: int in range(line.size()):
			var across: float = (float(place) - float(line.size() - 1) * 0.5) * wide
			var spot: Vector3 = Vector3(across, 0.0, 0.0)
			if row == BattleArea.Row.VAN:
				spot.z = -ROW_GAP * 0.5
			elif row == BattleArea.Row.REAR:
				spot.z = ROW_GAP * 0.5
			else:
				spot = Vector3(ROW_GAP * 1.5 * (1.0 if place % 2 == 0 else -1.0), 0.0,
						float(place / 2) * wide)
			found[line[place]] = spot
	return found

# The row a foe fights in: a Nightmare's own, a villain's vocation's.
static func _row_of(one: Resource) -> BattleArea.Row:
	var beast: Nightmare = one as Nightmare
	if beast != null:
		return beast.row
	var person: Character = one as Character
	return person.vocation.row if person != null and person.vocation != null \
			else BattleArea.Row.VAN

# How large a foe stands.
static func _stature_of(one: Resource) -> float:
	var beast: Nightmare = one as Nightmare
	return beast.stature if beast != null else 1.0
