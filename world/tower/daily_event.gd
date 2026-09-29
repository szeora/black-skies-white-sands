class_name DailyEvent
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var weight: float = 1.0

# -------------------------------------------------------------------------------------------------

@export var currency: int = 0
@export var arrivals: Array[Character] = []

# =================================================================================================
# METHODS
# =================================================================================================

# Applies the day's event: pays its Sora, and may bring a stranger to the tower.
func befall(save_data: SaveData, rolls: RandomNumberGenerator) -> String:
	save_data.inventory.earn(currency)
	var strangers: Array[Character] = _strangers(save_data)
	if strangers.is_empty():
		return blurb
	var one: Character = strangers[rolls.randi() % strangers.size()].copied()
	one.in_party = false
	save_data.roster.append(one)
	return tr("%s  %s joins the tower.") % [blurb, one.display_name]

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The arrivals this event could bring who are not already on the roster.
func _strangers(save_data: SaveData) -> Array[Character]:
	var found: Array[Character] = []
	for one: Character in arrivals:
		if save_data.member(one.id) == null:
			found.append(one)
	return found
