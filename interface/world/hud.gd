class_name WorldHud
extends CanvasLayer

# =================================================================================================
# ELEMENTS
# =================================================================================================

@onready var days: Label = %Days
@onready var purse: Label = %Purse
@onready var cue: Label = %Cue
@onready var map: WorldMap = %Map

const NEWS_HOLD: float = 2.5
const NEWS_FADE: float = 0.5

var _save_data: SaveData = null
var _news: Label = null

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the HUD to the run and paints it.
func setup(save_data: SaveData) -> void:
	_save_data = save_data
	refresh()
	pass

# Repaints the day, the purse and the bag.
func refresh() -> void:
	if _save_data == null:
		return
	days.text = tr("Day %d") % _save_data.day
	purse.text = tr("%d Sora   %d in the inventory") % [_save_data.inventory.currency,
			_save_data.inventory.items.size()]
	pass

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
	cue.visible = not text.is_empty()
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

# Starts with no prompt showing, and lays the news line across the top.
func _ready() -> void:
	cue.hide()
	_news = Label.new()
	_news.name = "News"
	_news.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_news.offset_left = -480.0
	_news.offset_right = 480.0
	_news.offset_top = 96.0
	_news.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_news.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_news.add_theme_font_size_override(&"font_size", 30)
	_news.add_theme_constant_override(&"outline_size", 6)
	_news.add_theme_color_override(&"font_outline_color", Color(0.04, 0.03, 0.08))
	_news.modulate.a = 0.0
	cue.get_parent().add_child(_news)
	pass
