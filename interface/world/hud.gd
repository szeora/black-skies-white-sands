class_name WorldHud
extends CanvasLayer

# =================================================================================================
# ELEMENTS
# =================================================================================================

@onready var purse: HBoxContainer = %Purse
@onready var cue: Label = %Cue
@onready var map: WorldMap = %Map

const NEWS_HOLD: float = 2.5
const NEWS_FADE: float = 0.5
const OVER_PAUSE: int = 65
const COIN_SIDE: float = 18.0

var _save_data: SaveData = null
var _news: Label = null
var _sora: Label = null
var _rest_layer: int = 1

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the HUD to the run and paints it.
func setup(save_data: SaveData) -> void:
	_save_data = save_data
	refresh()
	pass

# Repaints the Sora in the purse.
func refresh() -> void:
	if _save_data == null:
		return
	_sora.text = tr("%d Sora") % _save_data.inventory.currency
	pass

# The Sora as the purse reads it, for whoever asks.
func sora_text() -> String:
	return _sora.text

# Hands the corner map a fresh set of marks, the spot it keeps in its middle and the bearing the
# camera looks along (degrees), which it turns to, or holds it still with north up when the
# player has chosen so (Settings.map_turns).
func draw_map(roll: Array[MapMark], centre: Vector2, bearing: float) -> void:
	if _save_data == null:
		return
	map.turn = bearing if Settings.map_turns else 0.0
	map.show_marks(roll, _save_data.map_pins, centre)
	pass

# Shows the interact prompt, or hides it on an empty string.
func prompt(text: String) -> void:
	cue.text = text
	cue.visible = not text.is_empty() and not PauseMenu.active
	pass

# Shows a line of news across the top for a moment, such as someone joining the party.
func announce(text: String) -> void:
	_news.text = text
	_news.modulate.a = 1.0
	var fade: Tween = create_tween()
	fade.tween_interval(NEWS_HOLD)
	fade.tween_property(_news, "modulate:a", 0.0, NEWS_FADE)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts with no prompt showing, lays the news line across the top and the Sora at the bottom
# right, and stands the corner map and the Sora over the pause menu while it is open.
func _ready() -> void:
	cue.hide()
	_rest_layer = layer
	purse.add_child(Badge.of(Palette.SORA, COIN_SIDE))
	_sora = Widgets.text_in("", &"WorldLine")
	purse.add_child(_sora)
	PauseMenu.shown.connect(_on_pause_shown)
	PauseMenu.covered.connect(_on_pause_covered)
	_news = Label.new()
	_news.name = "News"
	_news.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_news.offset_left = -480.0
	_news.offset_right = 480.0
	_news.offset_top = 96.0
	_news.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_news.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_news.theme_type_variation = &"Banner"
	_news.modulate.a = 0.0
	cue.get_parent().add_child(_news)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The pause menu opening or closing: while it is open the corner map and the Sora stand over it,
# fitted into its overlay, and the prompt and the news step aside.
func _on_pause_shown(open: bool) -> void:
	layer = OVER_PAUSE if open else _rest_layer
	cue.visible = not open and not cue.text.is_empty()
	_news.visible = not open
	_on_pause_covered(false)
	pass

# A page or a panel of the pause menu covering the screen: the map and the Sora get out of its way.
func _on_pause_covered(on: bool) -> void:
	map.visible = not on
	purse.visible = not on
	pass
