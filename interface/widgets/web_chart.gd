class_name WebChart
extends Control

# The web of principia drawn for one Character (SOURCE.md, The web of principia; TraitWeb), in
# the night chart's hand (SkyChart): every link a hairline, every minor a dot, every notable a
# four-pointed star, a gift a larger one, a keystone and a bridge a star in a small ring, an entry
# a ring, and at the centre the Dream as the twin moons' crescents. What the Character holds is
# drawn in the full ink, what they could take next in the open ink, and the rest faint, so the
# way out from what they hold reads at a glance; their start wears their own star's colour, as a
# bearer's star does on the chart. Round the rim stand the ten principia's names, each across
# from its duality, with their Olrún under them. The node in focus wears a ring.
#
# It takes the keys while it holds the focus: the arrows walk to the node that way, along a link
# when one goes that way and to the nearest node that way when none does (`node_toward()`), and
# accept asks to take it; the pointer focuses the node under it, and a click asks to take it.
# It only draws and finds; taking a node is the page's (WebTab). Every ink is the theme's
# (`WebChart`, SkinMaker._drawings()).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal pointed(key: StringName)
signal asked(key: StringName)

# -------------------------------------------------------------------------------------------------

const REACH: float = 0.46
const NAMES_OUT: float = 1.08
const DOT: float = 2.5
const ENTRY_RING: float = 6.0
const NOTABLE_SIDE: float = 14.0
const GIFT_SIDE: float = 20.0
const KEYSTONE_SIDE: float = 20.0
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

var _names: Array[Label] = []
var _olruns: Array[Label] = []
var _drawn: float = 1.0

# =================================================================================================
# METHODS
# =================================================================================================

# Shows the web for one Character, the focus on their start unless it is already on a node, and
# draws itself in.
func show_character(one: Character) -> void:
	var changed: bool = one != shown
	shown = one
	if focus_key.is_empty() or changed:
		focus_key = TraitWeb.start_of(one)
	if changed and not Widgets.still and is_inside_tree():
		_drawn = 0.0
		var arriving: Tween = create_tween()
		arriving.tween_method(_draw_share, 0.0, 1.0, ARRIVE_TIME)
	queue_redraw()
	pass

# Puts the focus on a node, and says so.
func focus_on(key: StringName) -> void:
	if key.is_empty() or key == focus_key or TraitWeb.node(key) == null:
		return
	focus_key = key
	pointed.emit(key)
	queue_redraw()
	pass

# Where a node stands on the chart, in its own pixels.
func point_of(key: StringName) -> Vector2:
	var one: WebNode = TraitWeb.node(key)
	return _middle() + one.at * _radius() if one != null else _middle()

# The node nearest a point of the chart, within reach of the pointer; none when there is none.
func node_at(point: Vector2) -> StringName:
	var found: StringName = &""
	var best: float = PICK_REACH
	for key: StringName in TraitWeb.web().nodes:
		var gap: float = point.distance_to(point_of(key))
		if gap < best:
			best = gap
			found = key
	return found

# The node to walk to from one, a way on the screen: the linked node most that way when one lies
# within the cone of that way, else the nearest node of all in that cone; none when nothing does.
func node_toward(from: StringName, way: Vector2) -> StringName:
	var start: WebNode = TraitWeb.node(from)
	if start == null:
		return &""
	var linked: StringName = _best_toward(from, start.links, way)
	if not linked.is_empty():
		return linked
	var every: Array[StringName] = []
	every.assign(TraitWeb.web().nodes.keys())
	return _best_toward(from, every, way)

# =================================================================================================
# HOOKS
# =================================================================================================

# Lays the principia's names round the rim, and takes the keys and the pointer.
func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	for home: Principium in TraitWeb.web().principia:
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
	resized.connect(_lay_names)
	_lay_names.call_deferred()
	pass

# The arrows walk the web, accept asks to take the node in focus; the pointer focuses what it is
# over, and a click asks to take it.
func _gui_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		focus_on(node_at(motion.position))
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var under: StringName = node_at(click.position)
		if not under.is_empty():
			grab_focus()
			focus_on(under)
			asked.emit(under)
			accept_event()
		return
	for pair: Array in [[&"ui_up", Vector2.UP], [&"ui_down", Vector2.DOWN],
			[&"ui_left", Vector2.LEFT], [&"ui_right", Vector2.RIGHT]]:
		if event.is_action_pressed(pair[0], true):
			var next: StringName = node_toward(focus_key, pair[1])
			if not next.is_empty():
				AudioManager.play_sound(AudioManager.MOVE_SOUND)
				focus_on(next)
			accept_event()
			return
	if event.is_action_pressed(&"ui_accept"):
		asked.emit(focus_key)
		accept_event()
	pass

# Draws the web: its links, its nodes and the ring on the one in focus.
func _draw() -> void:
	if shown == null:
		return
	var web: TraitWeb = TraitWeb.web()
	var held: Array[StringName] = _held_keys()
	var faint: Color = get_theme_color(&"faint", &"WebChart")
	var open_ink: Color = get_theme_color(&"open", &"WebChart")
	var full: Color = get_theme_color(&"held", &"WebChart")
	var line: Color = get_theme_color(&"line", &"WebChart")
	for key: StringName in web.nodes:
		for other: StringName in web.nodes[key].links:
			if String(other) < String(key):
				continue
			var both: bool = held.has(key) and held.has(other)
			var ink: Color = full if both else (line if held.has(key) or held.has(other)
					else faint)
			draw_line(point_of(key), point_of(key).lerp(point_of(other), _drawn), ink,
					HELD_LINE if both else LINE, true)
	for key: StringName in web.nodes:
		var ink: Color = full if held.has(key) else (open_ink if TraitWeb.may_take(shown, key)
				else line)
		_draw_node(web.nodes[key], point_of(key), ink, held.has(key))
	_draw_focus()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Draws one node in its ink by what it is; the Character's start in their own star's colour.
func _draw_node(one: WebNode, at: Vector2, ink: Color, held: bool) -> void:
	var own: bool = one.key == TraitWeb.start_of(shown)
	var shade: Color = shown.star_tint() if own else ink
	match one.kind:
		WebNode.Kind.START:
			_draw_moons(at, shade)
		WebNode.Kind.ENTRY:
			draw_arc(at, ENTRY_RING, 0.0, TAU, 24, shade, LINE, true)
			draw_circle(at, DOT, shade)
		WebNode.Kind.NOTABLE:
			draw_colored_polygon(Widgets.star_points(at, NOTABLE_SIDE), ink)
		WebNode.Kind.GIFT:
			draw_colored_polygon(Widgets.star_points(at, GIFT_SIDE), ink)
		WebNode.Kind.KEYSTONE:
			draw_colored_polygon(Widgets.star_points(at, KEYSTONE_SIDE), ink)
			draw_arc(at, RING_ROUND, 0.0, TAU, 32, ink, LINE, true)
		WebNode.Kind.BRIDGE:
			draw_colored_polygon(Widgets.star_points(at, BRIDGE_SIDE), ink)
			draw_arc(at, RING_ROUND * 0.75, 0.0, TAU, 24, ink, LINE, true)
		_:
			draw_circle(at, DOT * (1.4 if held else 1.0), ink)
	pass

# Draws the twin moons' crescents at the centre, the Dream, their lit limbs facing.
func _draw_moons(at: Vector2, ink: Color) -> void:
	for way: float in [-1.0, 1.0]:
		var centre: Vector2 = at + Vector2(-way * MOON_ROUND * MOON_APART * 0.5, 0.0)
		draw_colored_polygon(Widgets.crescent_points(centre, MOON_ROUND, way, MOON_STEPS), ink)
	pass

# Draws the ring round the node in focus.
func _draw_focus() -> void:
	var one: WebNode = TraitWeb.node(focus_key)
	if one == null or not has_focus() and not get_rect().has_point(get_local_mouse_position()):
		return
	var reach: float = FOCUS_GAP + (RING_ROUND if one.kind in [WebNode.Kind.KEYSTONE,
			WebNode.Kind.START] else NOTABLE_SIDE * 0.5)
	draw_arc(point_of(focus_key), reach, 0.0, TAU, 32, get_theme_color(&"held", &"WebChart"),
			HELD_LINE, true)
	pass

# The keys of every node the shown Character holds, their start among them.
func _held_keys() -> Array[StringName]:
	var found: Array[StringName] = []
	for one: WebNode in TraitWeb.held_by(shown):
		found.append(one.key)
	return found

# The middle of the chart.
func _middle() -> Vector2:
	return size * 0.5

# How far the web's rim stands from its middle, in pixels.
func _radius() -> float:
	return minf(size.x, size.y) * REACH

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

# Stands the principia's names round the rim, each over its wedge, its Olrún under it.
func _lay_names() -> void:
	var web: TraitWeb = TraitWeb.web()
	for index: int in range(_names.size()):
		var home: Principium = web.principia[index]
		var angle: float = deg_to_rad(TraitWeb.WEDGE_DEGREES * float(home.place))
		var spot: Vector2 = _middle() + TraitWeb.polar(angle, NAMES_OUT) * _radius()
		var named: Label = _names[index]
		var olrun: Label = _olruns[index]
		named.size = named.get_combined_minimum_size()
		olrun.size = olrun.get_combined_minimum_size()
		named.position = spot - Vector2(named.size.x * 0.5, named.size.y)
		olrun.position = spot - Vector2(olrun.size.x * 0.5, 0.0)
	queue_redraw()
	pass

# Draws the links out to a share of their length, as the web arrives.
func _draw_share(share: float) -> void:
	_drawn = share
	queue_redraw()
	pass
