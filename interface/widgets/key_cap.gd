class_name KeyCap
extends Label

# A key on its pill that names what presses an action on the device in hand, and names it again
# by itself the moment the player picks up the other device, so no screen has to remember to:
# `action` on a keyboard (or `keys_text`, words for what is no action, such as the scroll wheel)
# and `pad_action` on a controller (`action` again when it is empty). Either may name two actions
# with a space between, for a pair of keys shown on one pill. A pill with nothing to name on the
# device in hand hides.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var action: String = ""
var pad_action: String = ""
var keys_text: String = ""

# =================================================================================================
# METHODS
# =================================================================================================

# A pill naming an action, or one action on a keyboard and another on a controller.
static func naming(on_keys: String, on_pad: String = "", keys_words: String = "") -> KeyCap:
	var made: KeyCap = KeyCap.new()
	made.action = on_keys
	made.pad_action = on_pad
	made.keys_text = keys_words
	made.rename()
	return made

# Names the key for the device in hand, hiding the pill when there is none to name.
func rename() -> void:
	var named: String = ""
	if Settings.pad_active:
		named = _names(pad_action if not pad_action.is_empty() else action)
	elif not keys_text.is_empty():
		named = keys_text
	else:
		named = _names(action)
	text = named
	visible = not named.is_empty()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Stands on its pill, centred, untranslated (a key's name is the key's), and listens for the
# device changing.
func _init() -> void:
	theme_type_variation = &"KeyCap"
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	pass

# Starts listening once it is in the tree, and names the key afresh in case the device changed
# while it was out of it.
func _enter_tree() -> void:
	if not Settings.device_changed.is_connected(_on_device_changed):
		Settings.device_changed.connect(_on_device_changed)
	rename()
	pass

# Stops listening once it leaves the tree.
func _exit_tree() -> void:
	if Settings.device_changed.is_connected(_on_device_changed):
		Settings.device_changed.disconnect(_on_device_changed)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The keys for one or two actions, a space apart, on the device in hand.
func _names(actions: String) -> String:
	var found: PackedStringArray = []
	for one: String in actions.split(" ", false):
		found.append(Settings.hint_for(StringName(one)))
	return " ".join(found)

# The player picked up the other device: name the key again.
func _on_device_changed(_pad: bool) -> void:
	rename()
	pass
