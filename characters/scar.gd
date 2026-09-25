class_name Scar
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = "Wound"
@export var attribute: Attributes.Kind = Attributes.Kind.STRENGTH

# =================================================================================================
# METHODS
# =================================================================================================

# A scar of that name on one attribute.
static func taken(called: String, on: Attributes.Kind) -> Scar:
	var made: Scar = Scar.new()
	made.display_name = called
	made.attribute = on
	return made

# -------------------------------------------------------------------------------------------------

# Whether this scar is on the mind rather than the body.
func metaphysical() -> bool:
	return not Attributes.physical(attribute)

# What this scar costs, as one point off its attribute.
func toll() -> Attributes:
	return Attributes.new().shifted(attribute, -1)

# The scar as it reads on a sheet.
func line() -> String:
	return "%s (-1 %s)" % [display_name, Attributes.TAGS[attribute]]
