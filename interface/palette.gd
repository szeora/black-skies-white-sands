class_name Palette
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

# The colours that more than one place needs. Every screen still names its own constant — the
# names read differently in a menu and on a map — but they all point here, so a shade is authored
# once. Break one out by giving that constant a literal again.

const GOLD: Color = Color(1.0, 0.84, 0.40)
const MUTED: Color = Color(0.62, 0.60, 0.70)
const PANEL: Color = Color(0.08, 0.06, 0.12, 0.85)
const PARTY: Color = Color(0.45, 0.70, 1.0)
const FOE: Color = Color(1.0, 0.42, 0.40)
const ACTING: Color = Color(1.0, 0.6, 0.33)
const PLATE: Color = Color(0.0, 0.0, 0.0, 0.85)
const SQUARE: Color = Color(0.8, 0.38, 0.86)
const TRIANGLE: Color = Color(0.4, 0.8, 0.26)
const CIRCLE: Color = Color(0.94, 0.2, 0.2)
