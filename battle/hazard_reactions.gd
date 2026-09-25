class_name HazardReactions
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

const TABLE: String = "res://battle/hazard_reactions.tres"

# -------------------------------------------------------------------------------------------------

@export var list: Array[HazardReaction] = []

# =================================================================================================
# METHODS
# =================================================================================================

# The authored reaction table, or null if it is missing.
static func table() -> HazardReactions:
	return load(TABLE) as HazardReactions if ResourceLoader.exists(TABLE) else null

# Runs the battle's table over a finished outcome, which preview, AI and applier all do.
static func brew(made: Outcome, battle: Battle) -> void:
	if made == null or not made.valid or battle == null or battle.blends == null:
		return
	battle.blends.apply_to(made, battle)
	pass

# -------------------------------------------------------------------------------------------------

# The row covering two hazards meeting, or null.
func between(standing: Hazard, comer: Hazard) -> HazardReaction:
	for mix: HazardReaction in list:
		if mix.pairs(standing, comer):
			return mix
	return null

# Rewrites every hazard this outcome lays that meets one already standing, gates included.
func apply_to(made: Outcome, battle: Battle) -> void:
	for index: int in range(made.weathers.size()):
		var sky: HazardChange = made.weathers[index]
		if sky.area == null or sky.hazard == null or sky.area.hazard == null:
			continue
		var mix: HazardReaction = between(sky.area.hazard, sky.hazard)
		if mix == null:
			continue
		made.weathers[index] = mix.make_change(sky)
		mix.add_burst(made, sky.area, battle)
	for gate: CheckGate in made.gates:
		apply_to(gate.then, battle)
		apply_to(gate.otherwise, battle)
	pass
