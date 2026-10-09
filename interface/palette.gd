class_name Palette
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

# The interface's colours, after the game's name: every surface is the sky or the sand, the
# text on them is moonlight or ink, and colour itself is kept for what means something. The
# frame carries none, so the colours authored on the data (the attributes, the elements, the
# Conditions, the classes) are the only colours a player reads. SkinMaker builds both themes
# from these; change one here and run it again (documents/ARCHITECTURE.md, §17). `GLARE` is the
# sand at its whitest, as the title's set shows it under the moons: the light behind words that
# stand on that sand itself (WordGlow), where the interface's own sand would show as a stain.

const SKY: Color = Color(0.03, 0.02, 0.05)
const HORIZON: Color = Color(0.1, 0.07, 0.17)
const NIGHT: Color = Color(0.08, 0.07, 0.12)
const NIGHT_LIFTED: Color = Color(0.13, 0.11, 0.19)
const SAND: Color = Color(0.92, 0.91, 0.92)
const GLARE: Color = Color(1.0, 1.0, 1.0)
const DUNE: Color = Color(0.84, 0.83, 0.85)
const MOON: Color = Color(0.94, 0.95, 1.0)
const INK: Color = Color(0.04, 0.04, 0.06)
const DUSK: Color = Color(0.6, 0.58, 0.67)
const STONE: Color = Color(0.37, 0.35, 0.44)

# -------------------------------------------------------------------------------------------------

# The signals. The four pools wear the colours of the attributes that feed them: Life red
# (Strength), Power blue (Intellect), Essence yellow (Psyche), Guard green (Dexterity). No colour
# marks a side. Red is also harm and danger, gold money and the aim, the Tower's blue the Tower
# itself, a pale sky blue the player's own pins and the beams of light they raise (a
# placeholder), and a yellow for a caution that is no fault (a key two actions share without ever
# meeting).

const LIFE: Color = Color(0.86, 0.3, 0.28)
const POWER: Color = Color(0.34, 0.52, 0.9)
const ESSENCE: Color = Color(0.94, 0.8, 0.3)
const GUARD: Color = Color(0.36, 0.72, 0.4)
const TOWER: Color = Color(0.25, 0.42, 1.0)
const NIGHTMARE: Color = Color(0.9, 0.28, 0.3)
const SORA: Color = Color(1.0, 0.84, 0.4)
const BEACON: Color = Color(0.5, 0.78, 1.0)
const CAUTION: Color = Color(0.96, 0.8, 0.3)
