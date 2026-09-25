class_name SoundPage
extends SettingsPage

# =================================================================================================
# ELEMENTS
# =================================================================================================

@onready var master: HSlider = %Master
@onready var music: HSlider = %Music
@onready var sound: HSlider = %Sound

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the three volume sliders.
func _ready() -> void:
	master.value_changed.connect(_on_volume.bind(&"Master"))
	music.value_changed.connect(_on_volume.bind(&"Music"))
	sound.value_changed.connect(_on_volume.bind(&"Sound"))
	pass

# Puts the three sliders where the stored volumes are.
func repaint() -> void:
	master.set_value_no_signal(Settings.volume_of(&"Master"))
	music.set_value_no_signal(Settings.volume_of(&"Music"))
	sound.set_value_no_signal(Settings.volume_of(&"Sound"))
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Sets one bus volume as its slider moves.
func _on_volume(level: float, bus: StringName) -> void:
	Settings.set_volume(bus, level)
	pass
