class_name Conversation
extends CanvasLayer

# A conversation between the Dreamer and someone else, over the world: their two models either
# side, whoever speaks in the light and the other dimmed, and between them what is said. It is set
# as a Character's profile is (CharacterProfile; Roberto, October 2026: the dialogue was to follow
# the interface's new look): the speaker's name in its own face, every name one size, with their
# cognomen under it at the size every cognomen takes, the two standing on a horizon that sets out,
# with its star, from the speaker's side and draws itself whenever the speaker changes; under the
# horizon the words; all of it on the pane a page's panel is, so nothing read stands on the world,
# and the keys named along the foot under it. Where the talk happens while something goes on (the
# lift riding), a small word over a rule of its own width says what, straight on the world.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal closed()

# -------------------------------------------------------------------------------------------------

const NAME_SHARE: float = 0.6
const NAME_ROOM_UNKNOWN: float = 576.0

# -------------------------------------------------------------------------------------------------

@onready var root: Control = %Root
@onready var left: DialogueBust = %Left
@onready var right: DialogueBust = %Right
@onready var naming: VBoxContainer = %Naming
@onready var called: FitLine = %Called
@onready var epithet: Label = %Epithet
@onready var horizon: Hairline = %Horizon
@onready var words: Label = %Words
@onready var keys: HBoxContainer = %Keys
@onready var ride: VBoxContainer = %Ride
@onready var passing: Label = %Passing

var dreamer: Character = null
var guest: Character = null
var talk: Dialogue = null
var index: int = -1

var _opened: int = -1
var _where: Callable = Callable()
var _voice: int = -1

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
	_voice = -1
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

# Advances to the next line, switching speaker, name and bust, and closing at the end.
func next_line() -> void:
	index += 1
	if talk == null or index >= talk.lines.size():
		close()
		return
	if index > 0:
		AudioManager.play_press(AudioManager.PRESS_SOUND)
	var line: Line = talk.lines[index]
	var ours: bool = line.voice == Line.Voice.DREAMER
	_fit_names()
	words.text = talk.spoken(line, dreamer, guest)
	_turn_to(line.voice)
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

# Starts hidden, keeps its focus alive (FocusKeeper), and sets the speaker's name again whenever
# the room it has changes.
func _ready() -> void:
	FocusKeeper.watch(root)
	naming.resized.connect(_fit_names)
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

# Sets the name of whoever speaks the line shown at the size every name takes, or smaller when it
# is too long for its share of the pane (a width the pane has not been laid out yet stands in for
# it the first time), and their cognomen under it at the size every cognomen takes.
func _fit_names() -> void:
	if talk == null or index < 0 or index >= talk.lines.size():
		return
	var speaker: Character = dreamer if talk.lines[index].voice == Line.Voice.DREAMER else guest
	var room: float = naming.size.x * NAME_SHARE
	called.fit(speaker.display_name, room if room > 0.0 else NAME_ROOM_UNKNOWN)
	epithet.text = speaker.epithet()
	pass

# Turns the name and the horizon to the side of whoever speaks now: the Dreamer's on the left,
# the other's on the right, the horizon setting out from there and drawing itself when the
# speaker has changed.
func _turn_to(voice: Line.Voice) -> void:
	var ours: bool = voice == Line.Voice.DREAMER
	for line: Control in [called, epithet]:
		line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if ours \
				else Control.SIZE_SHRINK_END
	horizon.backwards = not ours
	if _voice != voice:
		horizon.draw_in()
	_voice = voice
	horizon.queue_redraw()
	pass

# Writes where the talk is happening into its caption, when it has one.
func _tell_where() -> void:
	if _where.is_valid():
		passing.text = _where.call()
	pass

# Names along the foot the key that brings the next line and the one that leaves, in the
# outlined words of what stands over the world.
func _name_keys() -> void:
	Widgets.prompt_row(keys, [PackedStringArray(["interact", tr("continues")]),
			PackedStringArray(["cancel", tr("leaves")])], true)
	pass
