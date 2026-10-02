class_name Palette
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

# The interface's colours, after the game's name: every surface is the sky or the sand, the
# text on them is moonlight or ink, and colour itself is kept for what means something. The
# frame carries none, so the colours authored on the data (the attributes, the elements, the
# Conditions, the classes) are the only colours a player reads. SkinMaker builds both themes
# from these; change one here and run it again (documents/ARCHITECTURE.md, §17).

const SKY: Color = Color(0.03, 0.02, 0.05)
const HORIZON: Color = Color(0.1, 0.07, 0.17)
const NIGHT: Color = Color(0.08, 0.07, 0.12)
const NIGHT_HIGH: Color = Color(0.16, 0.13, 0.23)
const NIGHT_LIFTED: Color = Color(0.13, 0.11, 0.19)
const SAND_LIT: Color = Color(0.97, 0.96, 0.98)
const SAND: Color = Color(0.92, 0.91, 0.92)
const DUNE: Color = Color(0.84, 0.83, 0.85)
const DUNE_DEEP: Color = Color(0.78, 0.76, 0.82)
const MOON: Color = Color(0.94, 0.95, 1.0)
const INK: Color = Color(0.04, 0.04, 0.06)
const DUSK: Color = Color(0.6, 0.58, 0.67)
const STONE: Color = Color(0.37, 0.35, 0.44)

# -------------------------------------------------------------------------------------------------

# The signals. The sides are moonlight and ink, as the game's name is: the party white, the
# Nightmares black, so no colour a class, an archetype or an attribute wears ever means a side.
# Red is kept for harm and danger, gold for money and the aim, and the Tower's blue for the
# Tower itself.

const TOWER: Color = Color(0.25, 0.42, 1.0)
const NIGHTMARE: Color = Color(0.9, 0.28, 0.3)
const SORA: Color = Color(1.0, 0.84, 0.4)
