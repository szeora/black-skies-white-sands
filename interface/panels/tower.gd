class_name TowerPanel
extends PageFrame

# The Tower's own page: how high it stands, what Sora the party holds and what the next floor
# costs, as figures; the floors raised so far and what each opens; and the button that raises
# it. A page as every panel of the Tower is (PageFrame).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal raised()

# -------------------------------------------------------------------------------------------------

@onready var facts: HBoxContainer = %Facts
@onready var rooms: Label = %Rooms
@onready var lift: Button = %Lift

var _save_data: SaveData = null

# =================================================================================================
# METHODS
# =================================================================================================

# Opens the tower page over the run.
func open(save_data: SaveData) -> void:
	_save_data = save_data
	_refresh()
	show()
	arrive()
	_take_focus()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the raise button and starts hidden. Keeps its focus alive (FocusKeeper).
func _ready() -> void:
	super()
	FocusKeeper.watch(self)
	lift.pressed.connect(_on_lift)
	hide()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Repaints the tower level, the cost of the next floor and what it opens.
func _refresh() -> void:
	set_facts(facts, [[tr("Tower Level"), str(_save_data.tower_level)],
			[tr("Sora Held"), str(_save_data.inventory.currency), Palette.SORA],
			[tr("To Raise It"), str(_save_data.raise_cost())]])
	var lines: PackedStringArray = []
	for one: TowerFloor in _save_data.rooms(GameState.facilities()):
		lines.append("%s — %s" % [tr(one.display_name), tr(one.blurb)])
	rooms.text = "\n".join(lines) if lines.size() > 0 \
			else tr("Nothing above the ground floor yet.")
	lift.disabled = not _save_data.may_raise()
	pass

# Pays for the next floor, raises the tower and announces it.
func _on_lift() -> void:
	if _save_data.raise_tower():
		AudioManager.play_press(&"raise")
		raised.emit()
	else:
		AudioManager.play_press(&"refuse")
	_refresh()
	pass

# Puts keyboard focus on the first usable control.
func _take_focus() -> void:
	if not Widgets.grab_first_focus(body):
		back.grab_focus()
	pass
