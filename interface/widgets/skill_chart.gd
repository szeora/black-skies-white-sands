class_name SkillChart
extends Control

# The tree of skills drawn for one Character (SkillTree), in the night chart's hand (SkyChart):
# every link a hairline, every node between a dot, every skill a four-pointed star, a bridge a
# star in a small ring, an entry a ring, and at the centre the Dream as the twin moons'
# crescents. What the Character holds is drawn in the full ink, what they could take next in
# the open ink, and the rest faint, so the way out from what they hold reads at a glance;
# their start wears their own star's colour, as a bearer's star does on the chart. Round the
# rim stand the ten principia's names, each across from its duality, with their Olrún under
# them. The node in focus wears a ring.
#
# It is looked over as the map is (`view`, a PanZoom): the wheel or a pinch zooms round the
# pointer, a drag slides it, and the whole tree is what it shows first, fitted to the room it
# is given with its names inside it (in a narrow room, without them). Its marks grow and
# shrink with it, within limits.
#
# It takes the keys while it holds the focus: the arrows walk to the node that way, along a
# link when one goes that way and to the nearest node that way when none does
# (`node_toward()`), the view following the focus, and accept asks to take it; the pointer
# focuses the node under it, and a click that never dragged asks to take it. It only draws
# and finds; taking a node is the page's (SkillsTab). Every ink is the theme's (`SkillChart`,
# SkinMaker._drawings()).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal pointed(key: StringName)
signal asked(key: StringName)

# -------------------------------------------------------------------------------------------------

const NAMES_GAP: float = 16.0
const NAME_ROOM: Vector2 = Vector2(152.0, 64.0)
const NAMES_WORTH: float = 0.7
const EDGE: float = 24.0
const ZOOM_MOST: float = 4.0
const MARK_AT: float = 560.0
const MARK_LEAST: float = 0.5
const MARK_MOST: float = 1.5
const KEEP_IN: float = 64.0
const DOT: float = 2.5
const ENTRY_RING: float = 6.0
const GIFT_SIDE: float = 20.0
const BRIDGE_SIDE: float = 14.0
const RING_ROUND: float = 14.0
const FOCUS_GAP: float = 6.0
const MOON_ROUND: float = 9.0
const MOON_APART: float = 2.6
const MOON_STEPS: int = 16
const LINE: float = 1.0
const HELD_LINE: float = 2.0
const PICK_REACH: float = 14.0
const WAY_CONE: float = 0.4
const ARRIVE_TIME: float = 0.5

# -------------------------------------------------------------------------------------------------

var shown: Character = null
var focus_key: StringName = &""
var view: PanZoom = PanZoom.new()

var _names: Array[Label] = []
var _olruns: Array[Label] = []
var _drawn: float = 1.0
var _rim: float = 1.0
var _named: bool = true

# =================================================================================================
# METHODS
# =================================================================================================

# Shows the tree for one Character, the focus on their start unless it is already on a node, and
# draws itself in.
func show_character(one: Character) -> void:
	var changed: bool = one != shown
	shown = one
	if focus_key.is_empty() or changed:
		focus_key = SkillTree.start_of(one)
	if changed and not Widgets.still and is_inside_tree():
		_drawn = 0.0
		var arriving: Tween = create_tween()
		arriving.tween_method(_draw_share, 0.0, 1.0, ARRIVE_TIME)
	queue_redraw()
	pass

# Puts the focus on a node, and says so.
func focus_on(key: StringName) -> void:
	if key.is_empty() or key == focus_key or SkillTree.node(key) == null:
		return
	focus_key = key
	pointed.emit(key)
	queue_redraw()
	pass

# Where a node stands on the chart, in its own pixels.
func point_of(key: StringName) -> Vector2:
	var one: SkillNode = SkillTree.node(key)
	return view.to_pixels(one.at if one != null else Vector2.ZERO)

# Zooms by a factor round the node in focus, as the triggers do, and keeps it in sight.
func zoom_on_focus(factor: float) -> void:
	view.zoom_at(point_of(focus_key), factor)
	bring_in(focus_key)
	pass

# Shows the whole tree again.
func show_whole() -> void:
	view.show_whole(Vector2.ZERO)
	pass

# Slides the view, if it must, until a node stands inside the chart with room round it.
func bring_in(key: StringName) -> void:
	if SkillTree.node(key) == null:
		return
	var spot: Vector2 = point_of(key)
	var room: Vector2 = (size * 0.5 - Vector2(KEEP_IN, KEEP_IN)).max(Vector2.ZERO)
	var off: Vector2 = spot - size * 0.5
	var over: Vector2 = off - off.clamp(-room, room)
	if over.length() > 0.5:
		view.pan_by(-over)
	pass

# The node nearest a point of the chart, within reach of the pointer; none when there is none.
func node_at(point: Vector2) -> StringName:
	var found: StringName = &""
	var best: float = PICK_REACH
	for key: StringName in SkillTree.tree().nodes:
		var gap: float = point.distance_to(point_of(key))
		if gap < best:
			best = gap
			found = key
	return found

# The node to walk to from one, a way on the screen: the linked node most that way when one lies
# within the cone of that way, else the nearest node of all in that cone; none when nothing does.
func node_toward(from: StringName, way: Vector2) -> StringName:
	var start: SkillNode = SkillTree.node(from)
	if start == null:
		return &""
	var linked: StringName = _best_toward(from, start.links, way)
	if not linked.is_empty():
		return linked
	var every: Array[StringName] = []
	every.assign(SkillTree.tree().nodes.keys())
	return _best_toward(from, every, way)

# =================================================================================================
# HOOKS
# =================================================================================================

# Lays the principia's names round the rim, and takes the keys and the pointer.
func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	for home: Principium in SkillTree.tree().principia:
		var named: Label = Widgets.text_in(home.display_name, &"Kicker")
		named.uppercase = true
		named.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		named.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(named)
		_names.append(named)
		var olrun: Label = Widgets.text_in(home.olrun, &"Caption")
		olrun.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		olrun.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		olrun.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(olrun)
		_olruns.append(olrun)
	clip_contents = true
	_rim = 0.0
	for key: StringName in SkillTree.tree().nodes:
		_rim = maxf(_rim, SkillTree.node(key).at.length())
	view.most = ZOOM_MOST
	view.moved.connect(_on_view_moved)
	view.clicked.connect(_on_clicked)
	resized.connect(_fit_view)
	_fit_view.call_deferred()
	pass

# The pointer's hand first (the wheel, a drag, a click); then the pointer focuses what it is
# over, the arrows walk the tree and accept asks to take the node in focus.
func _gui_input(event: InputEvent) -> void:
	if view.take(event, self):
		accept_event()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		focus_on(node_at(motion.position))
		return
	for pair: Array in [[&"ui_up", Vector2.UP], [&"ui_down", Vector2.DOWN],
			[&"ui_left", Vector2.LEFT], [&"ui_right", Vector2.RIGHT]]:
		if not event.is_action(pair[0]):
			continue
		var pushed: bool = Settings.fresh_press(event, pair[0]) \
				if event is InputEventJoypadMotion else event.is_action_pressed(pair[0], true)
		if pushed:
			var next: StringName = node_toward(focus_key, pair[1])
			if not next.is_empty():
				AudioManager.play_sound(AudioManager.MOVE_SOUND)
				focus_on(next)
				bring_in(next)
		accept_event()
		return
	if event.is_action_pressed(&"ui_accept"):
		asked.emit(focus_key)
		accept_event()
	pass

# Draws the tree: its links, its nodes and the ring on the one in focus.
func _draw() -> void:
	if shown == null:
		return
	var tree: SkillTree = SkillTree.tree()
	var held: Array[StringName] = _held_keys()
	var faint: Color = get_theme_color(&"faint", &"SkillChart")
	var open_ink: Color = get_theme_color(&"open", &"SkillChart")
	var full: Color = get_theme_color(&"held", &"SkillChart")
	var line: Color = get_theme_color(&"line", &"SkillChart")
	for key: StringName in tree.nodes:
		for other: StringName in tree.nodes[key].links:
			if String(other) < String(key):
				continue
			var both: bool = held.has(key) and held.has(other)
			var ink: Color = full if both else (line if held.has(key) or held.has(other)
					else faint)
			draw_line(point_of(key), point_of(key).lerp(point_of(other), _drawn), ink,
					HELD_LINE if both else LINE, true)
	for key: StringName in tree.nodes:
		var ink: Color = full if held.has(key) else (open_ink if SkillTree.may_take(shown, key)
				else line)
		_draw_node(tree.nodes[key], point_of(key), ink, held.has(key))
	_draw_focus()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Draws one node in its ink by what it is; the Character's start in their own star's colour.
func _draw_node(one: SkillNode, at: Vector2, ink: Color, held: bool) -> void:
	var own: bool = one.key == SkillTree.start_of(shown)
	var shade: Color = shown.star_tint() if own else ink
	var grown: float = _mark()
	match one.kind:
		SkillNode.Kind.START:
			_draw_moons(at, shade)
		SkillNode.Kind.ENTRY:
			draw_arc(at, ENTRY_RING * grown, 0.0, TAU, 24, shade, LINE, true)
			draw_circle(at, DOT * grown, shade)
		SkillNode.Kind.SKILL:
			draw_colored_polygon(Widgets.star_points(at, GIFT_SIDE * grown), ink)
		SkillNode.Kind.BRIDGE:
			draw_colored_polygon(Widgets.star_points(at, BRIDGE_SIDE * grown), ink)
			draw_arc(at, RING_ROUND * 0.75 * grown, 0.0, TAU, 24, ink, LINE, true)
		_:
			draw_circle(at, maxf(DOT * grown, 1.0) * (1.4 if held else 1.0), ink)
	pass

# Draws the twin moons' crescents at the centre, the Dream, their lit limbs facing.
func _draw_moons(at: Vector2, ink: Color) -> void:
	var wide: float = MOON_ROUND * _mark()
	for way: float in [-1.0, 1.0]:
		var centre: Vector2 = at + Vector2(-way * wide * MOON_APART * 0.5, 0.0)
		draw_colored_polygon(Widgets.crescent_points(centre, wide, way, MOON_STEPS), ink)
	pass

# Draws the ring round the node in focus.
func _draw_focus() -> void:
	var one: SkillNode = SkillTree.node(focus_key)
	if one == null or not has_focus() and not get_rect().has_point(get_local_mouse_position()):
		return
	var reach: float = FOCUS_GAP + (RING_ROUND if one.kind == SkillNode.Kind.START
			else GIFT_SIDE * 0.5) * _mark()
	draw_arc(point_of(focus_key), reach, 0.0, TAU, 32, get_theme_color(&"held", &"SkillChart"),
			HELD_LINE, true)
	pass

# The keys of every node the shown Character holds, their start among them.
func _held_keys() -> Array[StringName]:
	var found: Array[StringName] = []
	for one: SkillNode in SkillTree.held_by(shown):
		found.append(one.key)
	return found

# How much larger or smaller than drawn at their own size the marks stand, for how far in
# the tree is seen.
func _mark() -> float:
	return clampf(view.scale() / MARK_AT, MARK_LEAST, MARK_MOST)

# Tells the view where its middle stands and how many pixels one unit of the tree takes with
# the whole tree shown: as many as leave the names round its furthest node inside the chart,
# or, in a room too narrow for that to be worth it, as many as fit the tree alone, its
# names left out.
func _fit_view() -> void:
	var half: Vector2 = size * 0.5
	var bare: float = maxf(minf(half.x, half.y) - EDGE, 1.0) / _rim
	var with_names: float = maxf(minf(half.x - NAME_ROOM.x, half.y - NAME_ROOM.y), 1.0) / _rim
	_named = with_names >= bare * NAMES_WORTH
	view.middle = half
	view.fit = with_names if _named else bare
	_on_view_moved()
	pass

# The view moved: holds its middle on the tree, stands the names where they belong and draws
# the tree anew.
func _on_view_moved() -> void:
	view.centre = view.centre.limit_length(_rim)
	_lay_names()
	pass

# A click on the chart that never dragged: asks to take the node under it.
func _on_clicked(spot: Vector2) -> void:
	var under: StringName = node_at(spot)
	if under.is_empty():
		return
	grab_focus()
	focus_on(under)
	asked.emit(under)
	pass

# Of some nodes, the one most the given way from a node: within the cone of that way, and nearest
# by its distance grown by how far off the way it lies; none when none lies in the cone.
func _best_toward(from: StringName, keys: Array[StringName], way: Vector2) -> StringName:
	var origin: Vector2 = point_of(from)
	var found: StringName = &""
	var best: float = INF
	for key: StringName in keys:
		if key == from:
			continue
		var toward: Vector2 = point_of(key) - origin
		if toward.length() < 0.5:
			continue
		var lined: float = toward.normalized().dot(way)
		if lined < WAY_CONE:
			continue
		var cost: float = toward.length() * (2.0 - lined)
		if cost < best:
			best = cost
			found = key
	return found

# Stands the principia's names round the rim, each out from its wedge by its own size and a
# little more, its Olrún under it; none in a room too narrow for them.
func _lay_names() -> void:
	var tree: SkillTree = SkillTree.tree()
	var heart: Vector2 = view.to_pixels(Vector2.ZERO)
	for index: int in range(_names.size()):
		var home: Principium = tree.principia[index]
		var way: Vector2 = SkillTree.polar(
				deg_to_rad(SkillTree.WEDGE_DEGREES * float(home.place)), 1.0)
		var named: Label = _names[index]
		var olrun: Label = _olruns[index]
		named.visible = _named
		olrun.visible = _named
		named.size = named.get_combined_minimum_size()
		olrun.size = olrun.get_combined_minimum_size()
		var box: Vector2 = Vector2(maxf(named.size.x, olrun.size.x),
				named.size.y + olrun.size.y)
		var spot: Vector2 = heart + way * (_rim * view.scale() + NAMES_GAP
				+ absf(way.x) * box.x * 0.5 + absf(way.y) * box.y * 0.5)
		named.position = spot - Vector2(named.size.x * 0.5, box.y * 0.5)
		olrun.position = spot + Vector2(-olrun.size.x * 0.5, box.y * 0.5 - olrun.size.y)
	queue_redraw()
	pass

# Draws the links out to a share of their length, as the tree arrives.
func _draw_share(share: float) -> void:
	_drawn = share
	queue_redraw()
	pass
