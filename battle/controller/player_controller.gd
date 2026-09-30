class_name PlayerController
extends StateMachine

# Drives exactly the ally whose turn it is. A deed is picked from the HUD's command menu; its
# targets light up and the aim walks along them left and right, or follows the mouse over the
# enemies' plates and the party's cards; the empower key turns it into its empowered form and
# back (GAME.md, Empowering) while the Essence allows; select commits it through Battle.commit().

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal picked(deed: Action)
signal previewed(outcome: Outcome)
signal glanced(unit: Entity)
signal passed()
signal committed()
signal empowered(on: bool)

# -------------------------------------------------------------------------------------------------

var battle: Battle = null
var unit: Entity = null
var deed: Action = null
var aimed: Entity = null
var option: StringName = &""
var empowering: bool = false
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
	empowering = false
	aimed = null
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
	aimed = null
	picked.emit(null)
	preview(null)
	refresh_targets()
	pass

# Whether the battle is in a state that accepts orders at all: an ally acting, and no pause menu
# open over the fight.
func minded() -> bool:
	return battle != null and battle.acting() and not PauseMenu.active

# Aims at one unit, if the held deed can be aimed at it, and relights the field.
func hover(one: Entity) -> void:
	if deed == null or one == aimed or not candidates().has(one):
		return
	aimed = one
	glanced.emit(aimed)
	refresh_targets()
	pass

# Walks the aim one step left or right along the deed's targets, as they stand on screen.
func cycle(step: int) -> void:
	var roll: Array[Entity] = candidates()
	if roll.is_empty():
		return
	var at: int = roll.find(aimed)
	hover(roll[posmod(at + step, roll.size())] if at >= 0 else roll[0])
	pass

# Commits whatever is aimed at right now.
func press() -> bool:
	if not awake or not minded() or not current_state is ControlAiming:
		return false
	var made: Outcome = order_here()
	if made == null:
		return false
	give(made)
	change_state(find(&"Busy"), true)
	return true

# Hands an aimed deed to the battle, and says so.
func give(made: Outcome) -> void:
	committed.emit()
	battle.commit(made)
	pass

# Picks a deed (with an item's option for the Item command), or drops it when it is picked again
# or can do nothing.
func aim_with(what: Action, chosen: StringName = &"") -> void:
	if not awake or not minded() or unit == null or not current_state.interruptible():
		return
	elif what == null or (what == deed and chosen == option) or not unit.deeds().has(what):
		deed = null
		aimed = null
		picked.emit(null)
		change_state(find(&"Chosen"), true)
		return
	option = chosen
	deed = what
	empowering = false
	empowered.emit(false)
	aimed = null
	if _orders().is_empty():
		deed = null
		return
	var roll: Array[Entity] = candidates()
	aimed = roll[0] if not roll.is_empty() else null
	picked.emit(what)
	change_state(find(&"Aiming"), true)
	refresh_targets()
	pass

# Turns the held deed into its empowered form, or back, when it has one and the Essence for it
# (or the form is already on), keeping the aim where the new form can still land and walking it
# to the first unit it can otherwise.
func toggle_empower() -> bool:
	if deed == null or not deed.empowerable() or not current_state is ControlAiming:
		return false
	empowering = not empowering
	if _orders().is_empty():
		empowering = not empowering
		return false
	var roll: Array[Entity] = candidates()
	if not roll.has(aimed):
		aimed = roll[0] if not roll.is_empty() else null
	empowered.emit(empowering)
	refresh_targets()
	return true

# Announces a preview, but only when it differs from the one already shown.
func preview(outcome: Outcome) -> void:
	var mark: String = _sign(outcome)
	if mark == _shown:
		return
	_shown = mark
	previewed.emit(outcome)
	pass

# -------------------------------------------------------------------------------------------------

# The units the held deed can be aimed at one by one, left to right as they stand on screen; none
# for a deed that aims at a whole side, at its user alone, or at nobody yet.
func candidates() -> Array[Entity]:
	var found: Array[Entity] = []
	for order: Order in _orders():
		if order.target != null and not found.has(order.target) \
				and order.action.target != Action.Target.SELF:
			found.append(order.target)
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera != null:
		found.sort_custom(func(a: Entity, b: Entity) -> bool:
				return camera.unproject_position(a.global_position).x \
						< camera.unproject_position(b.global_position).x)
	return found

# The outcome of the held deed at whatever is aimed at, or null.
func order_here() -> Outcome:
	if unit == null or deed == null:
		return null
	for order: Order in _orders():
		if order.target != null and order.action.target != Action.Target.SELF \
				and order.target != aimed:
			continue
		var made: Outcome = order.action.outcome(order, battle)
		if made.valid:
			return made
	return null

# Relights the field: everyone the held deed could reach lit, and whoever it would land on now
# lit brighter.
func refresh_targets() -> void:
	if battle == null:
		return
	for one: Entity in battle.units():
		one.view.set_highlight(EntityView.Glow.NONE)
	if unit == null or not awake or deed == null:
		return
	for order: Order in _orders():
		if order.target != null:
			order.target.view.set_highlight(EntityView.Glow.LIT)
	var here: Outcome = order_here()
	if here == null:
		return
	for one: Entity in _landing(here):
		one.view.set_highlight(EntityView.Glow.HOVER)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Passes input to the current state, taking End Turn and the empower key for itself.
func _unhandled_input(event: InputEvent) -> void:
	if battle == null or not awake or not minded():
		return
	if event.is_action_pressed(&"end_turn"):
		passed.emit()
		return
	if event.is_action_pressed(&"command_empower") and toggle_empower():
		get_viewport().set_input_as_handled()
		return
	handle(event)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Every order the held deed can be given right now, for the chosen item when it is the Item.
func _orders() -> Array[Order]:
	if deed == null or unit == null:
		return []
	if deed is Use:
		return (deed as Use).targets_for(unit, battle, option)
	return deed.orders(unit, battle, empowering)

# Everyone an outcome would land on, for lighting.
func _landing(outcome: Outcome) -> Array[Entity]:
	var found: Array[Entity] = []
	for blow: Hit in outcome.blows:
		if not found.has(blow.target):
			found.append(blow.target)
	for flow: PoolChange in outcome.flows:
		if flow.unit != outcome.order.actor or found.is_empty():
			if not found.has(flow.unit):
				found.append(flow.unit)
	for charm: ConditionChange in outcome.effects:
		if not found.has(charm.unit):
			found.append(charm.unit)
	for dose: ElementChange in outcome.doses:
		if not found.has(dose.unit):
			found.append(dose.unit)
	if found.is_empty() and outcome.order.target != null:
		found.append(outcome.order.target)
	return found

# A short signature of an outcome, so the preview only redraws when something changed.
func _sign(outcome: Outcome) -> String:
	if outcome == null or not outcome.valid:
		return ""
	var bits: PackedStringArray = [outcome.order.action.display_name, String(outcome.order.option)]
	if outcome.order.target != null:
		bits.append(outcome.order.target.name)
	for blow: Hit in outcome.blows:
		bits.append("%s %d" % [blow.target.name, blow.amount])
	for dose: ElementChange in outcome.doses:
		bits.append("%s %s %d" % [dose.unit.name, dose.key, dose.amount])
	for charm: ConditionChange in outcome.effects:
		bits.append("%s %s" % [charm.unit.name, charm.condition.display_name])
	bits.append("essence %d" % outcome.essence)
	return "|".join(bits)
