class_name BattleRequest
extends RefCounted

# A fight about to be fought: the encounter, the pack it came from, a seed, where everyone stood
# when it was met (for the walk-on), and who, if anyone, caught the other unaware (GAME.md,
# Encounters).

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Ambush { NONE, PARTY, FOES }

# -------------------------------------------------------------------------------------------------

var encounter: Encounter = null
var key: StringName = &""
var luck: int = 1
var ambush: Ambush = Ambush.NONE
var ally_spots: PackedVector3Array = PackedVector3Array()
var foe_spots: PackedVector3Array = PackedVector3Array()

# =================================================================================================
# METHODS
# =================================================================================================

# A request to fight one encounter, seeded so the same pack on the same day replays alike.
static func against(what: Encounter, who: StringName, seed_from: int) -> BattleRequest:
	var made: BattleRequest = BattleRequest.new()
	made.encounter = what
	made.key = who
	made.luck = absi(hash(String(who)) + seed_from * 7919)
	return made
