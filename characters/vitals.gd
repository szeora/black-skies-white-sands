class_name Vitals
extends RefCounted

# A combatant's fundamentals whole (GAME.md, Fundamentals): Life, Power, which refills every turn
# and pays for every Action, Essence, which only a Rest or an item gives back and which empowers
# them, and Guard, so many barriers, each of which takes three quarters off one blow and is spent
# by it, whole again at the start of every fight (Entity.BARRIER_SHARE). Initiative is the turn
# order's (Dexterity). `Pool` is stored by its number in authored Actions and items, so a pool
# is only ever added at its end.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Pool { LIFE, POWER, ESSENCE, GUARD }

const POOLS: Array[String] = ["Life", "Power", "Essence", "Guard"]

# -------------------------------------------------------------------------------------------------

var life: int = 10
var power: int = 4
var essence: int = 4
var guard: int = 0
var initiative: int = 0
