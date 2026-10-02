class_name LanguagePage
extends SettingsPage

# The language the game speaks: English, which it is written in, and any other a translation has
# been added for. Controls repaint themselves at once; a page built in code, the next time it is
# shown.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@onready var choice: OptionButton = %Choice

# =================================================================================================
# HOOKS
# =================================================================================================

# Lists the languages there are, and sets one when it is picked.
func _ready() -> void:
	choice.item_selected.connect(func(index: int) -> void:
			Settings.set_language(Settings.languages()[index]))
	pass

# Lists the languages again and shows the one in use.
func repaint() -> void:
	choice.clear()
	var codes: PackedStringArray = Settings.languages()
	for index: int in range(codes.size()):
		choice.add_item(Settings.language_name(codes[index]), index)
	choice.select(maxi(codes.find(Settings.language), 0))
	pass
