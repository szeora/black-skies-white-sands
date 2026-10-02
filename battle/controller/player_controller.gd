class_name PlayerController
extends StateMachine

# Drives exactly the ally whose turn it is. An Action, a Skill or an item is taken up from the
# battle menu, in its empowered form (GAME.md, Empowering) when the menu's Empower was on; its
# targets light up and the aim walks along them, or follows the mouse over the enemies' plates
# and the party's cards; taking it up a second time, or a click on a target, commits it through
# Battle.commit(). What it could be aimed at is worked out once, when it is taken up, since
# nothing on the field moves while the player aims.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal picked(action: Action)
signal glanced(unit: Entity)
signal passed()
signal committed()

# -------------------------------------------------------------------------------------------------

var battle: Battle = null
var unit: Entity = null
var action: Action = null
var aimed: Entity = null
var option: StringName = &""
var empowering: bool = false
var awake: bool = false

var _orders: Array[Order] = []
var _candidates: Array[Entity] = []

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
	_forget()
	change_state(find(&"Chosen"), true)
	pass

# Puts the controller to sleep, so nothing the player does reaches the field.
func sleep() -> void:
	awake = false
	change_state(find(&"Idle"), true)
	pass

# Drops the acting unit and whatever was held.
func release() -> void:
	unit = null
	_forget()
	refresh_targets()
	pass

# Whether the battle is in a state that accepts orders at all: an ally acting, and no pause menu
# open over the fight.
func minded() -> bool:
	return battle != null and battle.acting() and not PauseMenu.active

# Whether an action, with its option and form, is the one held now.
func holds(what: Action, chosen: StringName, empower: bool) -> bool:
	return action != null and what == action and chosen == option \
			and (empower and what.empowerable()) == empowering

# Aims at one unit, if the held action can be aimed at it, and relights the field.
func hover(one: Entity) -> void:
	if action == null or one == aimed or not _candidates.has(one):
		return
	aimed = one
	glanced.emit(aimed)
	refresh_targets()
	pass

# Walks the aim one step left or right along the action's targets, as they stand on screen.
func cycle(step: int) -> void:
	if _candidates.is_empty():
		return
	var at: int = _candidates.find(aimed)
	hover(_candidates[posmod(at + step, _candidates.size())] if at >= 0 else _candidates[0])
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

# Hands an aimed action to the battle, and says so.
func give(made: Outcome) -> void:
	committed.emit()
	battle.commit(made)
	pass

# Takes an action up (with an item's option for the Item), in its empowered form when asked and it
# has one, and works out whom it could be aimed at; nothing drops whatever is held. Taking up
# what is already held changes nothing, and so does one that has nothing to aim at.
func aim_with(what: Action, chosen: StringName = &"", empower: bool = false) -> void:
	if not awake or not minded() or unit == null or not current_state.interruptible():
		return
	elif what == null or not unit.all_actions().has(what):
		change_state(find(&"Chosen"), true)
		return
	elif holds(what, chosen, empower):
		return
	var strong: bool = empower and what.empowerable()
	var found: Array[Order] = (what as Use).targets_for(unit, battle, chosen) if what is Use \
			else what.orders(unit, battle, strong)
	if found.is_empty():
		return
	option = chosen
	action = what
	empowering = strong
	_orders = found
	_candidates = _aims(found)
	aimed = _candidates[0] if not _candidates.is_empty() else null
	picked.emit(what)
	change_state(find(&"Aiming"), true)
	refresh_targets()
	pass

# Lets go of whatever is held, without a word: the state that held it says so on its way out.
func drop() -> void:
	_forget()
	pass

# -------------------------------------------------------------------------------------------------

# The units the held action can be aimed at one by one, left to right as they stood on screen when
# it was taken up; none for an action that aims at a whole side, at its user alone, or at nobody.
func candidates() -> Array[Entity]:
	return _candidates

# The outcome of the held action at whatever is aimed at, or null.
func order_here() -> Outcome:
	if unit == null or action == null:
		return null
	for order: Order in _orders:
		if order.target != null and order.action.target != Action.Target.SELF \
				and order.target != aimed:
			continue
		var made: Outcome = order.action.outcome(order, battle)
		if made.valid:
			return made
	return null

# Relights the field: everyone the held action could reach lit, and everyone it would land on as
# it is aimed now lit brighter.
func refresh_targets() -> void:
	if battle == null:
		return
	for one: Entity in battle.units():
		one.view.set_highlight(EntityView.Glow.NONE)
	if unit == null or not awake or action == null:
		return
	for order: Order in _orders:
		if order.target != null:
			order.target.view.set_highlight(EntityView.Glow.LIT)
	var here: Outcome = order_here()
	if here != null:
		for one: Entity in here.touched():
			one.view.set_highlight(EntityView.Glow.HOVER)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets a held action go on a right click wherever the pointer is, a plate or a card included,
# before anything under the pointer takes the click.
func _input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_RIGHT \
			or not awake or not minded() or not current_state is ControlAiming:
		return
	get_viewport().set_input_as_handled()
	AudioManager.play_press(&"back")
	change_state(find(&"Chosen"), true)
	pass

# Passes input to the current state, taking End Turn for itself whenever no action is playing, once
# a press, a trigger's too (Settings.fresh_press()).
func _unhandled_input(event: InputEvent) -> void:
	if battle == null or not awake or not minded():
		return
	if current_state.interruptible() and Settings.fresh_press(event, &"end_turn"):
		get_viewport().set_input_as_handled()
		passed.emit()
		return
	handle(event)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Forgets the held action and everything worked out for it.
func _forget() -> void:
	action = null
	option = &""
	empowering = false
	aimed = null
	_orders = []
	_candidates = []
	pass

# The units some orders name one by one, left to right as they stand on screen.
func _aims(orders: Array[Order]) -> Array[Entity]:
	var found: Array[Entity] = []
	for order: Order in orders:
		if order.target != null and not found.has(order.target) \
				and order.action.target != Action.Target.SELF:
			found.append(order.target)
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera != null:
		var across: Dictionary[Entity, float] = {}
		for one: Entity in found:
			across[one] = camera.unproject_position(one.global_position).x
		found.sort_custom(func(a: Entity, b: Entity) -> bool: return across[a] < across[b])
	return found
