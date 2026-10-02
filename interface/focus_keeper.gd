class_name FocusKeeper
extends Node

# Keeps the keyboard and controller focus alive inside one part of the interface while it is up.
# Menus rebuild their buttons when one is pressed (a ring put on, a level point picked, a save
# written), which frees the button in focus and leaves nothing focused: the next key does
# nothing, and a player on a controller is stranded. Every frame it notes where the focus stands
# in its scope, as a path of child indices from it; once the focus has gone while the scope is
# still up, it gives it back to whatever stands at that path now, or to the first focusable
# control under the nearest node of the path still there, or to the scope's first.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var scope: Control = null

var _path: PackedInt32Array = []

# =================================================================================================
# METHODS
# =================================================================================================

# Starts keeping the focus inside a part of the interface, running while the game is paused too.
static func watch(part: Control) -> FocusKeeper:
	var keeper: FocusKeeper = FocusKeeper.new()
	keeper.name = "FocusKeeper"
	keeper.scope = part
	keeper.process_mode = Node.PROCESS_MODE_ALWAYS
	part.add_child.call_deferred(keeper)
	return keeper

# Forgets where the focus stood, for when the scope is filled anew and should start at its top.
func forget() -> void:
	_path.clear()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Notes where the focus stands in the scope, or gives it back when it has gone.
func _process(_delta: float) -> void:
	if scope == null or not scope.is_visible_in_tree():
		return
	var holder: Control = scope.get_viewport().gui_get_focus_owner()
	if holder != null:
		if scope.is_ancestor_of(holder):
			_path = _path_to(holder)
		return
	if not _path.is_empty():
		_restore()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The child indices leading from the scope down to a node under it.
func _path_to(node: Node) -> PackedInt32Array:
	var found: PackedInt32Array = []
	var at: Node = node
	while at != null and at != scope:
		found.insert(0, at.get_index())
		at = at.get_parent()
	return found

# Gives the focus back along the path noted last: to what stands there now, or under the nearest
# node of it still there, or to the scope's first focusable control.
func _restore() -> void:
	for depth: int in range(_path.size(), 0, -1):
		var node: Node = _node_at(depth)
		if node == null:
			continue
		var part: Control = node as Control
		if part != null and _takes_focus(part):
			part.grab_focus()
			return
		if Widgets.grab_first_focus(node):
			return
	Widgets.grab_first_focus(scope)
	pass

# The node at the first steps of the path noted last, or null where the scope no longer has it.
func _node_at(depth: int) -> Node:
	var at: Node = scope
	for step: int in range(depth):
		var index: int = _path[step]
		if index >= at.get_child_count():
			return null
		at = at.get_child(index)
	return at

# Whether a control can take the focus now: focusable, shown and not disabled.
func _takes_focus(part: Control) -> bool:
	return part.focus_mode == Control.FOCUS_ALL and part.is_visible_in_tree() \
			and not (part is BaseButton and (part as BaseButton).disabled)
