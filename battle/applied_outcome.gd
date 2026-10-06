class_name AppliedOutcome
extends RefCounted

# What applying one outcome did to the field (OutcomeApplier.apply()), in the order it happened,
# for the runner to show and answer: the blows that landed and the Power each gave back with a
# Break, the pools moved, the stacks laid, the Conditions and changes landed, every unit touched,
# the poise worn short of a Break, and who was Broken.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var blows: Array[Hit] = []
var refunds: PackedInt32Array = PackedInt32Array()
var flows: Array[PoolChange] = []
var doses: Array[ElementChange] = []
var charms: Array[ConditionChange] = []
var changes: Array[StateChange] = []
var touched: Array[Entity] = []
var worn: Array[Entity] = []
var wear: PackedInt32Array = PackedInt32Array()
var broken: Array[Entity] = []
