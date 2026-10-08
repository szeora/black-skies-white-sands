class_name ResultScreen
extends CanvasLayer

# The close of a fight, laid over its closing shot (Battle.hail(): the camera in front of the
# winners as they strike their poses). The verdict stands large across the top, the screen's one
# large word, written out letter by letter over a hairline as wide as it is, with how the fight
# went under that in small capitals; at the foot a board says what it gave and what it took, in
# figures under small words, as a Character's facts are set — the party's level, its experience
# drawing itself along a line between the level and what the fight added (ProgressLine),
# rolling over into each level it reaches, the Sora, then under a rule the spoils by name, the
# scars and the losses — with the key that moves on in a row of its own, so nothing the board
# says can ever run under it. A press while the line draws finishes it; the next moves on.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal moved_on()

# -------------------------------------------------------------------------------------------------

const REVEAL_TIME: float = 0.5
const BOARD_DELAY: float = 0.25
const FILL_DELAY: float = 0.75
const FILL_TIME: float = 1.5
const SEPARATOR: String = "   ·   "

# -------------------------------------------------------------------------------------------------

@onready var root: Control = %Root
@onready var head: VBoxContainer = %Head
@onready var verdict: Label = %Verdict
@onready var summary: Label = %Summary
@onready var board: PanelContainer = %Board
@onready var under: Hairline = %Under
@onready var level_row: VBoxContainer = %Level
@onready var rank: Label = %Rank
@onready var earned: VBoxContainer = %Earned
@onready var gained: Label = %Gained
@onready var purse: VBoxContainer = %Purse
@onready var coin: Label = %Coin
@onready var bar: ProgressLine = %Bar
@onready var rise: Label = %Rise
@onready var rule: Hairline = %Rule
@onready var haul: HBoxContainer = %Haul
@onready var spoils: Label = %Spoils
@onready var tolls: Label = %Tolls
@onready var onward: PromptButton = %Onward

var result: BattleResult = null

var _shown_level: int = 0
var _fill: Tween = null
var _opened: int = -1

# =================================================================================================
# METHODS
# =================================================================================================

# Fills the screen from a finished battle and brings it in: the verdict, then the board, then
# the experience filling its bar.
func show_result(tale: BattleResult) -> void:
	result = tale
	AudioManager.play_sound(&"won" if tale.won else &"fell")
	verdict.text = tr("Game Over") if tale.perished \
			else tr("Victory") if tale.won else tr("Defeat")
	summary.text = _summary(tale)
	var growing: bool = tale.experience_before >= 0
	level_row.visible = growing
	earned.visible = growing
	bar.visible = growing
	rise.hide()
	_shown_level = 0
	if growing:
		_show_experience(float(tale.experience_before))
	_fill_spoils(tale)
	_fill_tolls(tale)
	rule.visible = (growing or purse.visible) and (haul.visible or tolls.visible)
	_span_under()
	_name_key()
	_opened = Engine.get_process_frames()
	show()
	_reveal(growing)
	pass

# Whether the experience is still filling its bar.
func filling() -> bool:
	return _fill != null and _fill.is_valid() and _fill.is_running()

# Finishes the fill at once, every level it reaches announced.
func finish_fill() -> void:
	if _fill != null and _fill.is_valid():
		_fill.kill()
	_fill = null
	if result != null and result.experience_before >= 0:
		_show_experience(float(result.experience_before + result.experience))
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts hidden, and moves on when its key or its button is pressed.
func _ready() -> void:
	hide()
	onward.pressed.connect(_on_onward)
	pass

# Interact, accept or the battle's confirm press the button; ignored on the frame it opened.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or Engine.get_process_frames() == _opened:
		return
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept") \
			or event.is_action_pressed(&"battle_confirm"):
		get_viewport().set_input_as_handled()
		onward.pressed.emit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# How the fight went, in one line: its rounds, the foes put down, and how many of the party fell.
func _summary(tale: BattleResult) -> String:
	var parts: PackedStringArray = [tr_n("%d round", "%d rounds", tale.rounds) % tale.rounds,
			tr_n("%d foe down", "%d foes down", tale.slain) % tale.slain]
	if tale.lost > 0:
		parts.append(tr("%d of the party fell") % tale.lost)
	return SEPARATOR.join(parts)

# What a win brought home: the Sora as a figure, then every spoil by name; nothing for a loss.
func _fill_spoils(tale: BattleResult) -> void:
	var parts: PackedStringArray = []
	if tale.won:
		for spoil: Item in tale.loot:
			parts.append(spoil.title())
	coin.text = "+%d" % tale.currency
	purse.visible = tale.won
	spoils.text = SEPARATOR.join(parts)
	haul.visible = not parts.is_empty()
	pass

# Sets the hairline under the verdict as wide as the verdict is written, a star at its middle.
func _span_under() -> void:
	var wide: float = verdict.get_theme_font(&"font").get_string_size(verdict.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, verdict.get_theme_font_size(&"font_size")).x
	under.custom_minimum_size.x = wide
	under.dismount()
	under.ride_to(wide * 0.5)
	pass

# What the fight cost: every scar, everyone lost for good, and what became of the Dreamer.
func _fill_tolls(tale: BattleResult) -> void:
	var lines: PackedStringArray = tale.scars.duplicate()
	for one: Character in tale.lost_forever:
		lines.append(tr("%s is gone for good") % one.display_name)
	if tale.banished:
		lines.append(tr("The Dreamer wakes at the tower"))
	if tale.perished:
		lines.append(tr("The Dreamer is dead. This journey is over."))
	tolls.text = "\n".join(lines)
	tolls.visible = not lines.is_empty()
	pass

# Names the key that moves on, and where it leads.
func _name_key() -> void:
	onward.name_key(&"interact", tr("Return to the Title")
			if result != null and result.perished else tr("Continue"))
	pass

# Shows the party's experience at a sum on its way up: the level it buys, how far into the next
# its bar stands (full at the last level), and what the fight has added so far; a level reached
# on the way is heard and announced.
func _show_experience(points: float) -> void:
	var whole: int = floori(points)
	var level: int = SaveData.level_for(whole)
	bar.max_value = float(SaveData.step_after(level))
	bar.value = bar.max_value if level >= Character.LEVEL_CAP \
			else float(SaveData.toward_for(whole))
	rank.text = str(level)
	gained.text = "+%d" % (whole - result.experience_before)
	if _shown_level > 0 and level > _shown_level:
		AudioManager.play_press(&"raise")
		rise.text = tr("Level %d reached: take it on the Party page") % level
		rise.show()
	_shown_level = level
	pass

# Brings the screen in: the verdict written out as the heading fades in, the board after it,
# and the experience filling its bar once both are up.
func _reveal(growing: bool) -> void:
	head.modulate.a = 0.0
	board.modulate.a = 0.0
	verdict.visible_ratio = 0.0
	under.draw_in(REVEAL_TIME)
	rule.draw_in(REVEAL_TIME, REVEAL_TIME + BOARD_DELAY)
	var show_in: Tween = create_tween()
	show_in.tween_property(head, "modulate:a", 1.0, REVEAL_TIME)
	show_in.parallel().tween_property(verdict, "visible_ratio", 1.0, REVEAL_TIME)
	show_in.tween_property(board, "modulate:a", 1.0, REVEAL_TIME).set_delay(BOARD_DELAY)
	if not growing:
		return
	_fill = create_tween()
	_fill.tween_interval(REVEAL_TIME + BOARD_DELAY + FILL_DELAY)
	_fill.tween_method(_show_experience, float(result.experience_before),
			float(result.experience_before + result.experience), FILL_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	pass

# The button pressed: a fill still running is finished first; otherwise the screen moves on.
func _on_onward() -> void:
	if filling():
		finish_fill()
		return
	moved_on.emit()
	pass
