class_name WorldHud
extends CanvasLayer

# What stands over the world while the party walks it: the Sora, the corner map, the prompt box
# (the interact key on its pill beside what it does), a line of news across the top, and the
# notices of what was just taken, one an article, down the left.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const NEWS_HOLD: float = 2.5
const NEWS_FADE: float = 0.5
const NOTICE_HOLD: float = 3.0
const NOTICE_FADE: float = 0.5
const NOTICE_IN: float = 0.25
const NOTICE_PICTURE: float = 48.0
const NOTICE_WIDE: float = 440.0
const OVER_PAUSE: int = 65
const COIN_SIDE: float = 18.0

# -------------------------------------------------------------------------------------------------

@onready var purse: HBoxContainer = %Purse
@onready var cue: PanelContainer = %Cue
@onready var cue_row: HBoxContainer = %CueRow
@onready var notices: VBoxContainer = %Notices
@onready var map: WorldMap = %Map

var _save_data: SaveData = null
var _news: Label = null
var _sora: Label = null
var _rest_layer: int = 1
var _cue_text: String = ""

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the HUD to the run, repainting the Sora whenever the bag changes, and paints it.
func setup(save_data: SaveData) -> void:
	if _save_data != null and _save_data.bag_changed.is_connected(refresh):
		_save_data.bag_changed.disconnect(refresh)
	_save_data = save_data
	_save_data.bag_changed.connect(refresh)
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

# Shows the prompt beside the interact key on its pill, or hides it on an empty string.
func prompt(text: String) -> void:
	_cue_text = text
	Widgets.clear(cue_row)
	if not text.is_empty():
		cue_row.add_child(Widgets.action_cap(&"interact"))
	var words: Label = Widgets.text_in(text, &"PromptText")
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	cue_row.add_child(words)
	cue.visible = not text.is_empty() and not PauseMenu.active
	pass

# What the prompt says, or empty when it is hidden.
func prompt_text() -> String:
	return _cue_text

# Says an article was just taken, and how many: a notice, as wide as every other, with its
# picture, then its name and the count on one line, under any notice still showing at the bottom
# left, fading after a little while.
func notice_item(article: Article, many: int) -> void:
	var notice: PanelContainer = PanelContainer.new()
	notice.theme_type_variation = &"Plate"
	notice.custom_minimum_size = Vector2(NOTICE_WIDE, 0.0)
	notice.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.add_child(row)
	row.add_child(Widgets.item_picture(article, NOTICE_PICTURE))
	var called: Label = Widgets.text_in(tr(article.display_name), &"Strong")
	called.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	called.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	called.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	called.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(called)
	var count: Label = Widgets.text_in("×%d" % many, &"Strong")
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(count)
	notices.add_child(notice)
	notice.modulate.a = 0.0
	var life: Tween = notice.create_tween()
	life.tween_property(notice, "modulate:a", 1.0, NOTICE_IN)
	life.tween_interval(NOTICE_HOLD)
	life.tween_property(notice, "modulate:a", 0.0, NOTICE_FADE)
	life.tween_callback(notice.queue_free)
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
# fitted into its overlay, the prompt and the news step aside, and the notices of what was just
# taken are put away for good: what was taken is in the bag the menu opens on.
func _on_pause_shown(open: bool) -> void:
	layer = OVER_PAUSE if open else _rest_layer
	cue.visible = not open and not _cue_text.is_empty()
	_news.visible = not open
	if open:
		Widgets.clear(notices)
	_on_pause_covered(false)
	pass

# A page or a panel of the pause menu covering the screen: the map and the Sora get out of its way.
func _on_pause_covered(on: bool) -> void:
	map.visible = not on
	purse.visible = not on
	pass
