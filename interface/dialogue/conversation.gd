class_name Conversation
extends CanvasLayer

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal closed()

# -------------------------------------------------------------------------------------------------

@onready var root: Control = %Root
@onready var left: DialogueBust = %Left
@onready var right: DialogueBust = %Right
@onready var plates: HBoxContainer = %Plates
@onready var called: Label = %Called
@onready var epithet: Label = %Epithet
@onready var words: Label = %Words
@onready var keys: HBoxContainer = %Keys

var dreamer: Character = null
var guest: Character = null
var talk: Dialogue = null
var index: int = -1

var _opened: int = -1

# =================================================================================================
# METHODS
# =================================================================================================

# Starts a conversation between two Characters and shows its first line.
func open(one: Character, other: Character, spoken: Dialogue) -> void:
	dreamer = one
	guest = other
	talk = spoken
	index = -1
	_opened = Engine.get_process_frames()
	left.seat(one)
	right.seat(other)
	_name_keys()
	root.show()
	next_line()
	pass

# Whether a conversation is running.
func active() -> bool:
	return root.visible

# Advances to the next line, switching speaker, plate and bust, and closing at the end.
func next_line() -> void:
	index += 1
	if talk == null or index >= talk.lines.size():
		close()
		return
	if index > 0:
		AudioManager.play_press(AudioManager.PRESS_SOUND)
	var line: Line = talk.lines[index]
	var ours: bool = line.voice == Line.Voice.DREAMER
	var speaker: Character = dreamer if ours else guest
	called.text = speaker.display_name
	epithet.text = speaker.epithet()
	words.text = talk.spoken(line, dreamer, guest)
	plates.alignment = BoxContainer.ALIGNMENT_BEGIN if ours else BoxContainer.ALIGNMENT_END
	left.speak(ours)
	right.speak(not ours)
	(left if ours else right).react(line.mood)
	pass

# Closes the conversation and announces it.
func close() -> void:
	if not root.visible:
		return
	root.hide()
	AudioManager.play_press(&"back")
	closed.emit()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts hidden, names its keys again whenever the device in hand changes, and keeps its focus
# alive (FocusKeeper).
func _ready() -> void:
	FocusKeeper.watch(root)
	Settings.device_changed.connect(func(_pad: bool) -> void: _name_keys())
	root.hide()
	pass

# Interact advances, cancel closes; both ignored on the frame it opened.
func _unhandled_input(event: InputEvent) -> void:
	if not root.visible or Engine.get_process_frames() == _opened:
		return
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"select") \
			or event.is_action_pressed(&"ui_accept"):
		next_line()
	elif event.is_action_pressed(&"cancel"):
		close()
	else:
		return
	get_viewport().set_input_as_handled()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Names along the foot the key that brings the next line and the one that leaves, as the device
# in hand calls them.
func _name_keys() -> void:
	Widgets.prompt_row(keys, [PackedStringArray([Settings.hint_for(&"interact"), tr("continues")]),
			PackedStringArray([Settings.hint_for(&"cancel"), tr("leaves")])])
	pass
