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
@onready var ride: PanelContainer = %Ride
@onready var passing: Label = %Passing

var dreamer: Character = null
var guest: Character = null
var talk: Dialogue = null
var index: int = -1

var _opened: int = -1
var _where: Callable = Callable()

# =================================================================================================
# METHODS
# =================================================================================================

# Starts a conversation between two Characters and shows its first line; with `where`, a caption
# over it says, every frame, where the talk is happening (the floor a lift passes).
func open(one: Character, other: Character, spoken: Dialogue,
		where: Callable = Callable()) -> void:
	dreamer = one
	guest = other
	talk = spoken
	index = -1
	_opened = Engine.get_process_frames()
	_where = where
	ride.visible = where.is_valid()
	_tell_where()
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

# Starts hidden and keeps its focus alive (FocusKeeper).
func _ready() -> void:
	FocusKeeper.watch(root)
	root.hide()
	pass

# Keeps the caption true to where the talk is happening.
func _process(_delta: float) -> void:
	if root.visible:
		_tell_where()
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

# Writes where the talk is happening into its caption, when it has one.
func _tell_where() -> void:
	if _where.is_valid():
		passing.text = _where.call()
	pass

# Names along the foot the key that brings the next line and the one that leaves.
func _name_keys() -> void:
	Widgets.prompt_row(keys, [PackedStringArray(["interact", tr("continues")]),
			PackedStringArray(["cancel", tr("leaves")])])
	pass
