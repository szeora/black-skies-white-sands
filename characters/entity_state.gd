class_name EntityState
extends RefCounted

# Everything a turn can change on one combatant, taken so the planner can play a turn out on the
# field and put it back (Entity.state(), Entity.restore()). A new thing an action can change is
# added here, once, or the planner leaks it.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var life: int = 0
var power: int = 0
var essence: int = 0
var guard: int = 0
var poise: int = 0
var kept_power: int = 0
var endured: int = 0
var stacks: Dictionary[StringName, int] = {}
var worn: Dictionary[Condition, int] = {}
var fresh: Array[Condition] = []
var layers: Dictionary[Condition, Entity] = {}
var down: bool = false
var fell_to: Attributes.Kind = Attributes.Kind.STRENGTH
var mounted: bool = false
var mount_life: int = 0
var charged: bool = false
var shifted: bool = false
var prey: Entity = null
var prey_bleeds: bool = false
var hounds: Array[Entity] = []
