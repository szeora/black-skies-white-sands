class_name Vitals
extends RefCounted

# A combatant's fundamentals whole (GAME.md, Fundamentals): Life, Power, which refills every turn
# and pays for every Action, Essence, which only a Rest or an item gives back and which empowers
# them, and Guard, the share of every blow ignored, in whole percent before its cap. Initiative is
# the turn order's (Dexterity).

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Pool { LIFE, POWER, ESSENCE }

const POOLS: Array[String] = ["Life", "Power", "Essence"]

# -------------------------------------------------------------------------------------------------

var life: int = 10
var power: int = 4
var essence: int = 4
var guard: int = 0
var initiative: int = 0
