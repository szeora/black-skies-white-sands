class_name Stamina
extends Node

# A walker's charges of stamina, after Deadlock's: so many of them, each paying for one burst (a
# dash, a jump in the air), refilling one after another with time and never held back. What
# moves a walker freely costs nothing (a jump, a slide, a kick off a wall); only the bursts do,
# and only a whole charge pays for one. A Character's walker has as many as their Guard was (1
# and their Dexterity, and what their Traits and rings add: Stamina took Guard's place, Roberto,
# November 2026), set as the walker is dressed as them; anything else keeps the three here.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal changed(level: float)

# -------------------------------------------------------------------------------------------------

@export var charges: int = 3
@export var charge_time: float = 4.5

# -------------------------------------------------------------------------------------------------

var level: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Pays a cost in charges if that many are whole, and says whether it did; nothing costs nothing.
func spend(cost: float) -> bool:
	if cost <= 0.0:
		return true
	if level < cost:
		return false
	level -= cost
	changed.emit(level)
	return true

# Whether a cost in charges could be paid right now.
func affords(cost: float) -> bool:
	return level >= cost

# Gives the walker so many charges, one at least: whole if it was whole, and never holding
# more than it now has.
func set_charges(many: int) -> void:
	var was_whole: bool = level >= float(charges)
	charges = maxi(many, 1)
	level = float(charges) if was_whole else minf(level, float(charges))
	changed.emit(level)
	pass

# Refills over a time, one charge after another, up to all of them.
func refill(delta: float) -> void:
	if level >= float(charges):
		return
	level = minf(level + delta / charge_time, float(charges))
	changed.emit(level)
	pass

# Fills every charge at once.
func fill() -> void:
	level = float(charges)
	changed.emit(level)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts with every charge whole.
func _ready() -> void:
	level = float(charges)
	pass
