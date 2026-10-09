class_name Headline
extends VBoxContainer

# A line of words that stands on the world for a moment, over a hairline exactly as wide as they
# are: the world's news ("Gwendolyn joins you") and the fight's banner ("Elinor's Turn"). Nothing
# of it stands in a box (Roberto, October 2026: boxes over the world looked out of place beside the
# drawn pages; these stood on a slanted dark band): its words are outlined in the theme (`Banner`),
# and its rule is white over the dark and black over the light (`Hairline.over_world`), so both
# read on the white sand and on the dark sky. Its rule draws itself whenever it is given new words;
# whoever holds it fades it in and out.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const STYLE: StringName = &"Banner"

# -------------------------------------------------------------------------------------------------

var _words: Label = null
var _rule: Hairline = null

# =================================================================================================
# METHODS
# =================================================================================================

# Says a line, already in the player's language, its rule drawing itself under it as wide as
# the words.
func say(said: String) -> void:
	_words.text = said
	_rule.custom_minimum_size.x = _words.get_minimum_size().x
	_rule.draw_in()
	pass

# What the line says.
func words() -> String:
	return _words.text

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the words and the rule under them, both letting the pointer through.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 0)
	_words = Widgets.text_in("", STYLE)
	_words.name = "Words"
	_words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_words)
	_rule = Hairline.new()
	_rule.name = "Rule"
	_rule.over_world = true
	_rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_rule)
	pass
