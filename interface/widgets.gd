class_name Widgets
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

const GREYSCALE: ShaderMaterial = preload("res://assets/shaders/grayscale.tres")

# =================================================================================================
# METHODS
# =================================================================================================

# Removes and frees every child of a node, for a list that is about to be rebuilt.
static func clear(nest: Node) -> void:
	for old: Node in nest.get_children():
		nest.remove_child(old)
		old.queue_free()
	pass

# Puts keyboard focus on the first focusable, visible, enabled control under a node, depth first.
static func grab_first_focus(node: Node) -> bool:
	for child: Node in node.get_children():
		var part: Control = child as Control
		if part != null and part.focus_mode == Control.FOCUS_ALL and part.is_visible_in_tree() \
				and not (part is BaseButton and (part as BaseButton).disabled):
			part.grab_focus()
			return true
		if Widgets.grab_first_focus(child):
			return true
	return false

# The one greyscale material every portrait of someone left at the tower shares.
static func greyscale() -> ShaderMaterial:
	return GREYSCALE
