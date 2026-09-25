class_name Attack
extends OffensiveAction

# =================================================================================================
# ELEMENTS
# =================================================================================================

const UNARMED_NAME: String = "Unarmed"
const UNARMED_COST: int = 2

# -------------------------------------------------------------------------------------------------

var item: Item = null

# =================================================================================================
# METHODS
# =================================================================================================

# The attack a weapon gives its bearer, or the unarmed one when they hold nothing.
static func wielded(one: Item, bearer: Character) -> Attack:
	var made: Attack = Attack.new()
	made.item = one
	made.suit = Action.Suit.OFFENSE
	if one == null:
		made.display_name = UNARMED_NAME
		made.cost = UNARMED_COST
		made.reach = Action.Reach.MELEE
		made.harm = bearer.attributes().strength
		return made
	var arm: Armament = one.article as Armament
	made.kind = &"physical" if arm.physical() else &"metaphysical"
	made.display_name = arm.display_name
	made.cost = arm.cost()
	made.reach = Action.Reach.MELEE if arm.span == Armament.Span.MELEE else Action.Reach.RANGED
	made.harm = arm.damage(bearer, one.tier)
	return made

# -------------------------------------------------------------------------------------------------

# Whether the weapon behind this attack is heavy.
func heavy() -> bool:
	return item != null and (item.article as Armament).weight == Article.Weight.HEAVY

# Whether the weapon behind this attack is light.
func is_light() -> bool:
	return item != null and (item.article as Armament).weight == Article.Weight.LIGHT
