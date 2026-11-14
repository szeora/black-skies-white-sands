class_name FoeBar
extends Control

# One foe's bar on the world's HUD (FoeBars): its Life over its head, and beside the bar, for a
# moment, the damage it has taken of late as one number (the blows of a combo summed, as the
# soulslike prototype this game learns from does it). It stands where the foe's head shows on the
# screen, with no viewport of its own, and is shown while the foe's band is after the party or it
# was struck a little while ago; it says when it has nothing left to show (`spent()`). Under
# the bar stands a pip for each status the foe bears (FoeStatus), in that status's colour on a
# dark well, in the order they were first borne.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const BAR: Vector2 = Vector2(96.0, 8.0)
const LINGER: float = 3.0
const SUM_HOLD: float = 1.5
const FALLEN_STAY: float = 1.25
const FAR: float = 48.0
const NUMBER_GAP: float = 2.0
const PIP: float = 6.0
const PIP_GAP: float = 3.0
const WELL_KIND: StringName = &"SpellBar"

# -------------------------------------------------------------------------------------------------

var foe: Foe = null
var life: LifeBar = null
var number: Label = null
var sum: int = 0

var _seen: int = 0
var _stay: float = 0.0
var _sum_left: float = 0.0
var _gone: float = 0.0
var _borne: Array[StringName] = []

# =================================================================================================
# METHODS
# =================================================================================================

# The bar for one foe, its Life as it stands now.
static func of(one: Foe) -> FoeBar:
	var made: FoeBar = FoeBar.new()
	made.foe = one
	made.name = "Bar%d" % one.get_instance_id()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.size = BAR
	made.life = LifeBar.new()
	made.life.name = "Life"
	made.life.size = BAR
	made.add_child(made.life)
	made.number = Widgets.text_in("", &"WorldLine")
	made.number.name = "Sum"
	made.number.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	made.number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	made.number.visible = false
	made.add_child(made.number)
	made._seen = one.life
	made.life.show_life(one.life, one.whole, true)
	made.visible = false
	return made

# Reads the foe again for a frame: a loss of Life is added to the number and keeps the bar
# up a while; the bar stands over the foe's head where a camera shows it.
func follow(delta: float, view: Camera3D) -> void:
	if not is_instance_valid(foe):
		_gone = FALLEN_STAY
		visible = false
		return
	if foe.life < _seen:
		sum += _seen - foe.life
		_sum_left = SUM_HOLD
		_stay = LINGER
		life.show_life(foe.life, foe.whole)
	elif foe.life > _seen:
		life.show_life(foe.life, foe.whole)
	_seen = foe.life
	if foe.status.kinds() != _borne:
		_borne = foe.status.kinds()
		queue_redraw()
	_stay = maxf(_stay - delta, 0.0)
	_sum_left = maxf(_sum_left - delta, 0.0)
	if foe.down:
		_gone += delta
	if _sum_left <= 0.0:
		sum = 0
	number.visible = sum > 0
	if sum > 0:
		number.text = str(sum)
		number.size = number.get_combined_minimum_size()
		number.position = Vector2(BAR.x - number.size.x, -number.size.y - NUMBER_GAP)
	var at: Vector3 = foe.crown()
	var seen: bool = view != null and not view.is_position_behind(at) \
			and view.global_position.distance_to(at) <= FAR
	visible = seen and not spent() and (foe.hunting() or _stay > 0.0 or foe.down)
	if visible:
		position = (view.unproject_position(at) - Vector2(BAR.x * 0.5, BAR.y)).round()
	pass

# Draws a pip under the bar for each status the foe bears.
func _draw() -> void:
	if not is_instance_valid(foe):
		return
	var well: Color = get_theme_color(&"well", WELL_KIND)
	for index: int in range(_borne.size()):
		var at: Vector2 = Vector2(float(index) * (PIP + PIP_GAP), BAR.y + PIP_GAP)
		draw_rect(Rect2(at - Vector2.ONE, Vector2.ONE * (PIP + 2.0)), well)
		draw_rect(Rect2(at, Vector2.ONE * PIP), foe.status.tint_of(_borne[index]))
	pass

# Whether the bar has nothing left to show: its foe is gone, or fell a moment ago.
func spent() -> bool:
	return _gone >= FALLEN_STAY
