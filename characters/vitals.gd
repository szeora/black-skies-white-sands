class_name Vitals
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Pool { LIFE, POWER, ESSENCE, ENERGY }

const POOLS: Array[String] = ["Life", "Power", "Essence", "Energy"]

# -------------------------------------------------------------------------------------------------

var life: int = 10
var energy: int = 3
var power: int = 3
var essence: int = 3
var initiative: int = 0
var guard: int = 0
