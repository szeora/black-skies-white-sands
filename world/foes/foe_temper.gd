class_name FoeTemper
extends Resource

# How a kind of foe fights: the blows it has (AttackMove, each with the range it is made from,
# its weight and its rest) and what it likes to do between them: how far off it stands while it
# waits its turn (`ring`), how readily it circles its prey rather than stand (`flank`), how much
# likelier a heavy blow is against a prey that cannot answer (`punish`), and the share of its
# Life under which it backs off for a while (`retreat_at`, `retreat_time`). One for each of the
# battle's tactics profiles, found by the profile's file name; all placeholders of Roberto's.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const FOLDER: String = "res://world/foes/tempers/"
const PLAIN: String = "brute"
const BY_TACTICS: Dictionary[String, String] = {
	"brute": "brute", "warden": "warden", "skirmisher": "skirmisher", "stalker": "skirmisher",
	"caster": "skirmisher", "mender": "skirmisher",
}

# -------------------------------------------------------------------------------------------------

@export var blows: Array[AttackMove] = []
@export var ring: float = 3.0
@export var flank: float = 0.5
@export var punish: float = 2.0
@export var retreat_at: float = 0.0
@export var retreat_time: float = 1.5

# =================================================================================================
# METHODS
# =================================================================================================

# The temper of a Nightmare, by the tactics it was given for the fight of turns; the plain one
# for a Nightmare with none, or for a villain.
static func of(beast: Nightmare) -> FoeTemper:
	var called: String = PLAIN
	if beast != null and beast.tactics != null:
		called = BY_TACTICS.get(beast.tactics.resource_path.get_file().get_basename(), PLAIN)
	return load(FOLDER + called + ".tres") as FoeTemper
