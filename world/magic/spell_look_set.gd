class_name SpellLookSet
extends Resource

# The effects spells are drawn with, each under the key a phase asks for it by
# (`SpellBody.take_form()`, `SpellBody.display()`): a new look is a scene and a line here, and a
# new kind of phase names whichever keys it shows. A key with no scene shows nothing.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var looks: Dictionary[StringName, PackedScene] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# The effect under a key, or none.
func find(key: StringName) -> PackedScene:
	return looks.get(key) as PackedScene
