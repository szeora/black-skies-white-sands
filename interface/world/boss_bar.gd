class_name BossBar
extends VBoxContainer

# The boss's bar on the world's HUD, at the foot of the screen's middle with its name centred over
# it (Roberto, November 2026; after the bar of this developer's other game): the Life of a band
# marked as a boss (`EnemyGroup.boss`), all of its foes' together, shown while it is after the
# party (`EnemyGroup.hunting()`), with the damage it has taken of late as one number over the bar's
# end. When the band falls the bar empties, its white runs down, and it goes. It looks the bands up
# each frame (`EnemyGroup.GROUP`), so nothing has to tell it of them.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SUM_HOLD: float = 1.5
const FALLEN_STAY: float = 2.0
const FADE: float = 0.5

# -------------------------------------------------------------------------------------------------

@onready var called: Label = %Called
@onready var life: LifeBar = %BossLife
@onready var number: Label = %BossSum

var band: EnemyGroup = null
var sum: int = 0

var _whole: int = 0
var _seen: int = 0
var _sum_left: float = 0.0
var _gone: float = 0.0
var _watching: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# The Life a band has left, all of its foes' together.
static func life_of(group: EnemyGroup) -> int:
	var total: int = 0
	for foe: Foe in group.foes:
		total += foe.life if is_instance_valid(foe) else 0
	return total

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts with no boss to show.
func _ready() -> void:
	visible = false
	pass

# Takes up a boss band that begins to fight, follows the Life it has left, and lets it go a
# moment after it falls, or as soon as it gives the fight up.
func _process(delta: float) -> void:
	if not _watching:
		_look_for_one()
		return
	if _gone > 0.0 or not is_instance_valid(band):
		_leave(delta)
		return
	var left: int = BossBar.life_of(band)
	if left < _seen:
		sum += _seen - left
		_sum_left = SUM_HOLD
	_seen = left
	life.show_life(left, _whole)
	_sum_left = maxf(_sum_left - delta, 0.0)
	if _sum_left <= 0.0:
		sum = 0
	number.text = str(sum) if sum > 0 else ""
	if left <= 0 or band.mood == EnemyGroup.Mood.FALLEN:
		_leave(delta)
	elif not band.hunting():
		_drop()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Finds a boss band that is fighting, and shows its name and its Life whole or as it stands.
func _look_for_one() -> void:
	for node: Node in get_tree().get_nodes_in_group(EnemyGroup.GROUP):
		var group: EnemyGroup = node as EnemyGroup
		if group == null or not group.boss or not group.hunting() or group.foes.is_empty():
			continue
		band = group
		_watching = true
		_whole = 0
		for foe: Foe in group.foes:
			_whole += foe.whole
		_seen = BossBar.life_of(group)
		sum = 0
		_gone = 0.0
		called.text = tr(group.encounter.display_name) if group.encounter != null else ""
		life.show_life(_seen, _whole, true)
		number.text = ""
		modulate.a = 1.0
		visible = true
		return
	pass

# The boss fell: the bar stays empty while its white runs down, then fades and is put away.
func _leave(delta: float) -> void:
	_gone += delta
	life.show_life(0, maxi(_whole, 1))
	_sum_left = maxf(_sum_left - delta, 0.0)
	if _sum_left <= 0.0:
		number.text = ""
	modulate.a = clampf((FALLEN_STAY - _gone) / FADE, 0.0, 1.0)
	if _gone >= FALLEN_STAY:
		_drop()
	pass

# Puts the bar away, to look for a boss anew.
func _drop() -> void:
	band = null
	_watching = false
	_gone = 0.0
	sum = 0
	visible = false
	pass
