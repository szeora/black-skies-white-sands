class_name Summon
extends Resource

# A Body a character's feature calls to their side (SOURCE.md, Bodies and Stances): their
# creature (Creation) or their decoy (Divergence), a combatant that is neither a Character nor a
# Nightmare. Its attributes and its Life are a share of its owner's (`share`, or what the owner's
# Traits raise it to: Greater Bond), it wears no rings, uses no Items and takes no Scar, and when
# it falls it is gone until called back. A creature takes a turn after its owner's, with the
# owner's dependable Action (their Action that costs no Power) unless it brings Actions of its
# own (`actions`); a brood of them shares the Life three ways and acts with light hits (Brood); a
# titan has double the Life and its Action lands on every enemy (Titan). A decoy takes no turns,
# and bursts when Actions have landed on it (`decoy`). It wears the characters' model in its own
# colour. A placeholder until each character has a creature of their own.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const BROOD_ACTION: String = "res://actions/library/summons/brood_bite.tres"
const TITAN_LIFE: float = 2.0

# -------------------------------------------------------------------------------------------------

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var portrait: Texture2D = null
@export var tint: Color = Color(1.0, 0.0, 1.0)
@export var stature: float = 1.0

# -------------------------------------------------------------------------------------------------

@export var share: float = 0.5
@export var actions: Array[Action] = []
@export var tactics: Tactics = null
@export var decoy: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# The share of its owner the creature is: its own, or the larger share the owner's Traits give.
func share_for(master: Character) -> float:
	return maxf(share, master.gift().creature_share) if not decoy else share

# The creature's four scores: its owner's, by its share of them.
func scores_of(master: Character) -> Attributes:
	var whole: Attributes = master.attributes()
	var part: float = share_for(master)
	return Attributes.rolled(roundi(float(whole.strength) * part),
			roundi(float(whole.dexterity) * part), roundi(float(whole.intellect) * part),
			roundi(float(whole.psyche) * part))

# The creature's pools: Life by its share of its owner's (double for a titan, a third each for a
# brood), Guard by its share, Power by its own Intellect, no Essence, and its place in the order
# by its own Dexterity. A decoy has 1 Life, and bursts by the Actions it takes, not its Life.
func vitals_of(master: Character) -> Vitals:
	var whole: Vitals = master.vitals()
	var part: float = share_for(master)
	var scores: Attributes = scores_of(master)
	var gift: Passive = master.gift()
	var made: Vitals = Vitals.new()
	var life: float = float(whole.life) * part
	if gift.titan:
		life *= TITAN_LIFE
	elif gift.brood > 1:
		life /= float(gift.brood)
	made.life = 1 if decoy else maxi(roundi(life), 1)
	made.power = Stats.pool(scores.intellect)
	made.essence = 0
	made.guard = 0 if decoy else roundi(float(whole.guard) * part)
	made.initiative = scores.dexterity
	return made

# What the creature does on its turn: its own Actions, or a brood's light hits, or its owner's
# dependable Action.
func actions_for(master: Character) -> Array[Action]:
	var found: Array[Action] = []
	if not actions.is_empty():
		found.assign(actions)
		return found
	if decoy:
		return found
	if master.gift().brood > 1:
		found.append(load(BROOD_ACTION) as Action)
		return found
	for one: Action in master.identity_actions:
		if one.cost == 0:
			found.append(one)
			return found
	return found
