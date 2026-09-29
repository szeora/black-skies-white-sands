class_name Entity
extends Node3D

# One combatant for one battle, built from a Character or a Nightmare: its pools as they stand,
# the element stacks and Conditions it carries, the Defiance it holds ready, its poise, and the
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
const GROUPS: Array[String] = ["Action", "Spell", "Defiance", "Item"]
const ITEM_GROUP: int = 3
const FALLBACK_TACTICS: Tactics = preload("res://battle/tactics/brute.tres")
const FRACTURED_PATH: String = "res://characters/conditions/fractured.tres"

# -------------------------------------------------------------------------------------------------

@export var team: Team = Team.ALLY

var character: Character = null
var nightmare: Nightmare = null
var battle: Battle = null
var rank: int = 0

# -------------------------------------------------------------------------------------------------

@onready var view: EntityView = %View

var life: int = 0
var energy: int = 0
var power: int = 0
var essence: int = 0
var initiative: int = 0
var poise: int = 0
var declared: Intent = null
var threats: Array[Entity] = []
var down: bool = false
var fell_to: Attributes.Kind = Attributes.Kind.STRENGTH
var held: Action = null
var notes: Dictionary[StringName, Variant] = {}
var stacks: Dictionary[StringName, int] = {}
var blood_from: Entity = null

var _whole: Vitals = null
var _deeds: Array[Action] = []
var _passives: Array[Rule] = []
var _worn: Dictionary[Condition, int] = {}
var _fresh: Array[Condition] = []

static var _fractured: Condition = null

# =================================================================================================
# METHODS
# =================================================================================================

# The Condition a Nightmare wears when its poise is gone, loaded on first use.
static func fractured_mark() -> Condition:
	if _fractured == null:
		_fractured = load(FRACTURED_PATH) as Condition
	return _fractured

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
	power = character.power() if character != null else whole.power
	essence = character.essence() if character != null else whole.essence
	energy = whole.energy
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
		Vitals.Pool.ESSENCE:
			return essence
	return energy

# A skill rating, including whatever the live rules boost its attribute by.
func skill(kind: Skills.Kind) -> int:
	var mark: int = character.skill(kind) if character != null else nightmare.skill(kind)
	return mark + _boost(Skills.attribute_of(kind))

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

# The most unspent Energy this unit keeps from one turn to the next.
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

# Advantage, disadvantage or neither on a skill, with both cancelling out.
func edge(kind: Skills.Kind) -> SkillCheck.Edge:
	var up: bool = false
	var low: bool = false
	for one: Rule in rules():
		var lean: int = one.edge_for(self, kind)
		up = up or lean > 0
		low = low or lean < 0
	if up == low:
		return SkillCheck.Edge.NONE
	return SkillCheck.Edge.ADVANTAGE if up else SkillCheck.Edge.DISADVANTAGE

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

# What the elements this unit carries do at the top of its turn: Blood drains its Life to whoever
# bled it, Dark saps its Essence, Light heals it; then every element but Bramble wears down.
func upkeep() -> Outcome:
	var made: Outcome = Outcome.natural()
	var blood: int = stack(&"blood")
	if blood > 0:
		var drained: PoolChange = PoolChange.drain(self, Vitals.Pool.LIFE, blood,
				Element.named(&"blood"))
		drained.attribute = Element.of(&"blood").attribute
		made.flows.append(drained)
		if blood_from != null and blood_from.alive():
			made.flows.append(PoolChange.restore(blood_from, Vitals.Pool.LIFE, blood,
					Element.named(&"blood")))
	if stack(&"dark") > 0:
		made.flows.append(PoolChange.drain(self, Vitals.Pool.ESSENCE, stack(&"dark"),
				Element.named(&"dark")))
	if stack(&"light") > 0:
		made.flows.append(PoolChange.restore(self, Vitals.Pool.LIFE, stack(&"light"),
				Element.named(&"light")))
	for key: StringName in stacks:
		var kind: Element = Element.of(key)
		if kind != null and kind.decay > 0 and stacks[key] > 0:
			made.doses.append(ElementChange.of(self, key, -mini(kind.decay, stacks[key])))
	return made

# Everything this unit can do.
func deeds() -> Array[Action]:
	return _deeds

# The deeds of one command group: Actions, Spells, Defiances or the Item.
func menu(group: int) -> Array[Action]:
	var found: Array[Action] = []
	for one: Action in _deeds:
		if Entity.group_of(one) == group:
			found.append(one)
	return found

# Which command group a deed belongs in.
static func group_of(deed: Action) -> int:
	return ITEM_GROUP if deed is Use else int(deed.kind)

# Which animation a deed calls for.
static func mood_of(deed: Action) -> StringName:
	if deed.kind == Action.Kind.SPELL:
		return &"cast"
	return &"strike" if deed.hostile() else &"deed"

# The brain behind this unit, falling back to the brute when none is authored.
func tactics() -> Tactics:
	var mind: Tactics = character.tactics if character != null else nightmare.tactics
	return mind if mind != null else FALLBACK_TACTICS

# -------------------------------------------------------------------------------------------------

# The fall of a companion: everything it carries drops off it, and its body topples but stays.
func collapse() -> void:
	_worn.clear()
	stacks.clear()
	changed.emit()
	view.collapse()
	pass

# -------------------------------------------------------------------------------------------------

# Takes a cost out of one pool.
func spend(amount: int, which: Vitals.Pool) -> void:
	match which:
		Vitals.Pool.POWER:
			power = maxi(power - amount, 0)
		Vitals.Pool.ESSENCE:
			essence = maxi(essence - amount, 0)
		_:
			energy = maxi(energy - amount, 0)
	changed.emit()
	pass

# Fills Energy back up at the top of a turn: its whole, what it kept over, and what Air gives and
# Earth takes.
func renew() -> void:
	energy = maxi(vitals().energy + int(notes.get(&"kept", 0)) + stack(&"air") - stack(&"earth"),
			0)
	notes.erase(&"kept")
	changed.emit()
	pass

# Readies a Defiance to be enacted against an enemy's move.
func hold(deed: Action) -> void:
	held = deed
	changed.emit()
	pass

# Lets a held Defiance go, enacted or lapsed.
func release_hold() -> void:
	held = null
	changed.emit()
	pass

# Puts a condition on, refusing it outright if this unit is shielded from it.
func adorn(condition: Condition, turns: int) -> void:
	if shields(condition):
		view.show_popup(tr("IMMUNE"), EntityView.POP_TINT)
		return
	var gaining: bool = not _worn.has(condition)
	if condition.lasting() or turns <= 0:
		_worn[condition] = 0
	elif _worn.get(condition, 1) > 0:
		_worn[condition] = maxi(_worn.get(condition, 0), turns)
	if gaining:
		_fresh.append(condition)
		condition.gained(self)
	changed.emit()
	pass

# Takes a condition off.
func lift(condition: Condition) -> void:
	_worn.erase(condition)
	changed.emit()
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
		Vitals.Pool.ENERGY:
			energy = maxi(energy + amount, 0)
	changed.emit()
	pass

# Takes damage off Life.
func wound(amount: int) -> void:
	life = maxi(life - amount, 0)
	changed.emit()
	pass

# Gains or loses stacks of an element, remembering whose Blood it is.
func add_stacks(key: StringName, amount: int, from: Entity = null) -> void:
	var left: int = maxi(stack(key) + amount, 0)
	if left > 0:
		stacks[key] = left
	else:
		stacks.erase(key)
	if key == &"blood" and amount > 0 and from != null:
		blood_from = from
	changed.emit()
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

# Counts every worn condition down a turn and drops what ran out.
func tick_conditions() -> void:
	for one: Condition in _worn.keys():
		if _worn[one] <= 0:
			continue
		_worn[one] -= 1
		if _worn[one] <= 0:
			_worn.erase(one)
	changed.emit()
	pass

# Drops the conditions that only last while untouched.
func clear_unhurt_states() -> void:
	for one: Condition in _worn.keys():
		if one.keep == Condition.Keep.UNHURT:
			_worn.erase(one)
	changed.emit()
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

# What the live rules add to one attribute.
func _boost(kind: Attributes.Kind) -> int:
	var total: int = 0
	for one: Rule in rules():
		if one.boost != null:
			total += one.boost.value(kind)
	return total

