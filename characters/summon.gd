class_name Summon
extends Resource

# What a Summoner calls to stand as a fifth in the line (KITS.md, Summon): a combatant that is
# neither a Character nor a Nightmare. It takes its own turns with Actions of its own; its
# attributes, its Life and its Guard are a share of its Summoner's, growing with their level; it
# has Power by its own Intellect and no Essence; it wears the characters' model in its own colour.
# A placeholder until each Summoner has a creature of their own.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var portrait: Texture2D = null
@export var tint: Color = Color(1.0, 0.0, 1.0)
@export var stature: float = 1.0

# -------------------------------------------------------------------------------------------------

@export var share: float = 0.5
@export var share_a_level: float = 0.05
@export var actions: Array[Action] = []
@export var tactics: Tactics = null

# =================================================================================================
# METHODS
# =================================================================================================

# The share of its Summoner the creature is at their level: half, and a little more every level,
# never more than the whole.
func share_at(level: int) -> float:
	return clampf(share + share_a_level * float(maxi(level, 1) - 1), 0.0, 1.0)

# The creature's four scores: its Summoner's, by its share of them.
func scores_of(master: Character) -> Attributes:
	var whole: Attributes = master.attributes()
	var part: float = share_at(master.level)
	return Attributes.rolled(roundi(float(whole.strength) * part),
			roundi(float(whole.dexterity) * part), roundi(float(whole.intellect) * part),
			roundi(float(whole.psyche) * part))

# The creature's pools: Life and Guard by its share of its Summoner's, Power by its own Intellect,
# no Essence, and its place in the order by its own Dexterity.
func vitals_of(master: Character) -> Vitals:
	var whole: Vitals = master.vitals()
	var part: float = share_at(master.level)
	var scores: Attributes = scores_of(master)
	var made: Vitals = Vitals.new()
	made.life = maxi(roundi(float(whole.life) * part), 1)
	made.power = Stats.pool(scores.intellect)
	made.essence = 0
	made.guard = roundi(float(whole.guard) * part)
	made.initiative = scores.dexterity
	return made
