class_name Condition
extends Rule

# A state worn in a fight: from an Action for so many turns, or from a burst at a level (GAME.md,
# Elements), the stacks it burst. How it wears off is its `wear`: turns counted down at the top of
# the bearer's turns, a level lost at the end of each of them, gone when the bearer's next turn
# ends (Fracture), gone the next time they act (Confluence), gone the next time they act or when
# this turn of theirs ends, whichever comes first, or kept at its level for the whole fight (a
# counter, such as a singer's Stanzas). What it does is its rule's (a passive's numbers) and, for
# one worn at a level, each of the numbers below times that level. Three things answer to whoever
# laid it, whom the bearer remembers (`laid_by()`): it may draw the bearer's intents onto them
# (`draws`), turn an enemy's Action aimed at the bearer's side back on its user (`reflect`, the
# share that lands), and have them follow every blow an enemy deals the bearer with a strike of
# their own (`answer`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Keep { ALWAYS, UNHURT }
enum Wear { TURNS, LEVEL, TURN_END, NEXT_ACTION, THIS_TURN, KEPT }

const LAYER_NOTE: String = "laid_by:%s"

# -------------------------------------------------------------------------------------------------

@export var tint: Color = Color(1.0, 1.0, 1.0)
@export var turns: int = 1
@export var bane: bool = true
@export var keep: Keep = Keep.ALWAYS
@export var skips: bool = false
@export var wear: Wear = Wear.TURNS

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

# -------------------------------------------------------------------------------------------------

@export var draws: bool = false
@export var reflect: float = 0.0
@export var answer: Ability = null

# =================================================================================================
# METHODS
# =================================================================================================

# The note a bearer keeps whoever laid this under.
func layer_note() -> StringName:
	return StringName(LAYER_NOTE % resource_path)

# Whoever laid this on a bearer, when they are still standing; null otherwise.
func laid_by(bearer: Entity) -> Entity:
	var kept: Variant = bearer.notes.get(layer_note(), null)
	if not is_instance_valid(kept):
		return null
	var layer: Entity = kept as Entity
	return layer if layer != null and layer.alive() else null

# Whether this never expires on its own.
func lasting() -> bool:
	return wear == Wear.TURNS and turns <= 0

# Whether this is worn at a level rather than for so many turns.
func levelled() -> bool:
	return wear != Wear.TURNS

# =================================================================================================
# HOOKS
# =================================================================================================

# Whoever laid this follows a blow an enemy deals the bearer with their `answer`, a strike of
# their own that sets nothing further off; nothing follows a blow that is itself a follow-up, or
# one that put the bearer down.
func on_struck(bearer: Entity, blow: Hit, _battle: Battle) -> Outcome:
	var layer: Entity = laid_by(bearer)
	if answer == null or layer == null or blow.reflex or blow.source == null \
			or not blow.source.hostile(bearer) or not bearer.alive():
		return null
	var made: Outcome = Outcome.natural()
	var follow: Hit = answer.damage_on(layer, bearer)
	follow.reflex = true
	follow.remarks.append(tr(answer.display_name))
	made.blows.append(follow)
	return made
