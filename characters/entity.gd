class_name Entity
extends Node3D

# One combatant for one battle, built from a Character, a Nightmare, or a Summon and whoever
# called it: its pools as they stand,
# the element stacks it carries (in the order they were first laid, which is the order they
# burst in) and the Conditions it wears (for so many turns, or at a level), its poise, and the
# rules those add up to. Nothing here changes during a fight except through the runner, and every
# change says so (`changed`). How it looks — the body, the ring, the plate, the numbers floating
# off it — is its view's (`EntityView`, the child `View`), which repaints on that signal.
#
# What it can do is its Actions (SOURCE.md, Actions), four to a page of the battle menu, Defend
# and the Item. What it carries is worked out once and kept: its attribute scores, its
# passives summed into one (`_gift`), and, every time a Condition lands, lifts or wears, the
# totals of what it wears (`_tally()`), so nothing the planner asks a thousand times a turn
# walks a list.
#
# Its Guard is so many barriers (`guard` of `guard_whole()`), whole when the fight starts: a
# blow that meets one loses three quarters of itself to it (`BARRIER_SHARE`) and spends it
# (Outcome.strike(), OutcomeApplier). What it wears moves the whole by a barrier a level (Ether
# up, Entanglement down): the barriers a level adds arrive standing, and what stands over the
# whole goes with the level that held it.
#
# It also keeps what its features keep, which is no Condition (SOURCE.md, a Stance): a
# mount under it with Life of its own, taking its blows until it falls, and the charge of its
# first Strike each turn (Mounted); a beast that bites whoever it strikes, and the enemy that
# beast is set on (Beast); the beast's shape it has changed into, with that shape's attribute
# and Guard (Shift); and, for a creature or a decoy, whose it is (Summon, Image).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal pointed(unit: Entity)
signal picked(unit: Entity)
signal changed()

# -------------------------------------------------------------------------------------------------

enum Team { ALLY, FOE }

# -------------------------------------------------------------------------------------------------

const HEIGHT: float = 1.8
const GROUPS: Array[String] = ["Actions", "More Actions", "Items"]
const ACTION_GROUP: int = 0
const MORE_GROUP: int = 1
const ITEM_GROUP: int = 2
const PAGE_SIZE: int = 4
const BARRIER_SHARE: float = 0.75
const HEAVY_HAND_SHARE: float = 0.5
const EVEN_SCALE: float = 1.25
const LIGHTER_SCALE: float = 0.75
const DICE_SCALE: float = 0.75
const BLOOD_SHARE: float = 0.1
const TRANSMUTED: StringName = &"transmuted_turn"
const SHELL_SHARE: float = 0.5
const UNDYING: StringName = &"undying"
const FALLBACK_TACTICS: Tactics = preload("res://battle/tactics/brute.tres")
const BROKEN_PATH: String = "res://characters/conditions/broken.tres"

# -------------------------------------------------------------------------------------------------

@export var team: Team = Team.ALLY

var character: Character = null
var nightmare: Nightmare = null
var summon: Summon = null
var master: Entity = null
var battle: Battle = null
var rank: int = 0

# -------------------------------------------------------------------------------------------------

@onready var view: EntityView = %View

var life: int = 0
var power: int = 0
var essence: int = 0
var guard: int = 0
var initiative: int = 0
var poise: int = 0
var declared: Array[Intent] = []
var quiet: bool = false
var threats: Array[Entity] = []
var down: bool = false
var fell_to: Attributes.Kind = Attributes.Kind.STRENGTH
var rallied: bool = false
var endured: int = 0
var stacks: Dictionary[StringName, int] = {}
var stack_layers: Dictionary[StringName, Entity] = {}
var layers: Dictionary[Condition, Entity] = {}
var blows_taken: int = 0
var parried: int = 0
var struck_by: Array[Entity] = []
var acts_last: bool = false
var glamour_spent: bool = false
var falls: Array[Attributes.Kind] = []
var counters: Dictionary[StringName, int] = {}
var echo_orders: Array[Order] = []
var averted_by: Entity = null
var gone: bool = false
var decoy_hits: int = 0
var skin_life: int = 0
var shell_life: int = 0
var soul_scars: int = 0
var last_taken: int = 0
var last_struck: Entity = null
var last_dealt: int = 0
var returning: int = 0
var last_form: int = -1
var patient: bool = false
var turn_actions: Array[Action] = []
var previous_actions: Array[Action] = []
var round_start: Dictionary = {}

var mounted: bool = false
var mount_life: int = 0
var charged: bool = false
var shifted: bool = false
var prey: Entity = null
var prey_bleeds: bool = false
var hounds: Array[Entity] = []

var _whole: Vitals = null
var _scores: Attributes = null
var _all_actions: Array[Action] = []
var _actions: Array[Action] = []
var _shifted_actions: Array[Action] = []
var _passives: Array[Passive] = []
var _gift: Passive = Passive.new()
var _worn: Dictionary[Condition, int] = {}
var _fresh: Array[Condition] = []
var _rules: Array[Rule] = []

var _frailty: float = 1.0
var _boost: Attributes = null
var _guard_gift: int = 0
var _guard_toll: int = 0
var _harm_factor: float = 1.0
var _discount: int = 0
var _leech: float = 0.0
var _spark: int = 0
var _power_drain: int = 0
var _skips: bool = false
var _mirror: float = 0.0
var _strike_step: float = 0.0

static var _broken: Condition = null

# =================================================================================================
# METHODS
# =================================================================================================

# The Condition a Nightmare wears when its poise is gone (GAME.md, Break), loaded on first use.
static func broken_mark() -> Condition:
	if _broken == null:
		_broken = load(BROKEN_PATH) as Condition
	return _broken

# Rebuilds everything derived from the Character, Nightmare or Summon behind this body — its
# pools, its scores, what it can do and the passives it carries, summed — puts it on its mount
# and in its own shape again, with no prey, fits its view to it, and has the battle bring what
# its kit brings (its summoned creature, its companion).
func rebuild() -> void:
	_whole = null
	if character != null:
		_scores = character.attributes()
	elif summon != null:
		_scores = summon.scores_of(master.character) if _called() else Attributes.new()
	else:
		_scores = nightmare.scores
	_actions = []
	_passives = []
	if character != null:
		_actions = character.actions()
		_all_actions = character.all_actions()
		_passives = character.passives()
	elif summon != null:
		if _called():
			_actions.assign(summon.actions_for(master.character))
		_all_actions = _actions
	else:
		_actions.assign(nightmare.actions)
		_all_actions = _actions
	_gift = Passive.merged(_passives)
	var whole: Vitals = vitals()
	_whole = whole
	_tally()
	life = maxi(character.pool_left(Vitals.Pool.LIFE), 1) if character != null else whole.life
	power = character.pool_left(Vitals.Pool.POWER) if character != null else whole.power
	essence = character.pool_left(Vitals.Pool.ESSENCE) if character != null else whole.essence
	guard = guard_whole()
	if character != null:
		guard = clampi(guard - character.guard_lost, 0, guard_whole())
	initiative = whole.initiative
	poise = poise_most()
	mounted = mount() != null
	mount_life = mount_whole() if mounted else 0
	charged = false
	shifted = false
	set_prey(null, false)
	_shape_kit()
	view.refit()
	if battle != null:
		battle.attend(self)
	pass

# -------------------------------------------------------------------------------------------------

# The name this reads as, in the player's language.
func title() -> String:
	if character != null:
		return tr(character.display_name)
	return tr(summon.display_name) if summon != null else tr(nightmare.display_name)

# The portrait to show, from whichever of Character, Summon or Nightmare is behind it.
func portrait_image() -> Texture2D:
	if character != null:
		return character.portrait_image()
	if summon != null:
		return summon.portrait if summon.portrait != null else Character.BLANK_FACE
	return nightmare.portrait

# The colour this body is painted.
func tint() -> Color:
	if character != null:
		return character.tint()
	return summon.tint if summon != null else nightmare.tint

# The full pools, cached since rebuild() so the AI's inner loop does not re-derive them: a
# Character's by their sheet, a Nightmare's as authored, a summoned creature's by its share of
# whoever called it.
func vitals() -> Vitals:
	if _whole != null:
		return _whole
	if character != null:
		return Stats.derive(character)
	if summon != null:
		return summon.vitals_of(master.character) if _called() else Vitals.new()
	return Stats.of_nightmare(nightmare)

# One attribute score, including whatever its passives and what it wears add.
func score(kind: Attributes.Kind) -> int:
	return (_scores.value(kind) if _scores != null else 0) \
			+ (_boost.value(kind) if _boost != null else 0)

# The attribute that drives an Action of this unit's: its own, but Strength for a Strike while
# shifted into a beast's shape (SOURCE.md, Change's Shift).
func driver_of(action: Action) -> Attributes.Kind:
	if shifted and action.form_of(self) == Action.Form.STRIKE:
		return Attributes.Kind.STRENGTH
	return action.attribute

# How many stacks of one element this unit carries.
func stack(key: StringName) -> int:
	return stacks.get(key, 0)

# Whether this unit takes an element at half: a Nightmare's own resistance.
func resists(key: StringName) -> bool:
	return nightmare != null and nightmare.resists.has(key)

# Whether an element wears this unit's poise: a Nightmare's own weakness.
func weak_to(key: StringName) -> bool:
	return nightmare != null and nightmare.weak_to.has(key)

# How large this body stands, which Nightmares and summoned creatures vary.
func stature() -> float:
	if summon != null:
		return summon.stature
	return nightmare.stature if nightmare != null else 1.0

# The body's height in metres, by its stature, and over the ground by how high it rides.
func height() -> float:
	return HEIGHT * stature() + (view.body.lift() if view != null and astride() else 0.0)

# -------------------------------------------------------------------------------------------------

# What this unit rides while a Trait of theirs has them ride (Mounted): its Character's own
# mount or the Trait's placeholder; null for anyone who does not ride.
func mount() -> Beast:
	if _gift.mount == null:
		return null
	return character.mount if character != null and character.mount != null else _gift.mount

# The beast at this unit's side while a Trait keeps one (Beast); null without one, or when it is
# ridden instead (Mounted).
func companion() -> Beast:
	if _gift.companion == null or _gift.mount != null:
		return null
	return character.companion if character != null and character.companion != null \
			else _gift.companion

# What this unit calls to its side while a Trait of theirs summons (Summon); null without one.
func summon_kit() -> Summon:
	if _gift.summon == null:
		return null
	return character.summon if character != null and character.summon != null else _gift.summon

# The beast this unit may change into while a Trait of theirs gives one (Shift); null without.
func shape() -> Shape:
	if _gift.shape == null:
		return null
	return character.shape if character != null and character.shape != null else _gift.shape

# The Life this unit's mount has whole: its share of the rider's own.
func mount_whole() -> int:
	return maxi(roundi(float(vitals().life) * _gift.mount_share), 1) if mount() != null else 0

# Whether this unit is in the saddle right now: it has its mount, and is not in a beast's shape,
# which never rides (its mount waits, with the Life it had, until the shape is dropped).
func astride() -> bool:
	return mounted and not shifted

# The damage that lands on something else before it reaches this unit's Life: its creature folded
# round it (Exoskeleton), its mount's Life, and the skin its shape gave it (Second Skin).
func buffer() -> int:
	return shell_life + (mount_life if astride() else 0) + skin_life

# Whether this is a decoy, which takes no turns and bursts by the Actions that land on it.
func is_decoy() -> bool:
	return summon != null and summon.decoy

# Whether this unit takes turns of its own: everyone but a decoy, and nobody gone from the field.
func takes_turns() -> bool:
	return not is_decoy() and not gone

# Whether this is a titan, whose Action lands on every enemy (Titan).
func titanic() -> bool:
	return _called() and summon != null and master.character.gift().titan

# Where this unit stands in its side's line: by its rank, a decoy just beside whoever set it,
# and a creature after everyone's people.
func line_place() -> float:
	if is_decoy() and master != null and is_instance_valid(master):
		return float(master.rank) + 0.25 * float(maxi(rank - Battle.DECOY_RANK, 1))
	return float(rank)

# Whether an action of this unit's would be its charge: the first Strike of its turn, from the
# saddle (SOURCE.md, Mounted).
func charging(action: Action) -> bool:
	return astride() and not charged and _gift.charge_scale != 1.0 and action.hostile() \
			and action.form_of(self) == Action.Form.STRIKE

# How much more a charge deals.
func charge_scale() -> float:
	return _gift.charge_scale

# The poise a charge wears outright.
func charge_wear() -> int:
	return _gift.charge_wear

# Notes what acting changes on this unit beyond what it pays: a charge is spent by the first
# melee blow struck from the saddle, and what lasts until its next Strike goes with a Strike. The
# runner and the planner's play-out both call it.
func acted(order: Order) -> void:
	if order == null:
		return
	if charging(order.action):
		charged = true
	var listed: Action = order.listed()
	if not listed is Defend and not listed is Use:
		last_form = int(listed.form_of(self))
		patient = false
	turn_actions.append(listed)
	if order.action.form_of(self) != Action.Form.STRIKE:
		return
	var shed: bool = false
	for one: Condition in _worn.keys():
		if one.wear == Condition.Wear.NEXT_STRIKE:
			_worn.erase(one)
			layers.erase(one)
			shed = true
	if shed:
		_tally()
	pass

# Changes this unit into its beast's shape or back, its Strikes driven by Strength and no Item
# while it lasts.
func set_shifted(on: bool) -> void:
	shifted = on and shape() != null
	skin_life = roundi(float(vitals().life) * _gift.skin_share) if shifted else 0
	_tell()
	pass

# Sets this unit's companion on an enemy (or on nobody), which then answers to it: the enemy's
# blows on anyone else land lighter while the owner stands. More than one owner may be set on
# the same enemy, each remembered on it.
func set_prey(target: Entity, bleeds: bool) -> void:
	if prey != null and is_instance_valid(prey):
		prey.hounds.erase(self)
	prey = target
	prey_bleeds = bleeds and target != null
	if target != null and not target.hounds.has(self):
		target.hounds.append(self)
	_tell()
	pass

# How much lighter this unit's blows land on someone: by the most that any owner whose
# companion is set on it eases them, who still stands and is not the one struck.
func hounded(mark: Entity) -> float:
	var eased: float = 0.0
	for hunter: Entity in hounds:
		if is_instance_valid(hunter) and hunter.alive() and hunter != mark:
			eased = maxf(eased, hunter._gift.sic_ease)
	return 1.0 - eased

# The companion's bite on an enemy: a light blow by this unit's own numbers that sets nothing
# further off, laying Blood when it has been set on that enemy to bleed it. Null without a
# companion, or a living enemy to bite.
func bite(target: Entity) -> Outcome:
	var fang: Ability = _gift.bite
	if fang == null or companion() == null or target == null or not target.alive() \
			or not hostile(target) or not alive():
		return null
	var made: Outcome = Outcome.natural()
	var blow: Hit = fang.damage_on(self, target, _gift.bite_scale)
	blow.reflex = true
	blow.fanged = true
	blow.remarks.append(tr(fang.display_name))
	made.strike(blow)
	if prey == target and prey_bleeds:
		var laid: Array[ElementDose] = [ElementDose.of(Element.of(&"blood"), 1)]
		ElementBrew.of(target, target.stacks, laid, self, fang.attribute).record(made)
	return made

# What the creature folded round this unit does after one of its Actions (Exoskeleton): the
# unit's dependable Action at half, on the same target when it suits, as a reaction; null when
# there is no shell, or nothing it could land on.
func shell_follow(target: Entity) -> Outcome:
	if shell_life <= 0 or character == null or not alive():
		return null
	var dependable: Action = null
	for one: Action in character.identity_actions:
		if one.cost == 0:
			dependable = one
			break
	if dependable == null or not dependable is Ability:
		return null
	var aim: Entity = target if target != null and target.alive() else self
	var order: Order = Order.on(self, dependable, aim)
	if dependable.sweeping():
		order = Order.everyone(self, dependable)
	order.free = true
	order.scale = SHELL_SHARE
	var made: Outcome = (dependable as Ability).resolve(order, battle)
	if not made.valid or made.barren():
		return null
	made.order = null
	return made

# What the companion does at the top of this unit's turn: bites whoever it is set on, if they
# still stand.
func hunt() -> Outcome:
	if prey != null and (not is_instance_valid(prey) or not prey.alive()):
		set_prey(null, false)
	return bite(prey) if prey != null else null

# Brings a fallen unit back at so much Life, with nothing on it: a summoned creature called again.
func revive(amount: int) -> void:
	life = clampi(amount, 1, vitals().life)
	down = false
	gone = false
	set_counter(TurnCycle.CALLED, 1)
	if is_decoy():
		decoy_hits = maxi(master.gift().decoy_hits, 1) if _called() else 1
	_worn.clear()
	layers.clear()
	stacks.clear()
	_tally()
	if not quiet:
		view.rise()
	_tell()
	pass

# What this unit's features keep on it, for its card: its mount's Life, its shape and the skin it
# gave, the shell of its creature, whom its beast is set on, and how many Actions a decoy takes
# before it bursts.
func states() -> PackedStringArray:
	var found: PackedStringArray = []
	if astride():
		found.append(tr("Mount %d / %d") % [mount_life, mount_whole()])
	elif mounted:
		found.append(tr("Mount waiting, %d / %d") % [mount_life, mount_whole()])
	elif mount() != null:
		found.append(tr("Unhorsed"))
	if shifted:
		found.append(tr("Shifted, skin %d") % skin_life if skin_life > 0 else tr("Shifted"))
	if shell_life > 0:
		found.append(tr("Shell %d") % shell_life)
	if prey != null and is_instance_valid(prey) and prey.alive():
		found.append(tr("Set on %s") % prey.title())
	if is_decoy():
		found.append(tr_n("Bursts after %d Action", "Bursts after %d Actions", decoy_hits)
				% decoy_hits)
	return found

# Whether there is any Life left.
func alive() -> bool:
	return life > 0

# Whether two units are on opposite sides.
func hostile(other: Entity) -> bool:
	return team != other.team

# Every rule live right now: the passives carried and the Conditions worn. The list is made
# anew whenever what is worn changes and never edited in place, so it is safe to walk while a
# reaction lands.
func rules() -> Array[Rule]:
	return _rules

# How much harder every blow lands on this unit, from what it carries and wears.
func frailty() -> float:
	return _frailty

# The critical chance its passives add to this unit's strikes.
func keenness() -> float:
	return _gift.keen

# How much its passives multiply this unit's critical chance by (Chance).
func crit_factor() -> float:
	return _gift.crit_factor

# How much a critical hit of this unit's deals, against a plain blow (Dice of Ouros: the plain
# blow lands at three quarters, the critical at triple).
func crit_scale() -> float:
	return 3.0 / DICE_SCALE if _gift.dice else Hit.CRIT_SCALE

# The stacks its passives add to each element this unit lays.
func potency() -> int:
	return _gift.potency

# What its passives add to the healing this unit gives.
func mending() -> int:
	return _gift.mending

# The flat damage its passives add to every blow this unit strikes.
func bonus() -> int:
	return _gift.bonus

# How much more this unit deals to a target, for wearing something harmful (Terror).
func prey_scale(target: Entity) -> float:
	return _gift.prey_scale if _gift.prey_scale != 1.0 and target.afflicted() else 1.0

# Whether this unit wears any harmful Condition.
func afflicted() -> bool:
	for one: Condition in _worn:
		if one.bane:
			return true
	return false

# What share of its whole Life this unit has left.
func share_of_life() -> float:
	return float(life) / float(maxi(vitals().life, 1))

# The merged numbers of everything this unit carries (Passive.merged()), to read.
func gift() -> Passive:
	return _gift

# The stacks a burst this unit sets off counts beyond those burst (Cataclysm).
func burst_extra() -> int:
	return _gift.burst_extra

# The Essence this unit's Defend also restores (Still Water).
func defend_essence() -> int:
	return _gift.defend_essence

# The Essence this unit regains for every burst it sets off (Starborn).
func burst_essence() -> int:
	return _gift.burst_essence

# The share of a burst's damage this unit takes (Scales).
func burst_taken() -> float:
	return _gift.burst_taken

# The poise this unit has whole: a Nightmare's own, and none for anyone else.
func poise_most() -> int:
	return nightmare.poise if nightmare != null else 0

# The damage one blow must deal to wear this unit's poise.
func heavy() -> int:
	return nightmare.heavy() if nightmare != null else 0

# How many barriers this unit's Guard holds whole: its own, with what the levels of what it
# wears add or take (Ether, Entanglement), never under none.
func guard_whole() -> int:
	return maxi(vitals().guard + _guard_gift - _guard_toll, 0)

# The share of a blow one of this unit's barriers takes off it: three quarters, doubled or so
# against a sweep by a passive that says so and half again or so in a beast's shape, never more
# than all of it.
func barrier_share(sweeping: bool = false, striker: Entity = null) -> float:
	if _gift.fortress:
		return 1.0
	var share: float = BARRIER_SHARE
	if striker != null and striker._gift.heavy_hand:
		share = HEAVY_HAND_SHARE
	if sweeping:
		share *= _gift.sweep_guard
	if shifted and shape() != null:
		share *= shape().guard_scale
	return clampf(share, 0.0, 1.0)

# A blow's damage as it reaches this unit, before any barrier: its frailty (Broken) has taken its
# toll, and less of a sweep's blow lands when a neighbour in the line shelters it.
func weathered(raw: float, sweeping: bool = false) -> int:
	var kept: float = 1.0 - _sheltered() if sweeping else 1.0
	return roundi(maxf(raw, 0.0) * _frailty * kept)

# Spends one barrier of this unit's Guard, which a blow that met it does as it lands.
func spend_guard() -> void:
	guard = maxi(guard - 1, 0)
	_tell()
	pass

# How much of their damage this unit's blows keep: less for every level of Miasma.
func harm_factor() -> float:
	return _harm_factor

# How much Power the levels of what this unit wears take off its next Action (Confluence).
func discount() -> int:
	return _discount

# The share of the damage it deals this unit heals, from the levels of its Vampirism.
func leech() -> float:
	return _leech

# The Life this unit loses every time it uses an Action, from the levels of its Spark.
func spark_toll() -> int:
	return _spark

# The strongest mirror this unit wears: the share of an enemy's Action it turns back.
func mirror() -> float:
	return _mirror

# How many of the enemies' declared intents name this unit alone, each step counted; an action on a
# whole side names nobody.
func named_by() -> int:
	var count: int = 0
	if battle == null:
		return count
	for one: Entity in battle.units():
		if not one.alive() or not one.hostile(self):
			continue
		for aim: Intent in one.declared:
			if aim.standing() and aim.target == self:
				count += 1
	return count

# The level a Condition is worn at, or 0 when it is not worn or is worn for turns.
func level_of(condition: Condition) -> int:
	return _worn.get(condition, 0) if condition.levelled() else 0

# How much more this unit's blows of one Action land on a target for what it carries and wears
# (SOURCE.md, the principia's Traits): against one wearing a harm (Terror), every blow (Ever-
# Changing), its Strikes (the Dance, Lifegiver, Death Wish, Bloodied under half its Life,
# Overwhelm on one with no barriers), against one with a greater share of its Life (Scales) or a
# lesser one (Cowing), on one an ally struck this round (Focus), on one carrying three elements
# (Converge), for a form other than the last (Versatile), after a turn of Defending (Patience),
# aimed at one alone (One Point), and the plain blow of Dice of Ouros; then what the target's
# own Traits make of the striker.
func outgoing_scale(action: Action, mark: Entity) -> float:
	var factor: float = prey_scale(mark) * _gift.all_scale
	var form: Action.Form = action.form_of(self)
	if form == Action.Form.STRIKE:
		factor *= (1.0 + _strike_step) * _gift.strike_scale
		if share_of_life() < 0.5:
			factor *= _gift.bloodied_scale
		if mark.guard <= 0:
			factor *= _gift.overwhelm_scale
	if _gift.scales and mark.share_of_life() > share_of_life():
		factor *= EVEN_SCALE
	if _gift.cowing and mark.share_of_life() < share_of_life():
		factor *= EVEN_SCALE
	if _gift.focus_scale != 1.0 and _struck_by_ally(mark):
		factor *= _gift.focus_scale
	if _gift.converge_scale != 1.0 and mark.stacks.size() >= 3:
		factor *= _gift.converge_scale
	if _gift.versatile_scale != 1.0 and last_form >= 0 and int(form) != last_form:
		factor *= _gift.versatile_scale
	if patient:
		factor *= _gift.patience_scale
	if _gift.one_point and not action.sweeping():
		factor *= 2.0
	if _gift.dice:
		factor *= DICE_SCALE
	return factor * mark.incoming_scale(self)

# How much harder a striker's blows land on this unit for what it carries: a quarter less from
# one with a lesser share of its Life (Scales, Cowing), half again from one with a greater
# (Tyrant).
func incoming_scale(striker: Entity) -> float:
	var factor: float = 1.0
	if (_gift.scales or _gift.cowing) and striker.share_of_life() < share_of_life():
		factor *= LIGHTER_SCALE
	if _gift.tyrant and striker.share_of_life() > share_of_life():
		factor *= 1.5
	return factor

# How much more this unit's Action gives a friend for what it carries: every Action (Ever-
# Changing), after a turn of Defending (Patience), aimed at one alone (One Point), and Life its
# Aid restores (Verdant, Lifegiver).
func mend_scale(action: Action, pool: Vitals.Pool) -> float:
	var factor: float = _gift.all_scale
	if patient:
		factor *= _gift.patience_scale
	if _gift.one_point and not action.sweeping():
		factor *= 2.0
	if pool == Vitals.Pool.LIFE and action.form_of(self) == Action.Form.AID:
		factor *= _gift.aid_life_scale
	return factor

# Whether this unit may not take an Action now for a price its Traits pay (SOURCE.md, the
# keystones): a Strike, an Aid, a Ward, Defend, a Shift or a Sweep forbidden, or the Action it
# took last turn (Ever-Changing).
func forbids(action: Action) -> bool:
	var form: Action.Form = action.form_of(self)
	if action is Defend:
		return _gift.no_defend
	if action is Use:
		return false
	return (_gift.no_strikes and form == Action.Form.STRIKE) \
			or (_gift.no_aid and form == Action.Form.AID) \
			or (_gift.no_ward and form == Action.Form.WARD) \
			or (_gift.no_shift and form == Action.Form.SHIFT) \
			or (_gift.no_sweeps and action.sweeping()) \
			or (_gift.no_repeat and previous_actions.has(action))

# Whether no one may empower an Action aimed at this unit: it, or an ally beside it, holds Null.
func empower_warded() -> bool:
	if _gift.null_ward:
		return true
	if battle == null:
		return false
	for one: Entity in battle.formation.beside(self):
		if one.alive() and not one.hostile(self) and one._gift.null_ward:
			return true
	return false

# Whether a striker may not aim at this unit at all: one with a lesser share of its Life than
# this unit's, under a tyrant (Tyrant).
func spurns(striker: Entity) -> bool:
	return _gift.tyrant and striker.share_of_life() < share_of_life()

# Whether an ally of this unit's has struck a target this round.
func _struck_by_ally(mark: Entity) -> bool:
	for one: Entity in mark.struck_by:
		if one != self and is_instance_valid(one) and not one.hostile(self):
			return true
	return false

# How much harder a striker's blows land on this unit for a mark that answers to the striker's
# side (Harpooned): only the layer's allies, never the layer.
func allied_hurt(striker: Entity) -> float:
	var factor: float = 1.0
	for one: Condition in _worn:
		if one.allied_hurt_scale == 1.0:
			continue
		var layer: Entity = one.laid_by(self)
		if layer != null and layer != striker and not layer.hostile(striker):
			factor *= one.allied_hurt_scale
	return factor

# The Power this unit's Actions cost more for what taxes them while its layer stands (Coiled).
func tax() -> int:
	var dearer: int = 0
	for one: Condition in _worn:
		if one.cost_tax > 0 and one.laid_by(self) != null:
			dearer += one.cost_tax
	return dearer

# Whether this unit's next single-target harm goes astray (Misdirected).
func misdirected() -> bool:
	return misdirection() != null

# What sends this unit's next single-target harm astray, or null.
func misdirection() -> Condition:
	for one: Condition in _worn:
		if one.misdirects:
			return one
	return null

# Whoever misdirected this unit, while they stand; null otherwise.
func misdirector() -> Entity:
	var worn_one: Condition = misdirection()
	return worn_one.laid_by(self) if worn_one != null else null

# Whether the first single-target Action aimed at this unit this fight would still go astray
# (Glamour).
func glamour_ready() -> bool:
	return _gift.glamour and not glamour_spent

# The unit standing that wears a Condition this unit laid, for one that stands on a single bearer
# per layer (the Crow, the Bond, Harpooned); null with none.
func marked_with(condition: Condition) -> Entity:
	if battle == null:
		return null
	for one: Entity in battle.units():
		if one.wears(condition) and condition.laid_by(one) == self:
			return one
	return null

# How many stacks this unit carries, of every element.
func stacked() -> int:
	var count: int = 0
	for key: StringName in stacks:
		count += stacks[key]
	return count

# The element whose stacks were laid on this unit last, or none.
func last_stacked() -> StringName:
	return stacks.keys().back() if not stacks.is_empty() else &""

# The unit on this one's side standing before it, which an enemy's next blow on it lands on
# instead (Stand Before): one wearing a guard that covers whoever has the least Life on its side,
# when that is this unit; null otherwise.
func guardian_of() -> Entity:
	if battle == null:
		return null
	for one: Entity in battle.units():
		if one == self or one.hostile(self) or not one.covering():
			continue
		var weakest: Entity = null
		for other: Entity in battle.side(team):
			if other != one and (weakest == null or other.life < weakest.life):
				weakest = other
		if weakest == self:
			return one
	return null

# Whether this unit stands ready to take a blow in an ally's place.
func covering() -> bool:
	for one: Condition in _worn:
		if one.covers:
			return true
	return false

# The share of a blow that lands while this unit's guard is ready for it (En Garde), or 0.
func parry_share() -> float:
	for one: Condition in _worn:
		if one.parry_share > 0.0:
			return one.parry_share
	return 0.0

# The strike this unit answers a parried blow with (En Garde), or null.
func parry_answer() -> Ability:
	for one: Condition in _worn:
		if one.parry_share > 0.0:
			return one.parry_answer
	return null

# The stacks this unit's Strikes also lay, from what it carries and wears (Pale Vow, Static).
func strike_doses() -> Array[ElementDose]:
	var found: Array[ElementDose] = []
	for one: Rule in _rules:
		found.append_array(one.strike_doses(self))
	return found

# Whether stacks of an element on this unit stay put but for a burst: laid by one whose stacks
# persist (Persistence).
func stack_fixed(key: StringName, _by: Entity = null) -> bool:
	var layer: Entity = stack_layers.get(key, null)
	return layer != null and is_instance_valid(layer) and layer._gift.persistence

# A counter a rule of this unit's keeps for the fight (a once-a-round answer, a turn's Strike).
func counter(key: StringName) -> int:
	return counters.get(key, 0)

# Sets a counter a rule of this unit's keeps.
func set_counter(key: StringName, value: int) -> void:
	counters[key] = value
	pass

# Whether this unit shows the party how hard the enemy's intents will land.
func foresight() -> bool:
	return _gift.foresight

# Whether a worn condition costs this unit its turn.
func skips() -> bool:
	return _skips

# Whether a condition cannot land on this unit, which a Nightmare's immunities decide.
func shields(condition: Condition) -> bool:
	return nightmare != null and nightmare.immunities.has(condition)

# -------------------------------------------------------------------------------------------------

# Whether this unit is carrying a condition.
func wears(condition: Condition) -> bool:
	return _worn.has(condition)

# Every condition this unit is carrying.
func worn() -> Array[Condition]:
	var found: Array[Condition] = []
	for one: Condition in _worn:
		found.append(one)
	return found

# What happens at the top of its turn: a passive that regrows Life does, and the levels of what
# it wears do their work — Blaze burns a share of its Life, Dawn heals one, Night saps its
# Essence. The stacks it carries do nothing until they burst.
func upkeep() -> Outcome:
	var made: Outcome = Outcome.natural()
	var whole: int = vitals().life
	for one: Passive in _passives:
		if one.regrowth > 0.0 and life < whole:
			made.flows.append(PoolChange.restore(self, Vitals.Pool.LIFE,
					maxi(roundi(float(whole) * one.regrowth), 1), tr(one.display_name)))
	for one: Condition in _worn:
		var level: int = level_of(one)
		if level <= 0:
			continue
		if one.burn_share > 0.0:
			var burned: PoolChange = PoolChange.drain(self, Vitals.Pool.LIFE,
					maxi(roundi(float(whole) * one.burn_share * float(level)), 1),
					tr(one.display_name))
			burned.attribute = Attributes.Kind.INTELLECT
			made.flows.append(burned)
		if one.glow_share > 0.0:
			made.flows.append(PoolChange.restore(self, Vitals.Pool.LIFE,
					maxi(roundi(float(whole) * one.glow_share * float(level)), 1),
					tr(one.display_name)))
		if one.sap > 0 and essence > 0:
			made.flows.append(PoolChange.drain(self, Vitals.Pool.ESSENCE, one.sap * level,
					tr(one.display_name)))
			_tide(made)
	return made

# Whoever drinks the Essence their enemies lose to Night regains some of their own (Night Tide).
func _tide(made: Outcome) -> void:
	if battle == null:
		return
	for one: Entity in battle.units():
		if one.hostile(self) and one._gift.night_tide > 0:
			made.flows.append(PoolChange.restore(one, Vitals.Pool.ESSENCE, one._gift.night_tide,
					tr("Night Tide")))
	pass

# Everything this unit can do: its Actions, Defend and the Item; in a beast's shape, no Item.
func all_actions() -> Array[Action]:
	return _shifted_actions if shifted else _all_actions

# The Defend this unit may take instead of an Action, or null for one that has none (a Nightmare).
func defending() -> Action:
	for one: Action in all_actions():
		if one is Defend:
			return one
	return null

# The actions on one page of the battle menu (SOURCE.md, Actions: two pages of four): its first
# four Actions, the four after them, or the Item.
func menu(group: int) -> Array[Action]:
	match group:
		ACTION_GROUP:
			return _actions.slice(0, PAGE_SIZE)
		MORE_GROUP:
			return _actions.slice(PAGE_SIZE, PAGE_SIZE * 2)
	var found: Array[Action] = []
	for one: Action in all_actions():
		if one is Use:
			found.append(one)
	return found

# Which animation an action calls for: its own pose, or by how it is delivered — a strike in
# melee, a cast at range, and in place a cast at a foe and a gesture otherwise.
static func mood_of(action: Action, order: Order = null) -> StringName:
	match action.pose:
		Action.Pose.CAST:
			return &"cast"
		Action.Pose.STRIKE:
			return &"strike"
	match action.delivered(order):
		Action.Delivery.MELEE:
			return &"strike"
		Action.Delivery.RANGED:
			return &"cast"
	return &"cast" if action.hostile() else &"act"

# The brain behind this unit, falling back to the brute when none is authored.
func tactics() -> Tactics:
	var mind: Tactics = null
	if character != null:
		mind = character.tactics
	elif summon != null:
		mind = summon.tactics
	else:
		mind = nightmare.tactics
	return mind if mind != null else FALLBACK_TACTICS

# -------------------------------------------------------------------------------------------------

# The fall of a companion: everything it carries drops off it, and its body topples but stays.
func collapse() -> void:
	_worn.clear()
	layers.clear()
	stacks.clear()
	_tally()
	_tell()
	view.collapse()
	pass

# -------------------------------------------------------------------------------------------------

# Pays for an Action: its Power (in Life for a unit that has none, Blood Magic; a Power it is short
# of in Essence, once a turn, Transmute) and the Essence an empowered one adds (an Essence it is
# short of in Power, once a turn, Transmute; and the rest in Life by a unit that may, Blood
# Price); and since it acts, what it wears until it next acts (Confluence, or what lasts only
# this turn) comes off.
func spend(amount: int, spirit: int = 0) -> void:
	var owed: int = amount
	var owed_spirit: int = spirit
	if _gift.blood_magic:
		life = maxi(life - owed * blood_price(), 1)
		owed = 0
	elif _gift.transmute and counter(TRANSMUTED) == 0 and owed > power and essence > 0:
		set_counter(TRANSMUTED, 1)
		essence -= 1
		owed -= 1
	power = maxi(power - owed, 0)
	if _gift.transmute and counter(TRANSMUTED) == 0 and owed_spirit > essence and power > 0:
		set_counter(TRANSMUTED, 1)
		power -= 1
		owed_spirit -= 1
	var short: int = maxi(owed_spirit - essence, 0)
	essence = maxi(essence - owed_spirit, 0)
	if short > 0:
		life = maxi(life - short * essence_price(), 1)
	var shed: bool = false
	for one: Condition in _worn.keys():
		if one.wear in [Condition.Wear.NEXT_ACTION, Condition.Wear.THIS_TURN]:
			_worn.erase(one)
			layers.erase(one)
			shed = true
	if shed:
		_tally()
	_tell()
	pass

# The Life one point of Essence costs this unit when it has none left to pay with; nothing for a
# unit that cannot pay that way.
func essence_price() -> int:
	if _gift.life_price <= 0.0:
		return 0
	return maxi(ceili(float(vitals().life) * _gift.life_price), 1)

# The Essence this unit can pay: what it has, and what its Life could buy without taking the last
# of it.
func essence_reach() -> int:
	var price: int = essence_price()
	if price <= 0:
		return essence
	@warning_ignore("integer_division")
	return essence + maxi(life - 1, 0) / price

# Whether this unit may take an Action empowered at all: not under a keystone that forbids it
# (Overflow, Null).
func may_empower() -> bool:
	return not _gift.no_empower

# The Life one Power costs this unit when it pays its Actions in Life (Blood Magic).
func blood_price() -> int:
	return maxi(ceili(float(vitals().life) * BLOOD_SHARE), 1)

# The Power this unit can pay: what it has, a Power's worth of Essence once a turn (Transmute),
# or, for one that pays in Life, what its Life could buy without taking the last of it.
func power_reach() -> int:
	if _gift.blood_magic:
		@warning_ignore("integer_division")
		return maxi(life - 1, 0) / blood_price()
	var spare: int = 1 if _gift.transmute and counter(TRANSMUTED) == 0 and essence > 0 else 0
	return power + spare

# The Power this unit's Actions cost less (Overflow).
func cost_cut() -> int:
	return _gift.cost_cut

# The two elements this unit's default empowered forms lay, one at random (SOURCE.md,
# Empowering).
func affinities() -> Array[StringName]:
	var none: Array[StringName] = []
	if character != null:
		return character.affinities
	return nightmare.affinities if nightmare != null else none

# How many Actions this unit takes a turn, before any follow-up: one, and a boss two.
func actions_per_turn() -> int:
	return maxi(nightmare.actions_per_turn, 1) if nightmare != null else 1

# Puts a condition on, for so many turns or at a level (the higher of the one it wears and the
# new one), refusing it outright if this unit is shielded from it; a harmful one lands a level
# lower on a unit that eases them (Adaptable), and not at all with no level left.
func adorn(condition: Condition, turns: int, level: int = 0) -> void:
	if shields(condition):
		if not quiet:
			view.show_popup(tr("IMMUNE"), EntityView.POP_TINT)
		return
	var gained: int = maxi(level, 1)
	if condition.levelled() and condition.bane and _gift.harm_ease > 0:
		gained -= _gift.harm_ease
		if gained <= 0:
			return
	var gaining: bool = not _worn.has(condition)
	if condition.levelled():
		_worn[condition] = maxi(_worn.get(condition, 0), gained)
	elif condition.lasting() or turns <= 0:
		_worn[condition] = 0
	elif _worn.get(condition, 1) > 0:
		_worn[condition] = maxi(_worn.get(condition, 0), turns)
	if gaining:
		_fresh.append(condition)
	_tally()
	_tell()
	pass

# Takes a condition off, and forgets who laid it.
func lift(condition: Condition) -> void:
	_worn.erase(condition)
	layers.erase(condition)
	_tally()
	_tell()
	pass

# Moves one pool by an amount: a gain up to what the pool holds whole, but never lowering one that
# stands above it, or past the whole when it may (`beyond`: a Ward's barriers); a loss down to
# nothing. Life nothing may restore (Death Wish, Return) stays as it is, but for what the rule
# itself gives back (`forced`).
func flow(which: Vitals.Pool, amount: int, beyond: bool = false, forced: bool = false) -> void:
	var whole: Vitals = vitals()
	match which:
		Vitals.Pool.LIFE:
			if amount > 0 and _gift.no_healing and not forced:
				return
			life = _moved(life, amount, whole.life)
		Vitals.Pool.POWER:
			power = _moved(power, amount, whole.power)
		Vitals.Pool.ESSENCE:
			essence = _moved(essence, amount, whole.essence)
		Vitals.Pool.GUARD:
			guard = maxi(guard + amount, 0) if beyond else _moved(guard, amount, guard_whole())
	_tell()
	pass

# Gives back Power an action cost, outright, whatever the pool holds whole: Power given back is
# Power that was there.
func refund(amount: int) -> void:
	power += maxi(amount, 0)
	_tell()
	pass

# Whether a blow that would put this unit down would leave it at 1 Life instead (Lucid).
func would_endure() -> bool:
	return life > 0 and endured < _gift.endures

# Takes damage off Life. A rider's mount takes it first, and at none of its own throws them, to
# fight on foot until the fight ends (Mounted); a blow that would take the last of the unit's own
# Life leaves 1 instead on one that endures (Last Stand), as many times a fight as its passives
# say, or on one that fights on past its fall until its next turn closes (Revenant, whose Life
# then stays at 1 until it does). Half of what a blow takes comes back at the start of the unit's
# next turn when it says so (Return).
func wound(hurt: int) -> void:
	var amount: int = hurt
	if is_decoy():
		_tell()
		return
	if shell_life > 0 and amount > 0:
		var held: int = mini(amount, shell_life)
		shell_life -= held
		amount -= held
	if astride() and amount > 0:
		var borne: int = mini(amount, mount_life)
		mount_life -= borne
		amount -= borne
		if mount_life <= 0:
			mounted = false
			if not quiet:
				view.show_popup(tr("UNHORSED"), EntityView.FELL_TINT)
	if skin_life > 0 and amount > 0:
		var shed: int = mini(amount, skin_life)
		skin_life -= shed
		amount -= shed
		if skin_life <= 0:
			shifted = false
			if not quiet:
				view.show_popup(tr("SHAPE FALLS AWAY"), EntityView.FELL_TINT)
	var before: int = life
	if counter(UNDYING) == 1:
		life = 1
	elif amount >= life and life > 0 and endured < _gift.endures:
		endured += 1
		life = 1
		if not quiet:
			view.show_popup(tr("ENDURES"), EntityView.POP_TINT)
	elif amount >= life and life > 0 and _gift.revenant and counter(UNDYING) == 0:
		set_counter(UNDYING, 1)
		life = 1
		if not quiet:
			view.show_popup(tr("FIGHTS ON"), EntityView.POP_TINT)
	else:
		life = maxi(life - amount, 0)
	if _gift.returns_blows > 0.0 and life > 0:
		returning += roundi(float(before - life) * _gift.returns_blows)
	_tell()
	pass

# Gains or loses stacks of an element, remembering who laid the last of them; one that comes to
# nothing leaves the row, so the next stacks of it are laid at the end.
func add_stacks(key: StringName, amount: int, layer: Entity = null) -> void:
	var left: int = mini(maxi(stack(key) + amount, 0), Element.STACK_CAP)
	if left > 0:
		stacks[key] = left
		if amount > 0 and layer != null:
			stack_layers[key] = layer
	else:
		stacks.erase(key)
		stack_layers.erase(key)
	_tell()
	pass

# Names the foes whose declared intent falls on this unit, which its party card shows as an
# alert; none clears it.
func set_threats(foes: Array[Entity]) -> void:
	threats = foes
	pass

# Starts this unit's turn (SOURCE.md, The pools): nothing refills, but the levels of its
# Fracture take a Power each, nothing it wears is new any more, and a rider has their charge
# again. The planner calls it too, on a quiet unit, to plan from the turn's opening.
func begin_turn() -> void:
	_fresh.clear()
	blows_taken = 0
	parried = 0
	set_counter(TRANSMUTED, 0)
	turn_actions.clear()
	power = maxi(power - _power_drain, 0)
	charged = false
	_tell()
	pass

# Counts every condition worn for turns down a turn and drops what ran out.
func tick_conditions() -> void:
	for one: Condition in _worn.keys():
		if one.levelled() or _worn[one] <= 0:
			continue
		_worn[one] -= 1
		if _worn[one] <= 0:
			_worn.erase(one)
			layers.erase(one)
	_tally()
	_tell()
	pass

# At the end of this unit's turn: every condition worn at a level loses one, and what clears when
# the turn ends goes, except whatever landed during this very turn; what lasts only this turn
# goes whenever it landed. Harms held fast by a bond whose layer stands lose nothing (the Bond).
func wear_down() -> void:
	var held: bool = _harms_held()
	for one: Condition in _worn.keys():
		if one.wear == Condition.Wear.THIS_TURN:
			_worn.erase(one)
			continue
		if _fresh.has(one) or (held and one.bane and one.wear == Condition.Wear.LEVEL):
			continue
		if one.wear == Condition.Wear.LEVEL and _slowed_now(one):
			continue
		match one.wear:
			Condition.Wear.LEVEL:
				_worn[one] -= 1
				if _worn[one] <= 0:
					_worn.erase(one)
			Condition.Wear.TURN_END:
				_worn.erase(one)
	for one: Condition in layers.keys():
		if not _worn.has(one):
			layers.erase(one)
	_tally()
	_tell()
	pass

# -------------------------------------------------------------------------------------------------

# What a turn can change on this unit, for the planner to play a turn out on and put back.
func state() -> EntityState:
	var saved: EntityState = EntityState.new()
	saved.life = life
	saved.power = power
	saved.essence = essence
	saved.guard = guard
	saved.poise = poise
	saved.endured = endured
	saved.stacks = stacks.duplicate()
	saved.stack_layers = stack_layers.duplicate()
	saved.blows_taken = blows_taken
	saved.parried = parried
	saved.struck_by = struck_by.duplicate()
	saved.acts_last = acts_last
	saved.glamour_spent = glamour_spent
	saved.falls = falls.duplicate()
	saved.counters = counters.duplicate()
	saved.last_form = last_form
	saved.patient = patient
	saved.returning = returning
	saved.last_taken = last_taken
	saved.gone = gone
	saved.decoy_hits = decoy_hits
	saved.skin_life = skin_life
	saved.shell_life = shell_life
	saved.soul_scars = soul_scars
	saved.turn_actions = turn_actions.duplicate()
	saved.worn = _worn.duplicate()
	saved.fresh = _fresh.duplicate()
	saved.layers = layers.duplicate()
	saved.down = down
	saved.fell_to = fell_to
	saved.mounted = mounted
	saved.mount_life = mount_life
	saved.charged = charged
	saved.shifted = shifted
	saved.prey = prey
	saved.prey_bleeds = prey_bleeds
	saved.hounds = hounds.duplicate()
	return saved

# Puts back what state() took, telling nobody, since nothing was ever shown changing.
func restore(saved: EntityState) -> void:
	life = saved.life
	power = saved.power
	essence = saved.essence
	poise = saved.poise
	endured = saved.endured
	stacks.assign(saved.stacks)
	stack_layers.assign(saved.stack_layers)
	blows_taken = saved.blows_taken
	parried = saved.parried
	struck_by.assign(saved.struck_by)
	acts_last = saved.acts_last
	glamour_spent = saved.glamour_spent
	falls.assign(saved.falls)
	counters.assign(saved.counters)
	last_form = saved.last_form
	patient = saved.patient
	returning = saved.returning
	last_taken = saved.last_taken
	gone = saved.gone
	decoy_hits = saved.decoy_hits
	skin_life = saved.skin_life
	shell_life = saved.shell_life
	soul_scars = saved.soul_scars
	turn_actions.assign(saved.turn_actions)
	_worn.assign(saved.worn)
	_fresh.assign(saved.fresh)
	layers.assign(saved.layers)
	down = saved.down
	fell_to = saved.fell_to
	mounted = saved.mounted
	mount_life = saved.mount_life
	charged = saved.charged
	shifted = saved.shifted
	prey = saved.prey
	prey_bleeds = saved.prey_bleeds
	hounds.assign(saved.hounds)
	_tally()
	guard = saved.guard
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Hands this combatant to its view, which dresses the body and wires the plate.
func _ready() -> void:
	view.setup(self)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Whether this is a summoned creature whose owner is still there to take its measure from.
func _called() -> bool:
	return master != null and is_instance_valid(master) and master.character != null

# Works out what this unit can do in its beast's shape: everything but the Item.
func _shape_kit() -> void:
	_shifted_actions = []
	for one: Action in _all_actions:
		if not one is Use:
			_shifted_actions.append(one)
	pass

# One pool moved by an amount: a gain up to the whole, never below where it stood; a loss down to
# nothing.
func _moved(left: int, amount: int, whole: int) -> int:
	if amount >= 0:
		return maxi(left, mini(left + amount, whole))
	return maxi(left + amount, 0)

# Says that something changed, unless the planner is playing a turn out on this unit quietly.
func _tell() -> void:
	if not quiet:
		changed.emit()
	pass

# Works out again everything that follows from what this unit wears, whenever that changes:
# the list of its live rules, and every total the planner and the runner ask for, so none of
# them walks the Conditions again. Its Guard follows what it wears there and then: the barriers
# a level adds arrive standing, and it never keeps more than its whole (a level of Ether gone,
# or of Entanglement come), which a unit that stands fast against lowering never loses to
# (Mountain).
func _tally() -> void:
	var live: Array[Rule] = []
	live.assign(_passives)
	var gift_before: int = _guard_gift
	var toll_before: int = _guard_toll
	_frailty = _gift.hurt_scale
	_boost = _gift.boost
	_guard_gift = 0
	_guard_toll = 0
	_harm_factor = 1.0
	_discount = 0
	_leech = 0.0
	_spark = 0
	_power_drain = 0
	_skips = false
	_mirror = 0.0
	_strike_step = 0.0
	for one: Condition in _worn:
		live.append(one)
		var level: int = level_of(one)
		_frailty *= one.hurt_scale
		if one.boost != null:
			_boost = one.boost.plus(_boost)
		var step: int = one.guard_step * level
		if step > 0:
			_guard_gift += step
		elif not _gift.steadfast:
			_guard_toll -= step
		_harm_factor += one.harm_step * float(level)
		_discount += one.cost_cut * level
		_leech += one.leech_share * float(level)
		_spark += one.spark * level
		_power_drain += one.power_drain * level
		_skips = _skips or one.skips
		_mirror = maxf(_mirror, one.reflect)
		_strike_step += one.strike_step * float(maxi(level, 1))
	_harm_factor = maxf(_harm_factor, 0.0)
	_rules = live
	guard = maxi(guard + (_guard_gift - gift_before) - (_guard_toll - toll_before), 0)
	pass

# Remembers how this unit stands as a round opens, for a rewind to bring it back to (Rewind).
func remember_round() -> void:
	round_start = {"life": life, "guard": guard, "stacks": stacks.duplicate()}
	pass

# Brings this unit back to how it stood when the round opened: its Life, its Guard and its stacks.
func rewind_round() -> void:
	if round_start.is_empty():
		return
	life = maxi(int(round_start["life"]), life)
	guard = int(round_start["guard"])
	stacks.assign(round_start["stacks"])
	_tell()
	pass

# Closes this unit's turn on what it did: the Actions it took are the ones it may not take next
# turn (Ever-Changing), and a turn that Defended readies the next Action (Patience).
func end_turn() -> void:
	previous_actions = turn_actions.duplicate()
	for one: Action in turn_actions:
		if one is Defend:
			patient = true
	pass

# Whether a level of a Condition laid by one whose Conditions last (Unending) is kept this time:
# such a level is lost only every other turn.
func _slowed_now(one: Condition) -> bool:
	var layer: Entity = layers.get(one, null)
	if layer == null or not is_instance_valid(layer) or not layer._gift.unending:
		return false
	var key: StringName = StringName("slowed_%s" % one.resource_path.get_file())
	set_counter(key, 1 - counter(key))
	return counter(key) == 1

# Whether what this unit wears holds its harms fast: a bond whose layer still stands.
func _harms_held() -> bool:
	for one: Condition in _worn:
		if one.freezes_harms and one.laid_by(self) != null:
			return true
	return false

# The share of a sweep's blow the neighbours in this unit's line take off it: the best shelter of
# those standing beside it (Shelter).
func _sheltered() -> float:
	var share: float = 0.0
	if battle == null:
		return share
	for other: Entity in battle.formation.beside(self):
		if other.alive():
			share = maxf(share, other._gift.shelter)
	return share
