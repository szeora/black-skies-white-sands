class_name FoeBars
extends Control

# The bars over the foes on the world's HUD (Roberto, November 2026: health bars for the
# foes, the damage on them): one for each foe (FoeBar), shown while it fights or was just
# struck, but for those of a boss's band, whose Life is the boss bar's. It looks the foes up
# each frame (`Foe.GROUP`), so nothing has to tell it of them and a foe's first blow is
# already counted, and lets a bar go once it is spent.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var _bars: Dictionary[int, FoeBar] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# The bar that stands for a foe, or null when it has none.
func bar_of(foe: Foe) -> FoeBar:
	return _bars.get(foe.get_instance_id(), null) if foe != null else null

# How many bars are showing now.
func showing() -> int:
	var count: int = 0
	for key: int in _bars:
		count += 1 if _bars[key].visible else 0
	return count

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets the pointer through.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pass

# Gives every foe a bar, has each bar follow its foe, and lets the spent ones go.
func _process(delta: float) -> void:
	for node: Node in get_tree().get_nodes_in_group(Foe.GROUP):
		var foe: Foe = node as Foe
		if foe == null or _bars.has(foe.get_instance_id()) \
				or (foe.band != null and foe.band.boss):
			continue
		var bar: FoeBar = FoeBar.of(foe)
		_bars[foe.get_instance_id()] = bar
		add_child(bar)
	var view: Camera3D = get_viewport().get_camera_3d()
	for key: int in _bars.keys():
		var bar: FoeBar = _bars[key]
		bar.follow(delta, view)
		if bar.spent():
			_bars.erase(key)
			bar.queue_free()
	pass
