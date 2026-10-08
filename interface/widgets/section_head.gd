class_name SectionHead
extends MarginContainer

# The head of a section of a page: its name, in title case as every name in the interface is,
# and a hairline running on from it to the section's far side, in place of a box round what
# follows. It keeps room of its own round it, the theme's (`SectionHead`, SkinMaker): a little
# under its name, so the section's first line never sits against it, and more over it, so the
# section reads as begun and not as one more line of the one before. A head that opens its
# column has nothing before it to stand off, and takes none over it (`SectionHeadFirst`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const GAP: int = 16
const KIND: StringName = &"SectionHead"
const KIND_FIRST: StringName = &"SectionHeadFirst"

# -------------------------------------------------------------------------------------------------

@export var title: String = "":
	set = set_title

var _named: Label = null

# =================================================================================================
# METHODS
# =================================================================================================

# A head for a section whose name is already in the player's language.
static func of(named: String) -> SectionHead:
	var head: SectionHead = SectionHead.new()
	head._named.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	head.title = named
	return head

# Names the section.
func set_title(named: String) -> void:
	title = named
	if _named != null:
		_named.text = named
	pass

# The section's name as it is written on the page.
func shown() -> String:
	return _named.text

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the head: its name, and the hairline that runs on from it.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = KIND
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", GAP)
	add_child(row)
	_named = Widgets.text_in(title, &"Heading")
	_named.name = "Heading"
	row.add_child(_named)
	var rule: Hairline = Hairline.new()
	rule.name = "Rule"
	rule.start = Hairline.End.RING
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(rule)
	pass

# Takes its room over it only when something stands before it in its column.
func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE or what == NOTIFICATION_MOVED_IN_PARENT:
		theme_type_variation = KIND if get_index() > 0 else KIND_FIRST
	pass
