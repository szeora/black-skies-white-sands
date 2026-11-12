class_name RecruitPanel
extends PageFrame

# Someone met out in the world would join a party that is already three (Roberto, November
# 2026): a page as every panel is (PageFrame), which says who they are and offers to have
# them march in the place of either companion, or to send them on to the Tower. It only
# asks; whoever opened it does what is chosen (`decided`). Going back sends them to the Tower.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal decided(replaced: Character)

# -------------------------------------------------------------------------------------------------

const FACE_SIZE: float = 96.0
const PICK_HIGH: float = 56.0

# -------------------------------------------------------------------------------------------------

@onready var who: HBoxContainer = %Who
@onready var told: Label = %Told
@onready var picks: VBoxContainer = %Picks

var _one: Character = null

# =================================================================================================
# METHODS
# =================================================================================================

# Opens the page over a run for someone who would join it.
func open(save_data: SaveData, one: Character) -> void:
	_one = one
	Widgets.clear(who)
	who.add_child(Face.of(one, FACE_SIZE))
	var called: Label = Widgets.text_in(one.display_name, &"Name")
	called.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	called.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.add_child(called)
	told.text = tr("%s would march with you, but three already do.") % one.display_name
	Widgets.clear(picks)
	for companion: Character in save_data.party():
		if companion != save_data.leader():
			_pick(tr("In the Place of %s") % companion.display_name, companion)
	_pick(tr("Send %s to the Tower") % one.display_name, null)
	show()
	arrive()
	Widgets.grab_first_focus(picks)
	pass

# Who the page is asking about.
func asked_about() -> Character:
	return _one

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts hidden, keeps its focus alive (FocusKeeper), and takes going back as the Tower.
func _ready() -> void:
	super()
	FocusKeeper.watch(self)
	closed.connect(func() -> void: decided.emit(null))
	hide()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# One choice of the page: its words, and whose place it gives (none for the Tower).
func _pick(words: String, replaced: Character) -> void:
	var pip: Button = Button.new()
	pip.text = words
	pip.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	pip.custom_minimum_size = Vector2(0.0, PICK_HIGH)
	pip.focus_mode = Control.FOCUS_ALL
	pip.pressed.connect(func() -> void: decided.emit(replaced))
	picks.add_child(pip)
	pass
