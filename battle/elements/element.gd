class_name Element
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

const KEYS: Array[StringName] = [&"earth", &"water", &"fire", &"air", &"bolt", &"poison",
		&"bramble", &"blood", &"dark", &"light"]
const FOLDER: String = "res://battle/elements/%s.tres"

# -------------------------------------------------------------------------------------------------

@export var key: StringName = &""
@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var tint: Color = Color(1.0, 1.0, 1.0)

# -------------------------------------------------------------------------------------------------

@export var condition: Condition = null
@export var field: Hazard = null
@export var push: bool = false
@export var chain: float = 0.0
@export var leech: float = 0.0
@export var reveal: bool = false

# -------------------------------------------------------------------------------------------------

static var _found: Dictionary[StringName, Element] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# The element resource with that key, or null, each looked up once and kept: a load() of a
# resource already in memory still costs a tenth of a millisecond, and the planner asks thousands
# of times a turn.
static func of(wanted: StringName) -> Element:
	if _found.has(wanted):
		return _found[wanted]
	var path: String = FOLDER % wanted
	var found: Element = null
	if not wanted.is_empty() and ResourceLoader.exists(path):
		found = load(path) as Element
	_found[wanted] = found
	return found

# An element's display name, falling back to the key capitalised.
static func named(wanted: StringName) -> String:
	var found: Element = Element.of(wanted)
	return found.display_name if found != null else String(wanted).capitalize()

# -------------------------------------------------------------------------------------------------

# Folds this element into a finished outcome: its mark on whoever was hit, and its field.
func add_element(actor: Entity, made: Outcome, battle: Battle) -> void:
	var struck: Array[Entity] = []
	for blow: Hit in made.blows:
		if not blow.missed and not struck.has(blow.target):
			struck.append(blow.target)
	var mark: Entity = made.order.target
	if mark != null and actor.hostile(mark) and not struck.has(mark):
		struck.append(mark)
	for one: Entity in struck:
		_mark(actor, one, made, battle)
	for blow: Hit in made.blows.duplicate():
		_follow(actor, blow, made, battle)
	if field != null and mark == null and made.order.area != null:
		var sky: HazardChange = HazardChange.over(made.order.area, field, field.rounds)
		sky.source = actor
		made.weathers.append(sky)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# One target's share: the condition, any hiding stripped, and a shove if the element pushes.
func _mark(actor: Entity, one: Entity, made: Outcome, battle: Battle) -> void:
	if condition != null:
		made.effects.append(ConditionChange.upon(one, condition))
	if reveal:
		for worn: Condition in one.worn():
			if worn.hidden:
				made.effects.append(ConditionChange.off(one, worn))
	if push:
		var away: BattleArea = battle.formation.away(one, actor.area)
		if away != null:
			made.steps.append(Step.shove(one, away))
	pass

# What a landed blow feeds back: life leeched, and one arc to a neighbour if it chains.
func _follow(actor: Entity, blow: Hit, made: Outcome, battle: Battle) -> void:
	if blow.missed or blow.reflex:
		return
	var drink: int = floori(float(blow.amount) * leech)
	if drink > 0:
		made.flows.append(PoolChange.restore(actor, Vitals.Pool.LIFE, drink))
	if chain <= 0.0:
		return
	for other: Entity in battle.formation.within(blow.target.area):
		if other != blow.target and actor.hostile(other) and not other.hidden():
			var arc: Hit = Hit.upon(other, actor, roundi(float(blow.raw) * chain), other.guard())
			arc.reflex = true
			made.blows.append(arc)
			return
	pass
