class_name AnswerPassive
extends Passive

# An answer in kind (Danterós's Identity Passive): the first time each round an enemy strikes the
# bearer, the bearer strikes it back with `answer`, or with `answer_strong` while they hold the
# stance that makes every answer a strike.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const ANSWERED: StringName = &"answered_round"

# -------------------------------------------------------------------------------------------------

@export var answer: Ability = null
@export var answer_strong: Ability = null
@export var stance: Condition = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Strikes back at the first enemy to strike the bearer this round.
func on_struck(bearer: Entity, blow: Hit, battle: Battle) -> Outcome:
	var striker: Entity = blow.source
	if answer == null or blow.reflex or striker == null or not striker.alive() \
			or not striker.hostile(bearer) or not bearer.alive() \
			or bearer.counter(ANSWERED) == battle.cycle.round_number:
		return null
	bearer.set_counter(ANSWERED, battle.cycle.round_number)
	var used: Ability = answer_strong if answer_strong != null and stance != null \
			and bearer.wears(stance) else answer
	var made: Outcome = Outcome.natural()
	var back: Hit = used.damage_on(bearer, striker)
	back.reflex = true
	back.remarks.append(tr(display_name))
	made.strike(back)
	return made
