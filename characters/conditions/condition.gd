class_name Condition
extends Rule

# A state worn in a fight (SOURCE.md, Elements): the ten Conditions the bursts leave, Broken, and
# those a character's own kit names. It comes from an Action for so many turns, or from a burst
# at a level, the stacks it burst. How it wears off is its `wear`: turns counted down at the top of
# the bearer's turns, a level lost at the end of each of them, gone when the bearer's next turn
# ends (Fracture), gone the next time they act (Confluence), gone the next time they act or when
# this turn of theirs ends, whichever comes first, kept at its level for the whole fight (a
# counter, such as the Dance), or gone with the bearer's next Strike (Pale Vow). What it does is
# its rule's (a passive's numbers) and, for one worn at a level, each of the numbers below times
# that level (`guard_step` in barriers: what the bearer's Guard holds whole rises or falls by so
# many a level; `strike_step`: how much more the bearer's Strikes deal).
#
# Some answer to whoever laid it, whom the bearer remembers (`laid_by()`): it may draw the
# bearer's intents onto them (`draws`), turn an enemy's Action aimed at the bearer's side back on
# its user (`reflect`, the share that lands), have them follow every blow an enemy deals the
# bearer with a strike of their own (`answer`), make the bearer's Actions dearer while they stand
# (`cost_tax`), keep the bearer's harms from wearing off while they stand (`freezes_harms`), or
# make the blows of their allies land harder on the bearer (`allied_hurt_scale`). One that is
# `unique` stands on one bearer per layer at a time: laying it again moves it.
#
# Others guard the bearer: the first blow on them lands at a share and they strike back
# (`parry_share`, `parry_answer`), or the first blow on the ally with the least Life lands on them
# instead (`covers`). And one may turn the bearer's own next single-target Action onto the unit
# standing beside them (`misdirects`), or have their next Strike lay stacks of its own
# (`strike_lays`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Wear { TURNS, LEVEL, TURN_END, NEXT_ACTION, THIS_TURN, KEPT, NEXT_STRIKE }

# -------------------------------------------------------------------------------------------------

@export var tint: Color = Color(1.0, 1.0, 1.0)
@export var icon: Texture2D = null
@export var turns: int = 1
@export var bane: bool = true
@export var skips: bool = false
@export var wear: Wear = Wear.TURNS

# -------------------------------------------------------------------------------------------------

@export var unique: bool = false

# -------------------------------------------------------------------------------------------------

@export var power_drain: int = 0
@export var cost_cut: int = 0
@export var burn_share: float = 0.0
@export var glow_share: float = 0.0
@export var guard_step: int = 0
@export var harm_step: float = 0.0
@export var leech_share: float = 0.0
@export var spark: int = 0
@export var sap: int = 0
@export var strike_step: float = 0.0

# -------------------------------------------------------------------------------------------------

@export var draws: bool = false
@export var reflect: float = 0.0
@export var answer: Ability = null
@export var cost_tax: int = 0
@export var freezes_harms: bool = false
@export var allied_hurt_scale: float = 1.0

# -------------------------------------------------------------------------------------------------

@export var parry_share: float = 0.0
@export var parry_answer: Ability = null
@export var covers: bool = false
@export var misdirects: bool = false
@export var strike_lays: Array[ElementDose] = []

# =================================================================================================
# METHODS
# =================================================================================================

# Whoever laid this on a bearer, when they are still standing; null otherwise.
func laid_by(bearer: Entity) -> Entity:
	var layer: Entity = bearer.layers.get(self, null)
	return layer if is_instance_valid(layer) and layer.alive() else null

# Whether this never expires on its own.
func lasting() -> bool:
	return wear == Wear.TURNS and turns <= 0

# Whether this is worn at a level rather than for so many turns.
func levelled() -> bool:
	return wear != Wear.TURNS

# =================================================================================================
# HOOKS
# =================================================================================================

# What a blow on the bearer sets off: a parried blow, the bearer's own strike back at whoever
# struck (`parry_answer`); any other blow by an enemy, whoever laid this following it with their
# `answer`, a strike of their own on the bearer. Neither answers a blow that is itself a
# follow-up, nor one that put the bearer down.
func on_struck(bearer: Entity, blow: Hit, _battle: Battle) -> Outcome:
	if blow.reflex or blow.source == null or not bearer.alive():
		return null
	if blow.parried and parry_answer != null and blow.source.alive() \
			and blow.source.hostile(bearer):
		var back: Outcome = Outcome.natural()
		var riposte: Hit = parry_answer.damage_on(bearer, blow.source)
		riposte.reflex = true
		riposte.remarks.append(tr(display_name))
		back.strike(riposte)
		return back
	var layer: Entity = laid_by(bearer)
	if answer == null or layer == null or not blow.source.hostile(bearer):
		return null
	var made: Outcome = Outcome.natural()
	var follow: Hit = answer.damage_on(layer, bearer)
	follow.reflex = true
	follow.remarks.append(tr(answer.display_name))
	made.strike(follow)
	return made
