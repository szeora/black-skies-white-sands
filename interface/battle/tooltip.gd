class_name Tooltip
extends PanelContainer

# =================================================================================================
# ELEMENTS
# =================================================================================================

const NUDGE: Vector2 = Vector2(24.0, 24.0)
const MARGIN: float = 8.0
const BACK_TINT: Color = Color(0.08, 0.08, 0.11, 0.92)

# -------------------------------------------------------------------------------------------------

@onready var face: TextureRect = %Face
@onready var called: Label = %Called
@onready var vigour: Label = %Vigour
@onready var bar: ProgressBar = %Bar


# =================================================================================================
# METHODS
# =================================================================================================

# Fills the hover card from one Character and shows it, or hides it on a null.
func show_record(one: Character) -> void:
	if one == null:
		hide()
		return
	face.texture = one.portrait_image()
	face.visible = face.texture != null
	called.text = one.display_name
	var most: int = one.vitals().life
	var hurt: String = ""
	for scar: Scar in one.scars:
		hurt += "   " + scar.line()
	vigour.text = "%s   %d / %d%s" % [one.calling(), one.life(), most, hurt]
	bar.max_value = maxi(most, 1)
	bar.value = one.life()
	show()
	pass

# Hides the card.
func drop() -> void:
	hide()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the dark rounded panel and takes itself out of mouse picking.
func _ready() -> void:
	var skin: StyleBoxFlat = StyleBoxFlat.new()
	skin.bg_color = BACK_TINT
	skin.set_content_margin_all(10.0)
	skin.set_corner_radius_all(4)
	add_theme_stylebox_override(&"panel", skin)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	pass

# Keeps the card beside the mouse and inside the window.
func _process(_delta: float) -> void:
	if not visible:
		return
	var view: Vector2 = get_viewport_rect().size
	var spot: Vector2 = get_viewport().get_mouse_position() + NUDGE
	position = spot.min(view - size - Vector2.ONE * MARGIN).max(Vector2.ONE * MARGIN)
	pass
