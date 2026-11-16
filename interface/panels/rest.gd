class_name RestPanel
extends PageFrame

# A rest at a site (the Tower's Berth, or a site out in the world: RestSite): what there is to
# mend, as figures; the button that rests, which mends everyone, brings back every band beaten
# but the bosses (SaveData.rest_at()) and saves the journey; and what came of it. A page as every
# panel of the Tower is (PageFrame). Whether any band came back goes out with `rested`, since the
# world is loaded anew for them.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal rested(returning: bool)

# -------------------------------------------------------------------------------------------------

@onready var facts: HBoxContainer = %Facts
@onready var tidings: Label = %Tidings
@onready var sleep: Button = %Sleep

var _save_data: SaveData = null
var _site: StringName = SaveData.TOWER_SITE
var _spot: Vector2 = Vector2.ZERO

# =================================================================================================
# METHODS
# =================================================================================================

# Opens the rest page over the run, for the site rested at (the Tower's Berth unless another is
# named), headed with its name, and where on the map it stands.
func open(save_data: SaveData, site: StringName = SaveData.TOWER_SITE, called: String = "",
		spot: Vector2 = Vector2.ZERO) -> void:
	_save_data = save_data
	_site = site
	_spot = spot
	name_page(called if not called.is_empty() else tr(title))
	tidings.text = ""
	_refresh()
	show()
	arrive()
	_take_focus()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the rest button and starts hidden. Keeps its focus alive (FocusKeeper).
func _ready() -> void:
	super()
	FocusKeeper.watch(self)
	sleep.pressed.connect(_on_sleep)
	hide()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Repaints the party's state: what a rest would mend.
func _refresh() -> void:
	var hurt: int = 0
	for one: Character in _save_data.roster:
		hurt += one.life_lost
	set_facts(facts, [[tr("Wounds to Mend"), str(hurt), Palette.LIFE]])
	pass

# Rests: everyone mends, the bands beaten come back but the bosses, the run is saved, and the
# panel repaints.
func _on_sleep() -> void:
	AudioManager.play_press(&"rest")
	var returning: bool = _save_data.rest_at(_site, _spot)
	var said: PackedStringArray = [tr("Everyone rests and mends.")]
	if returning:
		said.append(tr("The bands beaten are back."))
	said.append(_stow())
	tidings.text = "\n".join(said)
	_refresh()
	rested.emit(returning)
	pass

# Saves on its own after the rest, and says whether it was kept.
func _stow() -> String:
	return tr("The journey is saved.") if GameState.autosave(true) != null \
			else tr("The rest went unkept.")

# Puts keyboard focus on the first usable control.
func _take_focus() -> void:
	Widgets.grab_first_focus(body)
	pass
