class_name TraitTree
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export var traits: Array[Trait] = []

# =================================================================================================
# METHODS
# =================================================================================================

# The traits this tree offers at one level.
func at(level: int) -> Array[Trait]:
	var found: Array[Trait] = []
	for one: Trait in traits:
		if one.level == level:
			found.append(one)
	return found

# The trait with that key, or null.
func find(key: StringName) -> Trait:
	for one: Trait in traits:
		if one.key == key:
			return one
	return null
