class_name Entity
extends Node3D

# One combatant for one battle, built from a Character or a Nightmare: its pools as they stand,
# the element stacks it carries (in the order they were first laid, which is the order they
# burst in) and the Conditions it wears (for so many turns, or at a level), its poise, and the
# rules those add up to. Nothing here changes during a fight except through the runner, and every
# change says so (`changed`). How it looks — the body, the ring, the plate, the numbers floating
# off it — is its view's (`EntityView`, the child `View`), which repaints on that signal.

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
const GROUPS: Array[String] = ["Actions", "Items"]
const ACTION_GROUP: int = 0
const ITEM_GROUP: int = 1
const GUARD_MOST: int = 60
const FALLBACK_TACTICS: Tactics = preload("res://battle/tactics/brute.tres")
const BROKEN_PATH: String = "res://characters/conditions/broken.tres"

# -------------------------------------------------------------------------------------------------

@export var team: Team = Team.ALLY

var character: Character = null
var nightmare: Nightmare = null
var battle: Battle = null
var rank: int = 0

# -------------------------------------------------------------------------------------------------

@onready var view: EntityView = %View

var life: int = 0
var power: int = 0
var essence: int = 0
var initiative: int = 0
var poise: int = 0
var declared: Array[Intent] = []
var quiet: bool = false
var threats: Array[Entity] = []
var down: bool = false
var fell_to: Attributes.Kind = Attributes.Kind.STRENGTH
var notes: Dictionary[StringName, Variant] = {}
var stacks: Dictionary[StringName, int] = {}

var _whole: Vitals = null
var _deeds: Array[Action] = []
var _passives: Array[Rule] = []
var _worn: Dictionary[Condition, int] = {}
var _fresh: Array[Condition] = []

static var _broken: Condition = null

# =================================================================================================
# METHODS
# =================================================================================================

# The Condition a Nightmare wears when its poise is gone (GAME.md, Break), loaded on first use.
static func broken_mark() -> Condition:
	if _broken == null:
		_broken = load(BROKEN_PATH) as Condition
	return _broken

# Rebuilds everything derived from the Character or Nightmare behind this body, and fits its view
# to it.
func rebuild() -> void:
	_whole = null
	var whole: Vitals = vitals()
	_whole = whole
	_deeds = character.deeds() if character != null else nightmare.actions
	_passives.clear()
	if character != null:
		for one: Passive in character.passives():
			_passives.append(one)
	life = maxi(character.life(), 1) if character != null else whole.life
	power = whole.power
	essence = character.essence() if character != null else whole.essence
	initiative = whole.initiative
	poise = poise_most()
	view.refit()
	pass

# -------------------------------------------------------------------------------------------------

# The name this reads as, in the player's language.
func title() -> String:
	return tr(character.display_name) if character != null else tr(nightmare.display_name)

# The portrait to show, from whichever of Character or Nightmare is behind it.
func portrait_image() -> Texture2D:
	return character.portrait_image() if character != null else nightmare.portrait

# The colour this body is painted.
func tint() -> Color:
	return character.tint() if character != null else nightmare.tint

# The full pools, cached since rebuild() so the AI's inner loop does not re-derive them.
func vitals() -> Vitals:
	if _whole != null:
		return _whole
	return Stats.derive(character) if character != null else Stats.of_nightmare(nightmare)

# How much is left of one pool.
func pool_left(which: Vitals.Pool) -> int:
	match which:
		Vitals.Pool.LIFE:
			return life
		Vitals.Pool.POWER:
			return power
	return essence

# One attribute score, including whatever the live rules boost it by.
func score(kind: Attributes.Kind) -> int:
	if character != null:
		return character.attributes().value(kind) + _boost(kind)
	return (nightmare.scores.value(kind) if nightmare.scores != null else 0) + _boost(kind)

# How many stacks of one element this unit carries.
func stack(key: StringName) -> int:
	return stacks.get(key, 0)

# Whether this unit takes an element at half: a Nightmare's own resistance.
func resists(key: StringName) -> bool:
	return nightmare != null and nightmare.resists.has(key)

# Whether an element wears this unit's poise: a Nightmare's own weakness.
func weak_to(key: StringName) -> bool:
	return nightmare != null and nightmare.weak_to.has(key)

# How large this body stands, which only Nightmares vary.
func stature() -> float:
	return nightmare.stature if nightmare != null else 1.0

# The body's height in metres, by its stature.
func height() -> float:
	return HEIGHT * stature()

# Whether there is any Life left.
func alive() -> bool:
	return life > 0

# Whether two units are on opposite sides.
func hostile(other: Entity) -> bool:
	return team != other.team

# Every rule live right now: the passives carried and the Conditions worn.
func rules() -> Array[Rule]:
	var found: Array[Rule] = _passives.duplicate()
	for one: Condition in _worn:
		found.append(one)
	return found

# How much harder every blow lands on this unit, from what it wears.
func frailty() -> float:
	var factor: float = 1.0
	for one: Rule in rules():
		factor *= one.hurt_scale
	return factor

# The most unspent Power this unit keeps from one turn to the next.
func carry() -> int:
	var most: int = 0
	for one: Rule in rules():
		most = maxi(most, one.carry)
	return most

# The critical chance every rule adds to this unit's strikes.
func keenness() -> float:
	var total: float = 0.0
	for one: Rule in rules():
		total += one.keen
	return total

# The stacks every rule adds to each element this unit applies.
func potency() -> int:
	var total: int = 0
	for one: Rule in rules():
		total += one.potency
	return total

# What every rule adds to the healing this unit gives.
func mending() -> int:
	var total: int = 0
	for one: Rule in rules():
		total += one.mending
	return total

# The poise this unit has whole: a Nightmare's own, and none for anyone else.
func poise_most() -> int:
	return nightmare.poise if nightmare != null else 0

# The damage one blow must deal to wear this unit's poise.
func heavy() -> int:
	return nightmare.heavy() if nightmare != null else 0

# The share of every blow this unit ignores, in whole percent: its Guard with what the levels of
# what it wears add or take (Ether, Entanglement), never under nothing or over GUARD_MOST.
func guard() -> int:
	var total: int = vitals().guard
	for one: Condition in _worn:
		total += one.guard_step * level_of(one)
	return clampi(total, 0, GUARD_MOST)

# A blow's damage once this unit's Guard has taken its share and its frailty (Broken) its toll.
func guarded(raw: float) -> int:
	return roundi(maxf(raw, 0.0) * frailty() * (1.0 - float(guard()) / 100.0))

# How much of their damage this unit's blows keep: less for every level of Miasma.
func harm_factor() -> float:
	var factor: float = 1.0
	for one: Condition in _worn:
		factor += one.harm_step * float(level_of(one))
	return maxf(factor, 0.0)

# How much Power the levels of what this unit wears take off its next Action (Confluence).
func discount() -> int:
	var total: int = 0
	for one: Condition in _worn:
		total += one.cost_cut * level_of(one)
	return total

# The share of the damage it deals this unit heals, from the levels of its Vampirism.
func leech() -> float:
	var total: float = 0.0
	for one: Condition in _worn:
		total += one.leech_share * float(level_of(one))
	return total

# The Life this unit loses every time it uses an Action, from the levels of its Spark.
func spark_toll() -> int:
	var total: int = 0
	for one: Condition in _worn:
		total += one.spark * level_of(one)
	return total

# How many of the enemies' declared intents name this unit alone, each step counted; a deed on a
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

# The flat damage the live rules add to a deed against a target.
func bonus(deed: Action, target: Entity) -> int:
	var total: int = 0
	for one: Rule in rules():
		total += one.bonus_for(self, deed, target)
	return total

# The multiplier the live rules put on a deed's damage.
func damage_scale(deed: Action) -> float:
	var factor: float = 1.0
	for one: Rule in rules():
		factor *= one.scale_for(self, deed)
	return factor

# Whether this unit shows the party how hard the enemy's intents will land.
func foresight() -> bool:
	for one: Rule in rules():
		if one.foresight:
			return true
	return false

# Whether a worn condition costs this unit its turn.
func skips() -> bool:
	for one: Condition in _worn:
		if one.skips:
			return true
	return false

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

# What the levels of what this unit wears do at the top of its turn: Blaze burns a share of its
# Life, Dawn heals one, Night saps its Essence. The stacks it carries do nothing until they burst.
func upkeep() -> Outcome:
	var made: Outcome = Outcome.natural()
	var whole: int = vitals().life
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
	return made

# Everything this unit can do.
func deeds() -> Array[Action]:
	return _deeds

# The deeds of one command group: the Actions (all but the basic Attack, which has its own
# command) or the Item.
func menu(group: int) -> Array[Action]:
	var found: Array[Action] = []
	for one: Action in _deeds:
		if Entity.group_of(one) == group and not Entity.is_attack(one):
			found.append(one)
	return found

# The basic Attack this unit's class gives it, or null.
func attack() -> Action:
	for one: Action in _deeds:
		if Entity.is_attack(one):
			return one
	return null

# Which command group a deed belongs in.
static func group_of(deed: Action) -> int:
	return ITEM_GROUP if deed is Use else ACTION_GROUP

# Whether a deed is a basic Attack.
static func is_attack(deed: Action) -> bool:
	return deed is Ability and (deed as Ability).basic

# Which animation a deed calls for: its own pose, or by how it is delivered — a strike in melee,
# a cast at range, and in place a cast at a foe and a gesture otherwise.
static func mood_of(deed: Action, order: Order = null) -> StringName:
	match deed.pose:
		Action.Pose.CAST:
			return &"cast"
		Action.Pose.STRIKE:
			return &"strike"
	match deed.delivered(order):
		Action.Delivery.MELEE:
			return &"strike"
		Action.Delivery.RANGED:
			return &"cast"
	return &"cast" if deed.hostile() else &"deed"

# The brain behind this unit, falling back to the brute when none is authored.
func tactics() -> Tactics:
	var mind: Tactics = character.tactics if character != null else nightmare.tactics
	return mind if mind != null else FALLBACK_TACTICS

# -------------------------------------------------------------------------------------------------

# The fall of a companion: everything it carries drops off it, and its body topples but stays.
func collapse() -> void:
	_worn.clear()
	stacks.clear()
	_tell()
	view.collapse()
	pass

# -------------------------------------------------------------------------------------------------

# Pays for an Action: its Power and the Essence an empowered one adds; and since it acts, what
# it wears until it next acts (Confluence, or what lasts only this turn) comes off.
func spend(amount: int, spirit: int = 0) -> void:
	power = maxi(power - amount, 0)
	essence = maxi(essence - spirit, 0)
	for one: Condition in _worn.keys():
		if one.wear in [Condition.Wear.NEXT_ACTION, Condition.Wear.THIS_TURN]:
			_worn.erase(one)
	_tell()
	pass

# Fills Power back up at the top of a turn: its whole and what it kept over, less what the levels
# of its Fracture take.
func renew() -> void:
	var drained: int = 0
	for one: Condition in _worn:
		drained += one.power_drain * level_of(one)
	power = maxi(vitals().power + int(notes.get(&"kept", 0)) - drained, 0)
	notes.erase(&"kept")
	_tell()
	pass

# Puts a condition on, for so many turns or at a level (the higher of the one it wears and the
# new one), refusing it outright if this unit is shielded from it.
func adorn(condition: Condition, turns: int, level: int = 0) -> void:
	if shields(condition):
		if not quiet:
			view.show_popup(tr("IMMUNE"), EntityView.POP_TINT)
		return
	var gaining: bool = not _worn.has(condition)
	if condition.levelled():
		_worn[condition] = maxi(_worn.get(condition, 0), maxi(level, 1))
	elif condition.lasting() or turns <= 0:
		_worn[condition] = 0
	elif _worn.get(condition, 1) > 0:
		_worn[condition] = maxi(_worn.get(condition, 0), turns)
	if gaining:
		_fresh.append(condition)
		condition.gained(self)
	_tell()
	pass

# Takes a condition off.
func lift(condition: Condition) -> void:
	_worn.erase(condition)
	_tell()
	pass

# Moves one pool by an amount, clamped to what it can hold.
func flow(which: Vitals.Pool, amount: int) -> void:
	var whole: Vitals = vitals()
	match which:
		Vitals.Pool.LIFE:
			life = clampi(life + amount, 0, whole.life)
		Vitals.Pool.POWER:
			power = clampi(power + amount, 0, whole.power)
		Vitals.Pool.ESSENCE:
			essence = clampi(essence + amount, 0, whole.essence)
	_tell()
	pass

# Takes damage off Life.
func wound(amount: int) -> void:
	life = maxi(life - amount, 0)
	_tell()
	pass

# Gains or loses stacks of an element; one that comes to nothing leaves the row, so the next
# stacks of it are laid at the end.
func add_stacks(key: StringName, amount: int) -> void:
	var left: int = mini(maxi(stack(key) + amount, 0), Element.STACK_CAP)
	if left > 0:
		stacks[key] = left
	else:
		stacks.erase(key)
	_tell()
	pass

# Names the foes whose declared intent falls on this unit, which its party card shows as an
# alert; none clears it.
func set_threats(foes: Array[Entity]) -> void:
	threats = foes
	pass

# Clears the turn's notes, so what depends on this turn starts afresh.
func begin_turn() -> void:
	notes.erase(&"attacked")
	notes.erase(&"downed")
	_fresh.clear()
	pass

# Counts every condition worn for turns down a turn and drops what ran out.
func tick_conditions() -> void:
	for one: Condition in _worn.keys():
		if one.levelled() or _worn[one] <= 0:
			continue
		_worn[one] -= 1
		if _worn[one] <= 0:
			_worn.erase(one)
	_tell()
	pass

# At the end of this unit's turn: every condition worn at a level loses one, and what clears when
# the turn ends goes, except whatever landed during this very turn; what lasts only this turn
# goes whenever it landed.
func wear_down() -> void:
	for one: Condition in _worn.keys():
		if one.wear == Condition.Wear.THIS_TURN:
			_worn.erase(one)
			continue
		if _fresh.has(one):
			continue
		match one.wear:
			Condition.Wear.LEVEL:
				_worn[one] -= 1
				if _worn[one] <= 0:
					_worn.erase(one)
			Condition.Wear.TURN_END:
				_worn.erase(one)
	_tell()
	pass

# Drops the conditions that only last while untouched.
func clear_unhurt_states() -> void:
	for one: Condition in _worn.keys():
		if one.keep == Condition.Keep.UNHURT:
			_worn.erase(one)
	_tell()
	pass

# -------------------------------------------------------------------------------------------------

# What a turn can change on this unit, for the planner to play a turn out on and put back.
func state() -> Array:
	return [life, power, essence, poise, stacks.duplicate(), _worn.duplicate(),
			_fresh.duplicate(), notes.duplicate()]

# Puts back what state() took, telling nobody, since nothing was ever shown changing.
func restore(saved: Array) -> void:
	life = saved[0]
	power = saved[1]
	essence = saved[2]
	poise = saved[3]
	stacks.assign(saved[4])
	_worn.assign(saved[5])
	_fresh.assign(saved[6])
	notes.assign(saved[7])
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

# Says that something changed, unless the planner is playing a turn out on this unit quietly.
func _tell() -> void:
	if not quiet:
		changed.emit()
	pass

# What the live rules add to one attribute.
func _boost(kind: Attributes.Kind) -> int:
	var total: int = 0
	for one: Rule in rules():
		if one.boost != null:
			total += one.boost.value(kind)
	return total

