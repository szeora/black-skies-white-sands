class_name PlayerController
extends StateMachine

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal picked(deed: Action)
signal previewed(outcome: Outcome)
signal glanced(unit: Entity)
signal passed()

# -------------------------------------------------------------------------------------------------

var battle: Battle = null
var unit: Entity = null
var deed: Action = null
var aimed: Entity = null
var spot: BattleArea = null
var option: StringName = &""
var awake: bool = false

var _shown: String = ""

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the controller to a battle and starts its state machine.
func start(field: Battle) -> void:
	battle = field
	setup(field)
	pass

# -------------------------------------------------------------------------------------------------

# Wakes the controller on whoever is acting, with nothing yet chosen.
func begin_turn(who: Entity) -> void:
	awake = true
	unit = who
	deed = null
	option = &""
	change_state(find(&"Chosen"), true)
	pass

# Puts the controller to sleep, so nothing the player does reaches the field.
func sleep() -> void:
	awake = false
	change_state(find(&"Idle"), true)
	pass

# Drops the acting unit, the chosen deed and the preview.
func release() -> void:
	unit = null
	deed = null
	picked.emit(null)
	preview(null)
	refresh_targets()
	pass

# Whether the battle is in a state that accepts orders at all.
func minded() -> bool:
	return battle != null and battle.acting()

# Takes note of what the mouse is over, and relights the field if it changed.
func hover(one: Entity, area: BattleArea) -> void:
	var was: Entity = aimed
	var was_spot: BattleArea = spot
	aimed = one
	spot = area if one == null else one.area
	glanced.emit(aimed)
	if aimed != was or spot != was_spot:
		refresh_targets()
	pass

# Commits whatever is aimed at right now, and hands it to the runner.
func press() -> bool:
	if not awake or not minded() or not (current_state is ControlChosen
			or current_state is ControlAiming):
		return false
	var made: Outcome = order_here()
	if made == null:
		return false
	battle.runner.push(made)
	change_state(find(&"Busy"), true)
	return true

# Picks a deed, or drops the one held when it is picked again or cannot reach anything.
func aim_with(what: Action) -> void:
	if not awake or not minded() or unit == null or not current_state.interruptible():
		return
	elif what == null or what == deed or not unit.deeds().has(what):
		deed = null
		picked.emit(null)
		change_state(find(&"Chosen"), true)
		return
	elif what.targets(unit, battle).is_empty():
		return
	deed = what
	picked.emit(what)
	change_state(find(&"Aiming"), true)
	refresh_targets()
	pass

# Takes an option for the chosen deed, such as an element or a feat, and re-previews.
func choose(key: StringName) -> void:
	option = key
	_shown = ""
	refresh_targets()
	preview(order_here())
	pass

# Announces a preview, but only when it differs from the one already shown.
func preview(outcome: Outcome) -> void:
	var mark: String = _sign(outcome)
	if mark == _shown:
		return
	_shown = mark
	previewed.emit(outcome)
	pass

# -------------------------------------------------------------------------------------------------

# The outcome of aiming the held deed at whatever is under the mouse, or null.
func order_here() -> Outcome:
	if unit == null:
		return null
	for one: Action in _pool():
		for order: Order in one.targets(unit, battle):
			if not _matches(order):
				continue
			var key: StringName = option if unit.options(one).has(option) else &""
			var made: Outcome = one.outcome(order.with_option(key), battle)
			if made.valid:
				return made
	return null

# Relights the field: every legal target lit, and whatever is aimed at lit brighter.
func refresh_targets() -> void:
	if battle == null:
		return
	for area: BattleArea in battle.formation.areas():
		area.set_highlight(BattleArea.Highlight.NONE)
	for one: Entity in battle.units():
		one.set_highlight(BattleArea.Highlight.NONE)
	if unit == null or not awake:
		return
	if deed != null:
		for order: Order in deed.targets(unit, battle):
			if order.target != null:
				order.target.set_highlight(BattleArea.Highlight.LIT)
			else:
				order.area.set_highlight(BattleArea.Highlight.LIT)
	var here: Outcome = order_here() if current_state is ControlChosen \
			or current_state is ControlAiming else null
	if here == null:
		return
	if here.order.target != null:
		here.order.target.set_highlight(BattleArea.Highlight.HOVER)
		return
	here.order.area.set_highlight(BattleArea.Highlight.HOVER)
	for one: Entity in battle.formation.within(here.order.area):
		one.set_highlight(BattleArea.Highlight.HOVER)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Passes input to the current state, taking End Turn for itself.
func _unhandled_input(event: InputEvent) -> void:
	if battle == null or not awake or not minded():
		return
	if event.is_action_pressed(&"end_turn"):
		passed.emit()
		return
	handle(event)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The deeds to look through: the one held, or all of them when nothing is held.
func _pool() -> Array[Action]:
	var found: Array[Action] = []
	if deed != null:
		found.append(deed)
	else:
		found.append_array(unit.deeds())
	return found

# Whether an order aims at what the mouse is actually over.
func _matches(order: Order) -> bool:
	if order.target != null:
		return order.target == aimed
	elif deed == null and aimed != null:
		return false
	return spot != null and order.area == spot

# A short signature of an outcome, so the preview only redraws when something changed.
func _sign(outcome: Outcome) -> String:
	if outcome == null or not outcome.valid:
		return ""
	var bits: PackedStringArray = [outcome.order.action.display_name]
	for step: Step in outcome.steps:
		bits.append("%s>%s" % [step.unit.name, step.to.name])
	for blow: Hit in outcome.blows:
		bits.append("%s %d" % [blow.target.name, blow.amount])
	for charm: ConditionChange in outcome.effects:
		bits.append("%s %s" % [charm.unit.name, charm.condition.display_name])
	for gate: CheckGate in outcome.gates:
		bits.append("gate %d" % gate.checks.size())
	bits.append(String(outcome.order.option))
	for sky: HazardChange in outcome.weathers:
		bits.append("%s %s" % [sky.area.name, sky.hazard])
	return "|".join(bits)
