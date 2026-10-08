class_name WorldHud
extends CanvasLayer

# What stands over the world while the party walks it: the Sora, the corner map, the prompt (the
# interact key on its pill beside what it does, over a hairline that draws itself whenever the
# offer changes), a line of news across the top, and the notices of what was just taken, one an
# article, down the left under a small word and a rule of their own. Nothing of it stands in a
# box: its words are outlined and its lines drawn on a dark edge (`Hairline.shadowed`), as
# everything over the world is, so they read on the white sand.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const NEWS_HOLD: float = 2.5
const NEWS_FADE: float = 0.5
const NOTICE_HOLD: float = 3.0
const NOTICE_FADE: float = 0.5
const NOTICE_IN: float = 0.25
const NOTICE_PICTURE: float = 40.0
const OVER_PAUSE: int = 65
const COIN_SIDE: float = 18.0

# -------------------------------------------------------------------------------------------------

@onready var purse: HBoxContainer = %Purse
@onready var cue: VBoxContainer = %Cue
@onready var cue_row: HBoxContainer = %CueRow
@onready var cue_rule: Hairline = %CueRule
@onready var taken_head: HBoxContainer = %TakenHead
@onready var taken_rule: Hairline = %Rule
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

# Shows the prompt beside the interact key on its pill, its hairline drawing itself under it
# when the offer is a new one, or hides it on an empty string.
func prompt(text: String) -> void:
	var fresh: bool = text != _cue_text
	_cue_text = text
	Widgets.clear(cue_row)
	if not text.is_empty():
		cue_row.add_child(Widgets.action_cap(&"interact"))
	var words: Label = Widgets.text_in(text, &"WorldLine")
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	cue_row.add_child(words)
	cue.visible = not text.is_empty() and not PauseMenu.active
	if fresh and cue.visible:
		cue_rule.draw_in()
	pass

# What the prompt says, or empty when it is hidden.
func prompt_text() -> String:
	return _cue_text

# Says an article was just taken, and how many: its picture, then its name with the count right
# after it, under any notice still showing at the bottom left and under the small word that
# heads them, whose rule runs exactly as far as the widest of them (the column is as wide as
# what it holds), fading after a little while.
func notice_item(article: Article, many: int) -> void:
	var notice: PanelContainer = PanelContainer.new()
	notice.theme_type_variation = &"Clear"
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.add_child(row)
	row.add_child(Widgets.item_picture(article, NOTICE_PICTURE))
	var called: Label = Widgets.text_in(tr(article.display_name), &"WorldLine")
	called.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	called.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(called)
	var count: Label = Widgets.text_in("×%d" % many, &"WorldLine")
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(count)
	if not taken_head.visible:
		taken_head.show()
		taken_rule.draw_in()
	notices.add_child(notice)
	notice.modulate.a = 0.0
	var life: Tween = notice.create_tween()
	life.tween_property(notice, "modulate:a", 1.0, NOTICE_IN)
	life.tween_interval(NOTICE_HOLD)
	life.tween_property(notice, "modulate:a", 0.0, NOTICE_FADE)
	life.tween_callback(_drop_notice.bind(notice))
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
		taken_head.hide()
	_on_pause_covered(false)
	pass

# Takes a notice that has faded away down, and the small word over the notices with the last.
func _drop_notice(notice: Control) -> void:
	notices.remove_child(notice)
	notice.queue_free()
	taken_head.visible = notices.get_child_count() > 0
	pass

# A page or a panel of the pause menu covering the screen: the map and the Sora get out of its way.
func _on_pause_covered(on: bool) -> void:
	map.visible = not on
	purse.visible = not on
	pass
