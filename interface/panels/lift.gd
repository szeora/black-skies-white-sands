class_name LiftPanel
extends PageFrame

# The floors the Tower's lift can be sent to, picked from its deck: one button a floor, the
# roof first and the ground floor last, as they stand over one another, the one the lift stands
# at barred. Picking a floor sends the lift there and closes the page. A page as every panel of
# the Tower is (PageFrame).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal chosen(index: int)

# -------------------------------------------------------------------------------------------------

const ROW_HIGH: float = 44.0

# -------------------------------------------------------------------------------------------------

@onready var facts: HBoxContainer = %Facts
@onready var floors: VBoxContainer = %Floors

# =================================================================================================
# METHODS
# =================================================================================================

# The name a floor of the Tower goes by: the ground floor (floor 0), a numbered floor counted up
# from it (Floor 1 to Floor 10), or the roof over the last.
static func floor_name(index: int) -> String:
	if index <= 0:
		return TranslationServer.translate("Ground Floor")
	if index >= TowerBuilding.FLOORS:
		return TranslationServer.translate("The Roof")
	return TranslationServer.translate("Floor %d") % index

# Opens the page on the floors there are, the lift's own floor barred and named over them, the
# focus on the next floor up (or down, from the roof).
func open(at: int) -> void:
	Widgets.clear(floors)
	set_facts(facts, [[tr("The Lift Stands At"), LiftPanel.floor_name(at)]])
	var first: Button = null
	for index: int in range(TowerBuilding.FLOORS, -1, -1):
		var pick: Button = Button.new()
		pick.text = LiftPanel.floor_name(index)
		pick.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		pick.custom_minimum_size = Vector2(0.0, ROW_HIGH)
		pick.disabled = index == at
		pick.pressed.connect(func() -> void: chosen.emit(index))
		floors.add_child(pick)
		if index == mini(at + 1, TowerBuilding.FLOORS) and index != at \
				or at == TowerBuilding.FLOORS and index == at - 1:
			first = pick
	show()
	arrive()
	if first != null:
		first.grab_focus()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts hidden, and keeps its focus alive (FocusKeeper).
func _ready() -> void:
	super()
	FocusKeeper.watch(self)
	hide()
	pass
