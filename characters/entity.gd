class_name Entity
extends Node3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Team { ALLY, FOE }

# -------------------------------------------------------------------------------------------------

const FLASH_TIME: float = 0.25
const SINK_TIME: float = 0.5
const POP_TIME: float = 0.75
const POP_RISE: float = 48.0
const POP_SIZE: int = 32
const POP_WIDE: float = 160.0
const HEIGHT: float = 1.8
const GIRTH: float = 0.4
const PLATE_GAP: float = 8.0
const PLATE_STEP: float = 30.0
const TURN_TIME: float = 0.3
const PICK_MARGIN: float = 6.0

const HURT_TINT: Color = Color(1.0, 0.4, 0.4)
const POP_TINT: Color = Color(1.0, 0.85, 0.4)
const CRIT_TINT: Color = Color(1.0, 0.55, 0.2)
const FELL_TINT: Color = Color(1.0, 0.35, 0.3)
const LAID_ALPHA: float = 0.45
const CHIP_TEXT: int = 11
const CHIP_LETTERS: int = 3
const HEAL_TINT: Color = Color(0.5, 1.0, 0.6)
const FORTUNE: int = 5
const GROUPS: Array[String] = ["Move", "Attack", "Action", "Spell", "Item"]
const LUCK: StringName = &"fortune"
const FALLBACK_TACTICS: Tactics = preload("res://battle/tactics/brute.tres")
const POSITIONING: Rule = preload("res://characters/rules/positioning.tres")
const BROKEN: Condition = preload("res://characters/conditions/broken.tres")

const ACT_TINT: Color = Color(1.0, 1.0, 1.0, 0.9)
const THREAT_TINT: Color = Color(1.0, 0.32, 0.28, 0.8)
const HARM_TEXT_TINT: Color = Color(1.0, 0.72, 0.66)
const AID_TEXT_TINT: Color = Color(0.75, 0.85, 1.0)
const LIT_TINT: Color = Color(1.0, 0.84, 0.40, 0.55)
const HOVER_TINT: Color = Color(1.0, 0.84, 0.40, 1.0)

# -------------------------------------------------------------------------------------------------

@export var team: Team = Team.ALLY

var character: Character = null
var nightmare: Nightmare = null
var battle: Battle = null
var area: BattleArea = null
var rank: int = 0
var tier: int = 0

# -------------------------------------------------------------------------------------------------

@onready var body: Avatar = %Body
@onready var ring: MeshInstance3D = %Ring
@onready var plate: VBoxContainer = %Plate
@onready var bar: ProgressBar = %Health
@onready var called: Label = %Called
@onready var tally: Label = %Tally
@onready var omen: Label = %Omen
@onready var intent: Label = %Intent
@onready var chips: HBoxContainer = %Chips

var life: int = 0
var energy: int = 0
var power: int = 0
var essence: int = 0
var initiative: int = 0
var shell: int = 0
var poise: int = 0
var declared: Intent = null
var threatened: bool = false
var purse: int = 0
var down: bool = false
var notes: Dictionary[StringName, Variant] = {}
var echoes: Array[DelayedAction] = []

var _whole: Vitals = null
var _deeds: Array[Action] = []
var _passives: Array[Rule] = []
var _worn: Dictionary[Condition, int] = {}
var _fresh: Array[Condition] = []
var _stride: Tween = null
var _turning: Tween = null
var _glow: BattleArea.Highlight = BattleArea.Highlight.NONE
var _acting: bool = false
var _halo: StandardMaterial3D = null

# =================================================================================================
# METHODS
# =================================================================================================

# Rebuilds everything derived from the Character or Nightmare behind this body, and repaints it.
func rebuild() -> void:
	_whole = null
	var whole: Vitals = vitals()
	_whole = whole
	_deeds = character.deeds() if character != null else nightmare.actions
	_passives.clear()
	if character != null:
		for one: Passive in character.passives():
			_passives.append(one)
	purse = nightmare.currency if nightmare != null else 0
	life = maxi(character.life(), 1) if character != null else whole.life
	power = character.power() if character != null else whole.power
	essence = character.essence() if character != null else whole.essence
	energy = whole.energy
	initiative = whole.initiative
	poise = poise_most()
	rotation.y = -PI * 0.5 if team == Team.ALLY else PI * 0.5
	body.scale = Vector3.ONE * stature()
	ring.scale = Vector3(stature(), 0.1, stature())
	bar.visible = false
	called.visible = false
	_dress()
	pass

# Eases the body around to face a point, doing nothing if it already does.
func turn_to(point: Vector3, time: float = TURN_TIME) -> void:
	var stage: Node3D = get_parent_node_3d()
	var there: Vector3 = stage.to_local(point) if stage != null else point
	var here: Vector3 = stage.to_local(global_position) if stage != null else global_position
	var way: Vector3 = Vector3(there.x - here.x, 0.0, there.z - here.z)
	if way.length() < 0.01:
		return
	var step: float = angle_difference(rotation.y, atan2(-way.x, -way.z))
	if absf(step) < 0.01:
		return
	if _turning != null:
		_turning.kill()
	_turning = create_tween()
	_turning.tween_property(self, "rotation:y", rotation.y + step, time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_turning.tween_callback(_settle_ring)
	pass

# How this body is currently lit.
func glow() -> BattleArea.Highlight:
	return _glow

# Shows or hides the name and Life bar over the body.
func peek(on: bool) -> void:
	bar.visible = on
	called.visible = on
	pass

# Whether a screen point falls on this body, for picking by mouse.
func covers(point: Vector2) -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or not visible or camera.is_position_behind(global_position):
		return false
	var feet: Vector2 = camera.unproject_position(global_position)
	var head: Vector2 = camera.unproject_position(global_position + Vector3.UP * height())
	var side: Vector2 = camera.unproject_position(global_position
			+ camera.global_basis.x * GIRTH * stature())
	var half: float = absf(side.x - feet.x) + PICK_MARGIN
	var top: float = minf(head.y, feet.y) - PICK_MARGIN
	var bottom: float = maxf(head.y, feet.y) + PICK_MARGIN
	return point.x > feet.x - half and point.x < feet.x + half \
			and point.y > top and point.y < bottom

# Walks the body to a point over a time, or puts it there at once when the time is zero. On the
# way it keeps its feet on whatever ground lies under it, so it walks over a dune, not through it.
func stand_at(point: Vector3, time: float) -> void:
	if _stride != null:
		_stride.kill()
	if time <= 0.0:
		global_position = point
		_settle_ring()
		return
	turn_to(point, minf(time, TURN_TIME))
	_stride = create_tween()
	_stride.tween_method(_stride_step.bind(global_position, point), 0.0, 1.0, time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_stride.tween_callback(_settle_ring)
	pass

# -------------------------------------------------------------------------------------------------

# The name this reads as.
func title() -> String:
	return character.display_name if character != null else nightmare.display_name

# The portrait to show, from whichever of Character or Nightmare is behind it.
func portrait_image() -> Texture2D:
	return character.portrait_image() if character != null else nightmare.portrait

# The colour this body is painted.
func tint() -> Color:
	return character.tint() if character != null else nightmare.tint

# Which rank this belongs in when the sides deploy.
func row() -> BattleArea.Row:
	return character.vocation.row if character != null else nightmare.row

# The full pools, cached since rebuild() so the AI's inner loop does not re-derive them.
func vitals() -> Vitals:
	if _whole != null:
		return _whole
	return Stats.derive(character) if character != null else Stats.of_nightmare(nightmare)

# Guard after every rule's flat additions and multipliers.
func guard() -> int:
	var total: float = float(vitals().guard)
	var factor: float = 1.0
	for one: Rule in rules():
		total += float(one.guard)
		factor *= one.guard_scale
	return maxi(roundi(total * factor), 0)

# A skill rating, including whatever the live rules boost its attribute by.
func skill(kind: Skills.Kind) -> int:
	var mark: int = character.skill(kind) if character != null else nightmare.skill(kind)
	return mark + _boost(Skills.attribute_of(kind))

# The damage multiplier for an element: double if weak to it, half if it resists.
func affinity(kind: StringName) -> float:
	if nightmare == null:
		return 1.0
	elif nightmare.weak_to.has(kind):
		return 2.0
	return 0.5 if nightmare.resists.has(kind) else 1.0

# Whether this Nightmare fills an area by itself.
func alone() -> bool:
	return nightmare != null and nightmare.alone

# How large this body stands, which only Nightmares vary.
func stature() -> float:
	return nightmare.stature if nightmare != null else 1.0

# The body's height in metres, by its stature.
func height() -> float:
	return HEIGHT * stature()

# Whether there is any Life left.
func alive() -> bool:
	return life > 0

# Whether two units are enemies, counting either one having turned coat.
func hostile(other: Entity) -> bool:
	return (team != other.team) != (turncoat() != other.turncoat())

# Every rule live right now: the passives that apply, the conditions worn, and Positioning,
# which every unit fights under.
func rules() -> Array[Rule]:
	var found: Array[Rule] = []
	for one: Rule in _passives:
		if one.applies(self):
			found.append(one)
	for one: Condition in _worn:
		if one.applies(self):
			found.append(one)
	found.append(POSITIONING)
	return found

# How much harder every blow lands on this unit, from what it wears (Broken, for one).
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

# How much poise this unit has whole: a Nightmare's own, and none for anyone else.
func poise_most() -> int:
	return nightmare.poise if nightmare != null else 0

# Advantage, disadvantage or neither on a skill, with both cancelling out.
func edge(kind: Skills.Kind) -> SkillCheck.Edge:
	var up: bool = false
	var low: bool = false
	var calm: bool = false
	for one: Rule in rules():
		var lean: int = one.edge_for(self, kind)
		up = up or lean > 0
		low = low or lean < 0
		calm = calm or one.calm
	if calm and Skills.attribute_of(kind) == Attributes.Kind.PSYCHE:
		low = false
	if up == low:
		return SkillCheck.Edge.NONE
	return SkillCheck.Edge.ADVANTAGE if up else SkillCheck.Edge.DISADVANTAGE

# The extra critical chance every rule leaves this unit open to.
func exposed() -> float:
	var total: float = 0.0
	for one: Rule in rules():
		total += one.exposed
	return total

# The extra damage every rule lets through.
func vulnerable() -> int:
	var total: int = 0
	for one: Rule in rules():
		total += one.vulnerable
	return total

# What the live rules take off a deed's price.
func discount(deed: Action) -> int:
	var total: int = 0
	for one: Rule in rules():
		total += one.discount_for(self, deed)
	return total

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

# A deed's reach as this unit uses it, which a rule may stretch to ranged.
func reach_of(deed: Action) -> Action.Reach:
	if deed is Attack and _any(func(one: Rule) -> bool: return one.reach_all):
		return Action.Reach.RANGED
	return deed.reach

# Whether a rule guarantees this unit's criticals on an offensive deed.
func sure_crit(deed: Action) -> bool:
	return deed is OffensiveAction and _any(func(one: Rule) -> bool: return one.sure_crit)

# Whether a rule bats this deed aside.
func deflects(deed: Action) -> bool:
	for one: Rule in rules():
		if one.deflects(self, deed):
			return true
	return false

# The condition that would let this unit slip a single-target blow, or null.
func dodger(deed: Action) -> Condition:
	if not deed is OffensiveAction or (deed as OffensiveAction).whole_area:
		return null
	for one: Condition in _worn:
		if one.dodge:
			return one
	return null

# The bonus a stocked fortune charge adds to every roll.
func luck() -> int:
	return FORTUNE if charges(LUCK) > 0 else 0

# How many of a named charge this unit is holding.
func charges(note: StringName) -> int:
	return int(notes.get(note, 0))

# One attribute score, including whatever the live rules boost it by.
func score(kind: Attributes.Kind) -> int:
	if character != null:
		return character.attributes().value(kind) + _boost(kind)
	return (nightmare.scores.value(kind) if nightmare.scores != null else 0) + _boost(kind)

# What the live rules add to the price of moving.
func stride_tax() -> int:
	var total: int = 0
	for one: Rule in rules():
		total += one.stride_tax
	return total

# Whether this unit is held in place, unless something makes it unimpeded.
func rooted() -> bool:
	return _any(func(one: Rule) -> bool: return one.rooted) \
			and not _any(func(one: Rule) -> bool: return one.unimpeded)

# Whether a rule stops this unit using its own weapon, unless something arms it.
func impaired(deed: Action) -> bool:
	if deed != primary() or _any(func(one: Rule) -> bool: return one.armed):
		return false
	return _any(func(one: Rule) -> bool: return one.impaired)

# This unit's own damaging weapon, which is what free strikes use.
func primary() -> Action:
	for one: Action in _deeds:
		if one is OffensiveAction and (one as OffensiveAction).harm > 0:
			return one
	return null

# Whether a condition has knocked this unit off its mount.
func unhorsed() -> bool:
	for one: Condition in _worn:
		if one.unhorses:
			return true
	return false

# Whether a passive puts this unit on a mount.
func mounted() -> bool:
	for one: Rule in _passives:
		if one.mounted:
			return true
	return false

# Every option offered before a deed is aimed: the deed's own, plus whatever the rules add.
func options(deed: Action) -> Array[StringName]:
	var found: Array[StringName] = deed.choices(self)
	for one: Rule in rules():
		for key: StringName in one.options(self, deed):
			if not found.has(key):
				found.append(key)
	return found

# Whether any live rule lets this unit move without paying.
func stride_free() -> bool:
	for one: Rule in rules():
		if one.strides_free(self):
			return true
	return false

# Whether this unit is forcing foes to come for it.
func taunting() -> bool:
	return _any(func(one: Rule) -> bool: return one.taunt)

# Whether this unit cannot be shoved.
func steadfast() -> bool:
	return _any(func(one: Rule) -> bool: return one.steadfast)

# Whether this unit takes no banes at all.
func immune() -> bool:
	return _any(func(one: Rule) -> bool: return one.immune)

# Whether a condition cannot land: an authored immunity, blanket immunity, or a hallowed rule.
func shields(condition: Condition) -> bool:
	if nightmare != null and nightmare.immunities.has(condition):
		return true
	elif not condition.bane:
		return false
	elif immune():
		return true
	return not condition.curse and _any(func(one: Rule) -> bool: return one.hallowed)

# Whether damage can never take this unit's last point of Life.
func undying() -> bool:
	return _any(func(one: Rule) -> bool: return one.undying)

# Whether this unit can see what the enemy intends.
func foresight() -> bool:
	return _any(func(one: Rule) -> bool: return one.foresight)

# Whether some rule would keep this unit standing at one Life.
func can_spare() -> bool:
	for one: Rule in rules():
		if one.can_spare(self):
			return true
	return false

# Whether a worn condition is hiding this unit.
func hidden() -> bool:
	for one: Condition in _worn:
		if one.hidden:
			return true
	return false

# Whether a worn condition has turned this unit against its own side.
func turncoat() -> bool:
	for one: Condition in _worn:
		if one.turncoat:
			return true
	return false

# Whether a worn condition costs this unit its turn.
func skips() -> bool:
	for one: Condition in _worn:
		if one.skips:
			return true
	return false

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

# The worn conditions that lapse the moment this unit acts.
func fleeting() -> Array[Condition]:
	var found: Array[Condition] = []
	for one: Condition in _worn:
		if one.fleeting:
			found.append(one)
	return found

# Whether a condition landed this turn, so it does not expire before it has been felt.
func is_new_condition(condition: Condition) -> bool:
	return _fresh.has(condition)

# What the worn conditions cost at the top of the turn: burn, strain and sap.
func upkeep() -> Outcome:
	var made: Outcome = Outcome.natural()
	for one: Condition in _worn:
		if one.burn > 0:
			made.flows.append(PoolChange.drain(self, Vitals.Pool.LIFE, one.burn))
		if one.strain > 0:
			made.flows.append(PoolChange.drain(self, Vitals.Pool.ESSENCE, one.strain))
		if one.sap > 0:
			made.flows.append(PoolChange.drain(self, Vitals.Pool.ENERGY, one.sap))
	return made

# Everything this unit can do.
func deeds() -> Array[Action]:
	return _deeds

# The same deeds, ordered into the five command groups.
func menu() -> Array[Action]:
	var found: Array[Action] = []
	for group: int in range(GROUPS.size()):
		for one: Action in _deeds:
			if Entity.group_of(one) == group:
				found.append(one)
	return found

# Which command group a deed belongs in.
static func group_of(deed: Action) -> int:
	if deed is Move:
		return 0
	elif deed is Attack:
		return 1
	elif deed is Use or deed is Throw:
		return 4
	return 3 if deed.spell else 2

# Plays the body's animation for a deed and returns how long it runs.
func play_action(deed: Action) -> float:
	if deed == null or not alive():
		return 0.0
	return body.play_mood(Entity.mood_of(deed))

# Which animation a deed calls for.
static func mood_of(deed: Action) -> StringName:
	if deed is Move:
		return &"stride"
	elif deed is Attack:
		return &"strike"
	return &"cast" if deed.spell else &"deed"

# The brain behind this unit, falling back to the brute when none is authored.
func tactics() -> Tactics:
	var mind: Tactics = character.tactics if character != null else nightmare.tactics
	return mind if mind != null else FALLBACK_TACTICS

# -------------------------------------------------------------------------------------------------

# Lights or unlights the ring under this body.
func set_highlight(shine: BattleArea.Highlight) -> void:
	if shine == _glow:
		return
	_glow = shine
	_ring()
	pass

# Marks this unit as the one acting, which shows a white ring.
func act(on: bool) -> void:
	_acting = on
	_ring()
	pass

# Shows the damage a pending action would do over this body, or KO if it would land it.
func forecast(amount: int, lethal: bool) -> void:
	omen.text = "KO" if lethal else "-%d" % amount
	omen.show()
	pass

# Clears the forecast.
func unforecast() -> void:
	omen.hide()
	pass

# Blinks the body a colour.
func flash(shade: Color) -> void:
	body.flash(shade)
	pass

# Floats a word or a number up off the body and fades it out.
func show_popup(text: String, shade: Color) -> void:
	var note: Label = Label.new()
	note.text = text
	note.modulate = shade
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override(&"font_size", POP_SIZE)
	note.add_theme_constant_override(&"outline_size", 6)
	note.add_theme_color_override(&"font_outline_color", Color.BLACK)
	note.size = Vector2(POP_WIDE, float(POP_SIZE) * 1.5)
	note.position = _head() - Vector2(POP_WIDE * 0.5, note.size.y + plate.size.y + PLATE_GAP)
	add_child(note)
	var rise: Tween = create_tween()
	rise.set_parallel(true)
	rise.tween_property(note, "position:y", note.position.y - POP_RISE, POP_TIME)
	rise.tween_property(note, "modulate:a", 0.0, POP_TIME)
	rise.chain().tween_callback(note.queue_free)
	pass

# The fall of a Nightmare: a flash, a DOWN, and the body fading away.
func sink() -> void:
	flash(FELL_TINT)
	show_popup("DOWN", FELL_TINT)
	unforecast()
	set_highlight(BattleArea.Highlight.NONE)
	act(false)
	var fall: Tween = create_tween()
	fall.tween_interval(FLASH_TIME)
	fall.tween_method(body.set_alpha, 1.0, 0.0, SINK_TIME)
	fall.tween_callback(hide)
	pass

# The fall of a companion: a flash, an UNCONSCIOUS, and the body toppling but staying.
func collapse() -> void:
	flash(FELL_TINT)
	show_popup("UNCONSCIOUS", FELL_TINT)
	unforecast()
	set_highlight(BattleArea.Highlight.NONE)
	act(false)
	_worn.clear()
	var fall: Tween = create_tween()
	fall.tween_interval(FLASH_TIME)
	fall.tween_callback(body.topple.bind(SINK_TIME))
	fall.tween_method(body.set_alpha, 1.0, LAID_ALPHA, SINK_TIME)
	_dress()
	pass

# -------------------------------------------------------------------------------------------------

# Takes a cost out of Power for a spell, or Energy for anything else.
func spend(amount: int, spell: bool) -> void:
	if spell:
		power = maxi(power - amount, 0)
	else:
		energy = maxi(energy - amount, 0)
	_dress()
	pass

# Fills Energy back up at the top of a turn, with whatever was kept over from the last.
func renew() -> void:
	energy = vitals().energy + int(notes.get(&"kept", 0))
	notes.erase(&"kept")
	_dress()
	pass

# Empties Energy, for whatever ends a turn early.
func drain() -> void:
	energy = 0
	_dress()
	pass

# Puts a condition on, refusing it outright if this unit is shielded from it.
func adorn(condition: Condition, turns: int) -> void:
	if shields(condition):
		show_popup("IMMUNE", POP_TINT)
		return
	var gaining: bool = not _worn.has(condition)
	if condition.lasting() or turns <= 0:
		_worn[condition] = 0
	elif _worn.get(condition, 1) > 0:
		_worn[condition] = maxi(_worn.get(condition, 0), turns)
	if gaining:
		_fresh.append(condition)
		condition.gained(self)
	_dress()
	pass

# Takes a condition off.
func lift(condition: Condition) -> void:
	_worn.erase(condition)
	_dress()
	pass

# Moves one pool by an amount, clamped, and never below one on an undying unit.
func flow(pool: Vitals.Pool, amount: int) -> void:
	var whole: Vitals = vitals()
	match pool:
		Vitals.Pool.LIFE:
			life = clampi(life + amount, 1 if undying() and amount < 0 and life > 0 else 0,
					whole.life)
		Vitals.Pool.POWER:
			power = clampi(power + amount, 0, whole.power)
		Vitals.Pool.ESSENCE:
			essence = clampi(essence + amount, 0, whole.essence)
		Vitals.Pool.ENERGY:
			energy = clampi(energy + amount, 0, whole.energy)
	_dress()
	pass

# Takes damage through the shell first, then Life.
func wound(amount: int) -> void:
	var soaked: int = mini(shell, amount)
	shell -= soaked
	life = maxi(life - (amount - soaked), 1 if undying() else 0)
	_dress()
	pass

# Spends a rule's one refusal to fall and holds this unit at one Life.
func survive_at_one() -> void:
	for one: Rule in rules():
		if one.can_spare(self):
			one.spare(self)
			life = 1
			show_popup("HOLDS ON", POP_TINT)
			_dress()
			return
	pass

# Spends one fortune charge, after a roll.
func spend_luck() -> void:
	spend_charge(LUCK)
	pass

# Spends one named charge, dropping the condition that carried it when the last goes.
func spend_charge(note: StringName) -> void:
	if charges(note) <= 0:
		return
	notes[note] = charges(note) - 1
	if charges(note) > 0:
		return
	for one: Condition in _worn.keys():
		if one.charge == note:
			_worn.erase(one)
	_dress()
	pass

# Marks this unit as the target of a foe's declared intent, or clears the mark.
func set_threat(on: bool) -> void:
	if on == threatened:
		return
	threatened = on
	_ring()
	pass

# Shows what this unit means to do on its next turn, warm when it means harm.
func intend(text: String, harmful: bool = false) -> void:
	intent.text = text
	intent.visible = not text.is_empty()
	intent.add_theme_color_override(&"font_color", HARM_TEXT_TINT if harmful else AID_TEXT_TINT)
	pass

# Clears the turn's notes, so conditions kept by attacking or killing start unearned.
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
	_dress()
	pass

# Drops the conditions whose upkeep was not met this turn, sparing the ones just gained.
func expire_states() -> void:
	for one: Condition in _worn.keys():
		if _fresh.has(one):
			continue
		var lapsed: bool = false
		match one.keep:
			Condition.Keep.ATTACKING:
				lapsed = not notes.has(&"attacked")
			Condition.Keep.KILLING:
				lapsed = not notes.has(&"downed")
		if lapsed:
			_worn.erase(one)
	_dress()
	pass

# A small glad gesture, for a victory.
func cheer() -> void:
	body.react(&"glad")
	pass

# Drops the conditions that only last while untouched.
func clear_unhurt_states() -> void:
	for one: Condition in _worn.keys():
		if one.keep == Condition.Keep.UNHURT:
			_worn.erase(one)
	_dress()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the ring material, puts a Character's model on the body, and paints it.
func _ready() -> void:
	if character != null:
		body.wear(Avatar.model_for(character))
	body.set_tint(tint())
	_halo = StandardMaterial3D.new()
	_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = _halo
	_ring()
	pass

# Keeps the name plate, forecast and intent over the body's head, each stacked on whatever of
# the one below is showing, and hides them off-camera.
func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var shown: bool = camera != null and visible and not camera.is_position_behind(global_position)
	plate.visible = shown
	omen.visible = omen.visible and shown
	intent.visible = intent.visible and shown
	if not shown:
		return
	var at: Vector2 = _head(camera)
	plate.position = at - Vector2(plate.size.x * 0.5,
			plate.size.y + PLATE_GAP + PLATE_STEP * float(tier))
	var top: float = plate.position.y + plate.size.y - plate.get_combined_minimum_size().y
	omen.position = Vector2(at.x - omen.size.x * 0.5, top - omen.size.y)
	var roof: float = omen.position.y if omen.visible else top
	intent.position = Vector2(at.x - intent.size.x * 0.5, roof - intent.size.y)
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

# Whether any live rule satisfies a test.
func _any(test: Callable) -> bool:
	for one: Rule in rules():
		if test.call(one):
			return true
	return false

# Where the top of this body sits on screen. Callers already holding the camera pass it, since
# _process asks for it once a frame per body and looking it up again there is wasted.
func _head(camera: Camera3D = null) -> Vector2:
	var seat: Camera3D = camera if camera != null else get_viewport().get_camera_3d()
	if seat == null:
		return Vector2.ZERO
	return seat.unproject_position(global_position + Vector3.UP * height())

# One step of a walk: along the straight line between two points, and up or down with the ground
# under it.
func _stride_step(share: float, from: Vector3, to: Vector3) -> void:
	global_position = GroundRay.point_below(get_world_3d(), from.lerp(to, share))
	pass

# Tilts the ring under the body to lie on the ground it stands on, in the body's own frame, so it
# sits flush on a dune's flank instead of cutting into it.
func _settle_ring() -> void:
	if ring == null or not is_inside_tree():
		return
	var facing: Vector3 = GroundRay.normal_below(get_world_3d(), global_position)
	var local: Vector3 = (global_basis.inverse() * facing).normalized()
	ring.basis = Basis(Quaternion(Vector3.UP, local)) \
			* Basis.from_scale(Vector3(stature(), 0.1, stature()))
	pass

# Paints the ring under the body by what it is: hovered, lit, acting, a foe's declared target,
# or off.
func _ring() -> void:
	if _halo == null:
		return
	ring.visible = _acting or threatened or _glow != BattleArea.Highlight.NONE
	if _glow == BattleArea.Highlight.HOVER:
		_halo.albedo_color = HOVER_TINT
	elif _glow == BattleArea.Highlight.LIT:
		_halo.albedo_color = LIT_TINT
	elif _acting:
		_halo.albedo_color = ACT_TINT
	else:
		_halo.albedo_color = THREAT_TINT
	pass

# Repaints the plate: Life bar, tally, name, and one chip per worn condition.
func _dress() -> void:
	body.set_tint(tint())
	bar.max_value = maxi(vitals().life, 1)
	bar.value = life
	tally.text = "%d / %d" % [life, vitals().life]
	called.text = title()
	Widgets.clear(chips)
	if alive():
		for one: Condition in _worn:
			chips.add_child(_chip(one))
	pass

# One little condition chip, tinted and named, with the full text on hover.
func _chip(one: Condition) -> PanelContainer:
	var chip: PanelContainer = PanelContainer.new()
	var skin: StyleBoxFlat = StyleBoxFlat.new()
	skin.bg_color = one.tint.darkened(0.35)
	skin.set_corner_radius_all(3)
	skin.set_content_margin_all(2.0)
	chip.add_theme_stylebox_override(&"panel", skin)
	chip.tooltip_text = "%s: %s" % [one.display_name, one.blurb]
	var tag: Label = Label.new()
	tag.text = one.display_name.left(CHIP_LETTERS)
	tag.add_theme_font_size_override(&"font_size", CHIP_TEXT)
	chip.add_child(tag)
	return chip
