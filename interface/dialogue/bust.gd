class_name DialogueBust
extends SubViewportContainer

# =================================================================================================
# ELEMENTS
# =================================================================================================

const DIM: Color = Color(0.5, 0.5, 0.56)

# -------------------------------------------------------------------------------------------------

@export var turn: float = 0.0
@export var distance: float = 3.4
@export var height: float = 1.05

# -------------------------------------------------------------------------------------------------

@onready var avatar: Avatar = %Avatar
@onready var camera: Camera3D = %Camera
@onready var view: SubViewport = %View

var sitting: Character = null

# =================================================================================================
# METHODS
# =================================================================================================

# Puts a Character in this little 3D portrait, at its own angle and distance.
func seat(one: Character) -> void:
	sitting = one
	avatar.dress(one)
	avatar.rotation.y = PI + deg_to_rad(turn)
	camera.position = Vector3(0.0, height, distance)
	pass

# The bust as it is drawn, for whatever shows its shape a second time (the flat copy a figure
# stands in front of).
func picture() -> ViewportTexture:
	return view.get_texture()

# Brightens the bust while its Character is talking and dims it while they are not.
func speak(on: bool) -> void:
	modulate = Color.WHITE if on else DIM
	pass

# Plays the bust's gesture for a line's mood.
func react(mood: StringName) -> void:
	avatar.react(mood)
	pass
