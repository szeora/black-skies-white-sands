class_name WorldHud
extends CanvasLayer

# What stands over the world while the party walks it, and nothing that can wait for the pause
# overlay (the Sora and the party are there, Roberto, October 2026): the prompt (the interact key
# on its pill beside what it does, over a hairline that draws itself whenever the offer changes), a
# line of news across the top over a rule as wide as it (Headline), and the notices of what was
# just taken, one an article, down the left under a small word and a rule of their own, and the
# party down the top left, the leader's row first and larger (PartyRow), on a soft shade laid in
# that corner as the pause overlay's sides are shaded, so the rows read on sand and sky with no
# outline of their own (Roberto, November 2026, who found the vitals beside the leader's body
# ugly). At the bottom left stand the four spells the leader has ready (SpellBar), the notices over
# them; over each foe that fights its bar (FoeBars), and at the foot of the screen's middle a
# boss's, its name over it (BossBar; Roberto, November 2026). The party, the spells and the Sora
# are up only while they are needed: in a fight, or for a while after one of them changes. Nothing
# of it stands in a box: its words are outlined, and its lines are white over the dark and black
# over the light (`Hairline.over_world`), so they read on the white sand.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const NEWS_HOLD: float = 2.5
const NEWS_FADE: float = 0.5
const NOTICE_HOLD: float = 3.0
const NOTICE_FADE: float = 0.5
const NOTICE_IN: float = 0.25
const NOTICE_PICTURE: float = 40.0
const LINGER: float = 4.0
const FADE: float = 0.5

# -------------------------------------------------------------------------------------------------

@onready var cue: VBoxContainer = %Cue
@onready var cue_row: HBoxContainer = %CueRow
@onready var cue_rule: Hairline = %CueRule
@onready var taken_head: HBoxContainer = %TakenHead
@onready var taken_rule: Hairline = %Rule
@onready var notices: VBoxContainer = %Notices
@onready var party: VBoxContainer = %Party
@onready var party_shade: TextureRect = %PartyShade
@onready var sora: SoraCounter = %Sora
@onready var sora_shade: TextureRect = %SoraShade
@onready var lock_mark: LockMark = %LockMark
@onready var spells: SpellBar = %Spells
@onready var foe_bars: FoeBars = %FoeBars
@onready var boss_bar: BossBar = %BossBar

var _news: Headline = null
var _cue_text: String = ""
var _fighting: bool = false
var _awake: float = LINGER
var _shown: float = 1.0

# =================================================================================================
# METHODS
# =================================================================================================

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

# Shows the party out in the world, a row each down the top left (PartyRow): the leader first
# and larger, with their Life and their Energy in charges (off the walker they walk as); then
# each companion, with who they are and their Life alone.
func show_party(members: Array[Character], charges: Array[Stamina]) -> void:
	Widgets.clear(party)
	for index: int in range(members.size()):
		var row: PartyRow = PartyRow.of(members[index],
				charges[index] if index == 0 and index < charges.size() else null)
		row.stirred.connect(wake)
		party.add_child(row)
	wake()
	pass

# Reads the party's vitals again, after whatever may have changed them (a blow, an item, a
# rest).
func refresh_party() -> void:
	for row: Node in party.get_children():
		if row is PartyRow:
			(row as PartyRow).refresh()
	pass

# Counts a run's Sora at the bottom right from now on (SoraCounter), where the pause overlay
# shows it too.
func watch_run(run: SaveData) -> void:
	sora.watch(run)
	pass

# Shows the four spells of the leader's book at the foot of the screen's middle, with their
# cooldowns; nothing for a leader with no book.
func watch_spells(book: SpellBook) -> void:
	spells.watch(book)
	spells.visible = spells.visible and not PauseMenu.active
	if book != null and not book.cast.is_connected(_on_spell_cast):
		book.cast.connect(_on_spell_cast)
	pass

# Says whether a fight is on (AggroWatch): while one is, what the HUD keeps for when it is
# needed stays up.
func set_fighting(on: bool) -> void:
	_fighting = on
	wake()
	pass

# Brings up what the HUD keeps for when it is needed (the party, the spells, the Sora), to
# linger a while and go again: something of it changed.
func wake() -> void:
	_awake = LINGER
	pass

# How much of what the HUD keeps for when it is needed shows now, from none to all of it.
func shown() -> float:
	return _shown

# Marks what the leader is locked on, a point in the world, or takes the mark away with none.
func mark_target(point: Node3D) -> void:
	lock_mark.mark(point)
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
	_news.say(text)
	_news.modulate.a = 1.0
	var fade: Tween = create_tween()
	fade.tween_interval(NEWS_HOLD)
	fade.tween_property(_news, "modulate:a", 0.0, NEWS_FADE)
	pass

# Puts the HUD away while a page stands over the world (the pause menu, a panel of the Tower,
# a keeper's service), and brings it back when the page closes.
func step_aside(open: bool) -> void:
	cue.visible = not open and not _cue_text.is_empty()
	_news.visible = not open
	party.visible = not open
	party_shade.visible = not open
	sora.visible = not open
	sora_shade.visible = not open
	spells.visible = not open
	foe_bars.visible = not open
	boss_bar.modulate.a = 0.0 if open else 1.0
	if not open:
		refresh_party()
	if open:
		Widgets.clear(notices)
		taken_head.hide()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Shows the party, the spells and the Sora only while they are needed (Roberto, November
# 2026, after Elden Ring): in a fight, for a while after something of them changed, while a
# spell rests or the Sora is counted, or always for a player who asked for it
# (`Settings.hud_always`); they fade in and out.
func _process(delta: float) -> void:
	_awake = maxf(_awake - delta, 0.0)
	var needed: bool = Settings.hud_always or _fighting or _awake > 0.0 or sora.counting() \
			or spells.resting()
	_shown = move_toward(_shown, 1.0 if needed else 0.0, delta / FADE)
	for part: CanvasItem in [party, party_shade, spells, sora, sora_shade]:
		part.modulate.a = _shown
	pass

# Starts with no prompt showing, lays the news line across the top, and steps aside for the
# pause menu while it is open.
func _ready() -> void:
	cue.hide()
	PauseMenu.shown.connect(_on_pause_shown)
	_news = Headline.new()
	_news.name = "News"
	_news.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_news.offset_left = -480.0
	_news.offset_right = 480.0
	_news.offset_top = 96.0
	_news.modulate.a = 0.0
	cue.get_parent().add_child(_news)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The pause menu opening or closing: while it is open the prompt and the news step aside, and
# the notices of what was just taken are put away for good: what was taken is in the bag the
# menu opens on.
func _on_pause_shown(open: bool) -> void:
	step_aside(open)
	pass

# A spell was cast: the HUD comes up to show it resting.
func _on_spell_cast(_slot: int, _plan: SpellPlan) -> void:
	wake()
	pass

# Takes a notice that has faded away down, and the small word over the notices with the last.
func _drop_notice(notice: Control) -> void:
	notices.remove_child(notice)
	notice.queue_free()
	taken_head.visible = notices.get_child_count() > 0
	pass
