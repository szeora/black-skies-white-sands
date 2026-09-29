class_name Dialogue
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export var lines: Array[Line] = []

# =================================================================================================
# METHODS
# =================================================================================================

# One line in the player's language, with the speakers' names and calling filled into its
# placeholders.
func spoken(line: Line, dreamer: Character, guest: Character) -> String:
	return tr(line.text).format({
		"name": guest.display_name,
		"calling": guest.calling(),
		"dreamer": dreamer.display_name,
	})
