class_name EffectWarmup
extends Node3D

# One hidden copy of every effect, kept in the world from the start. An effect first shown in
# the middle of play has its shaders made ready then, and the game hitches on the spell or the
# blow that showed it; with a copy of each standing hidden from the first frame, that work is
# done while the world loads. The copies never run: they are hidden and held still. What is
# kept is the spells' looks (the set), every aspect's own layer, and the effects of the
# library; a new effect is kept by being listed where the others of its kind are.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LOOKS: SpellLookSet = preload("res://world/magic/looks/set.tres")
const ASPECTS: Array[SpellAspect] = [preload("res://magic/aspects/rune.tres"),
		preload("res://magic/aspects/lightning.tres")]
const LIBRARY: Array[PackedScene] = [preload("res://world/effects/library/slash.tscn"),
		preload("res://world/effects/library/hit.tscn"),
		preload("res://world/effects/library/dust.tscn"),
		preload("res://world/effects/library/leap.tscn")]

# =================================================================================================
# METHODS
# =================================================================================================

# Every effect the game may show, each once.
static func every() -> Array[PackedScene]:
	var found: Array[PackedScene] = []
	found.assign(LOOKS.looks.values())
	for aspect: SpellAspect in ASPECTS:
		if aspect.flourish != null and not found.has(aspect.flourish):
			found.append(aspect.flourish)
	for scene: PackedScene in LIBRARY:
		if not found.has(scene):
			found.append(scene)
	return found

# How many effects are kept.
func kept() -> int:
	return get_child_count()

# =================================================================================================
# HOOKS
# =================================================================================================

# Stands a hidden, still copy of every effect under itself.
func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	for scene: PackedScene in EffectWarmup.every():
		add_child(scene.instantiate())
	pass
