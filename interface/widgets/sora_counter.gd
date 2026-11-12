class_name SoraCounter
extends VBoxContainer

# The Sora the party carries, as a figure beside its coin, the way Elden Ring keeps its runes
# at the foot of the screen. When the purse changes, what was gained or spent shows over the
# figure ("+28", "-12"), holds a moment, and then runs down to nothing while the figure under
# it runs to what the party now has. It reads the run's purse itself every frame, so whatever
# changes it (a fight won, a shop, a relic) is shown with nothing having to say so. It stands
# at the same place on the world's HUD and on the pause overlay; on the HUD, where nothing
# lies under it, its figures are outlined (`over_world`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const COIN: float = 22.0
const GAP: int = 8
const HOLD: float = 0.6
const COUNT_TIME: float = 0.9

# -------------------------------------------------------------------------------------------------

@export var over_world: bool = false: set = set_over_world

# -------------------------------------------------------------------------------------------------

var run: SaveData = null
var change: Label = null
var figure: Label = null

var _shown: float = 0.0
var _from: float = 0.0
var _target: int = 0
var _clock: float = -1.0

# =================================================================================================
# METHODS
# =================================================================================================

# A counter of a run's Sora, showing what it holds now.
static func of(of_run: SaveData) -> SoraCounter:
	var made: SoraCounter = SoraCounter.new()
	made.watch(of_run)
	return made

# Counts a run's Sora from now on, starting at what it holds with nothing to show of a change;
# told the run it already counts, it goes on as it was.
func watch(of_run: SaveData) -> void:
	if of_run == run:
		return
	run = of_run
	_target = run.inventory.currency if run != null else 0
	_shown = float(_target)
	_clock = -1.0
	_show()
	pass

# Says whether the counter stands over the world itself, with no panel under it: there its
# figures are outlined, as every word on the world's HUD is.
func set_over_world(on: bool) -> void:
	over_world = on
	change.theme_type_variation = &"WorldTally" if on else &"Tally"
	figure.theme_type_variation = &"WorldCount" if on else &"Count"
	pass

# What the figure reads now, mid-count or settled.
func reading() -> int:
	return roundi(_shown)

# Whether a change is still being counted.
func counting() -> bool:
	return _clock >= 0.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the change over the figure, and the figure beside its coin, set to the right.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override(&"separation", 2)
	change = Widgets.text_in("", &"Tally")
	change.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	change.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(change)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override(&"separation", GAP)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(Badge.of(Palette.SORA, COIN))
	figure = Widgets.text_in("0", &"Count")
	figure.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(figure)
	add_child(row)
	pass

# Notices the purse changing and counts toward it: the change held a moment, then run down as
# the figure runs up or down to meet it. At once for a player who asked for less motion.
func _process(delta: float) -> void:
	if run == null:
		return
	if run.inventory.currency != _target:
		_from = _shown
		_target = run.inventory.currency
		_clock = 0.0
	if _clock < 0.0:
		return
	_clock += delta
	var share: float = clampf((_clock - HOLD) / COUNT_TIME, 0.0, 1.0)
	if Widgets.still:
		share = 1.0
	_shown = lerpf(_from, float(_target), share)
	if share >= 1.0:
		_clock = -1.0
	_show()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Writes the figure and, while a change is counted, what is left of it over the figure.
func _show() -> void:
	figure.text = str(roundi(_shown))
	var left: int = _target - roundi(_shown)
	change.text = "%+d" % left if left != 0 and _clock >= 0.0 else ""
	change.modulate.a = 1.0 if not change.text.is_empty() else 0.0
	pass
