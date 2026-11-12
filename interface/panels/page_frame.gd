class_name PageFrame
extends Control

# The frame a panel of the Tower stands in, which is a page's (Roberto, October 2026: whatever
# was not yet on the interface's page was to be brought onto it; these stood as dark boxes in
# the middle of the screen, each with a bar that said Close). It stands on the panels every
# screen stands on (PanelLayout, Layout; Roberto, November 2026): on the left one the panel's
# name, large, over a hairline as wide as its column, and under it the panel's facts as figures
# under small words (`side`, `set_facts()`); on one wide panel what the panel holds (`body`);
# and at the foot, under the panels, the key that leaves it named on a button that can be
# pressed as well. Back and the pause key both leave it (`closed`). A panel is a scene
# that inherits this one, filling `Body`, and a script that extends this one.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal closed()

# -------------------------------------------------------------------------------------------------

@export var title: String = "":
	set = set_title

# -------------------------------------------------------------------------------------------------

@onready var heading: Label = %Heading
@onready var rule: Hairline = %Rule
@onready var side: VBoxContainer = %Side
@onready var body: VBoxContainer = %Body
@onready var back: PromptButton = %Back

# =================================================================================================
# METHODS
# =================================================================================================

# Names the page, in the words the string table holds.
func set_title(named: String) -> void:
	title = named
	if heading != null:
		heading.text = named
	pass

# Names the page in words already in the player's language (a keeper's name and trade).
func name_page(named: String) -> void:
	heading.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	set_title(named)
	pass

# Sets a row of facts as figures, each a small word over what it counts: a pair of the word,
# already in the player's language, and the figure, and a colour for the stroke under it when
# the fact has one that means something.
func set_facts(row: HBoxContainer, facts: Array[Array]) -> void:
	Widgets.clear(row)
	for fact: Array in facts:
		row.add_child(Widgets.figure_column(fact[0], fact[1],
				fact[2] if fact.size() > 2 else Color.TRANSPARENT))
	pass

# Brings the page in as a page comes: its rule drawing itself from its star, and what it holds
# in the order it is read.
func arrive() -> void:
	rule.draw_in()
	var parts: Array[Control] = []
	for part: Node in body.get_children():
		if part is Control:
			parts.append(part as Control)
	Widgets.arrive(parts)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Names the page and the key that leaves it.
func _ready() -> void:
	heading.text = title
	back.name_key(&"cancel", tr("Back"))
	back.pressed.connect(func() -> void: closed.emit())
	AudioManager.give_sound(back, &"back")
	pass

# Back and the pause key leave the page while it is up.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed(&"cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		AudioManager.play_press(&"back")
		closed.emit()
	pass
