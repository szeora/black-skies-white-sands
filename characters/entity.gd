class_name Entity
extends Node3D

# One combatant for one battle, built from a Character or a Nightmare: its pools as they stand,
# the element stacks and Conditions it carries, the Defiance it holds ready, its poise, and every
# visual — the body, the ring under it, the plate over it and the line to whoever it means to
# strike next. Nothing here changes during a fight except through the runner.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal pointed(unit: Entity)
signal picked(unit: Entity)

# -------------------------------------------------------------------------------------------------

enum Team { ALLY, FOE }
enum Glow { NONE, LIT, HOVER }

# -------------------------------------------------------------------------------------------------

const FLASH_TIME: float = 0.25
const SINK_TIME: float = 0.5
const POP_TIME: float = 0.75
const POP_RISE: float = 48.0
const POP_SIZE: int = 32
const POP_WIDE: float = 320.0
const HEIGHT: float = 1.8
const GIRTH: float = 0.4
const PLATE_GAP: float = 12.0
const TURN_TIME: float = 0.3
const PICK_MARGIN: float = 6.0
const AIM_LIFT: float = 0.06
const AIM_WIDE: float = 0.12

const HURT_TINT: Color = Color(1.0, 0.4, 0.4)
const POP_TINT: Color = Color(1.0, 0.85, 0.4)
const CRIT_TINT: Color = Color(1.0, 0.55, 0.2)
const FELL_TINT: Color = Color(1.0, 0.35, 0.3)
const HEAL_TINT: Color = Color(0.5, 1.0, 0.6)
const LAID_ALPHA: float = 0.45
const CHIP_TEXT: int = 12
const GROUPS: Array[String] = ["Action", "Spell", "Defiance", "Item"]
const ITEM_GROUP: int = 3
const FALLBACK_TACTICS: Tactics = preload("res://battle/tactics/brute.tres")
const FRACTURED_PATH: String = "res://characters/conditions/fractured.tres"

const ACT_TINT: Color = Color(1.0, 1.0, 1.0, 0.9)
const THREAT_TINT: Color = Color(1.0, 0.32, 0.28, 0.8)
const LIT_TINT: Color = Color(1.0, 0.84, 0.40, 0.55)
const HOVER_TINT: Color = Color(1.0, 0.84, 0.40, 1.0)
const HARM_TEXT_TINT: Color = Color(1.0, 0.72, 0.66)
const AID_TEXT_TINT: Color = Color(0.75, 0.85, 1.0)
const NAME_TINT: Color = Color(1.0, 1.0, 1.0)
const NAME_LIT_TINT: Color = Color(1.0, 0.92, 0.7)
const NAME_HOVER_TINT: Color = Palette.GOLD

# -------------------------------------------------------------------------------------------------

@export var team: Team = Team.ALLY

var character: Character = null
var nightmare: Nightmare = null
var battle: Battle = null
var rank: int = 0

# -------------------------------------------------------------------------------------------------

@onready var body: Avatar = %Body
@onready var ring: MeshInstance3D = %Ring
@onready var aim_line: MeshInstance3D = %Aim
@onready var plate: VBoxContainer = %Plate
@onready var called: Label = %Called
@onready var health: ProgressBar = %Health
@onready var tally: Label = %Tally
@onready var omen: Label = %Omen
@onready var intent: Label = %Intent
@onready var chips: HBoxContainer = %Chips

var life: int = 0
var energy: int = 0
var power: int = 0
var essence: int = 0
var initiative: int = 0
var poise: int = 0
var declared: Intent = null
var threatened: bool = false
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
var _stride: Tween = null
var _turning: Tween = null
var _glow: Glow = Glow.NONE
var _acting: bool = false
var _halo: StandardMaterial3D = null
var _aimed_at: Entity = null

static var _fractured: Condition = null

# =================================================================================================
# METHODS
# =================================================================================================

# The Condition a Nightmare wears when its poise is gone, loaded on first use.
static func fractured_mark() -> Condition:
	if _fractured == null:
		_fractured = load(FRACTURED_PATH) as Condition
	return _fractured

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
	life = maxi(character.life(), 1) if character != null else whole.life
	power = character.power() if character != null else whole.power
	essence = character.essence() if character != null else whole.essence
	energy = whole.energy
	initiative = whole.initiative
	poise = poise_most()
	rotation.y = -PI * 0.5 if team == Team.ALLY else PI * 0.5
	body.scale = Vector3.ONE * stature()
	ring.scale = Vector3(stature(), 0.1, stature())
	plate.visible = team == Team.FOE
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
func glow() -> Glow:
	return _glow

# Whether a screen point falls on this body.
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

# Walks the body to a point over a time, or puts it there at once when the time is zero, keeping
# its feet on whatever ground lies under it on the way.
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

# The cheapest strike this unit has, costing a single Energy, which is what an ambush uses.
func quick_strike() -> Action:
	var best: Action = null
	for one: Action in _deeds:
		if one.kind != Action.Kind.ACTION or one.cost != 1 or not one.hostile() \
				or one.power() <= 0:
			continue
		if best == null or (one is Ability and (one as Ability).basic):
			best = one
	return best

# Plays the body's animation for a deed and returns how long it runs.
func play_action(deed: Action) -> float:
	if deed == null or not alive():
		return 0.0
	return body.play_mood(Entity.mood_of(deed))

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

# Lights or unlights the ring under this body and the name on its plate.
func set_highlight(shine: Glow) -> void:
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
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_theme_font_size_override(&"font_size", POP_SIZE)
	note.add_theme_constant_override(&"outline_size", 6)
	note.add_theme_color_override(&"font_color", Color.WHITE)
	note.add_theme_color_override(&"font_outline_color", Color.BLACK)
	note.size = Vector2(POP_WIDE, float(POP_SIZE) * 1.5)
	note.position = _head() - Vector2(POP_WIDE * 0.5, note.size.y + PLATE_GAP)
	add_child(note)
	var rise: Tween = create_tween()
	rise.set_parallel(true)
	rise.tween_property(note, "position:y", note.position.y - POP_RISE, POP_TIME)
	rise.tween_property(note, "modulate:a", 0.0, POP_TIME)
	rise.chain().tween_callback(note.queue_free)
	pass

# The fall of a Nightmare or an enemy Character: a flash, a DOWN, and the body fading away.
func sink() -> void:
	flash(FELL_TINT)
	show_popup("DOWN", FELL_TINT)
	_lay_down_marks()
	var fall: Tween = create_tween()
	fall.tween_interval(FLASH_TIME)
	fall.tween_method(body.set_alpha, 1.0, 0.0, SINK_TIME)
	fall.tween_callback(hide)
	pass

# The fall of a companion: a flash, an UNCONSCIOUS, and the body toppling but staying.
func collapse() -> void:
	flash(FELL_TINT)
	show_popup("UNCONSCIOUS", FELL_TINT)
	_lay_down_marks()
	_worn.clear()
	stacks.clear()
	var fall: Tween = create_tween()
	fall.tween_interval(FLASH_TIME)
	fall.tween_callback(body.topple.bind(SINK_TIME))
	fall.tween_method(body.set_alpha, 1.0, LAID_ALPHA, SINK_TIME)
	_dress()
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
	_dress()
	pass

# Fills Energy back up at the top of a turn: its whole, what it kept over, and what Air gives and
# Earth takes.
func renew() -> void:
	energy = maxi(vitals().energy + int(notes.get(&"kept", 0)) + stack(&"air") - stack(&"earth"),
			0)
	notes.erase(&"kept")
	_dress()
	pass

# Empties Energy, for whatever ends a turn early.
func drain() -> void:
	energy = 0
	_dress()
	pass

# Readies a Defiance to be enacted against an enemy's move.
func hold(deed: Action) -> void:
	held = deed
	_dress()
	pass

# Lets a held Defiance go, enacted or lapsed.
func release_hold() -> void:
	held = null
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
	_dress()
	pass

# Takes damage off Life.
func wound(amount: int) -> void:
	life = maxi(life - amount, 0)
	_dress()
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
	_dress()
	pass

# Marks this unit as the target of a foe's declared intent, or clears the mark.
func set_threat(on: bool) -> void:
	if on == threatened:
		return
	threatened = on
	_ring()
	pass

# Shows what this unit means to do on its next turn over its plate, warm when it means harm, and
# as a line on the ground to whoever it names.
func intend(text: String, mark: Entity = null, harmful: bool = false) -> void:
	intent.text = text
	intent.visible = not text.is_empty() and plate.visible
	intent.add_theme_color_override(&"font_color", HARM_TEXT_TINT if harmful else AID_TEXT_TINT)
	_aimed_at = mark
	_draw_aim()
	pass

# Clears the turn's notes, so what depends on this turn starts afresh.
func begin_turn() -> void:
	notes.erase(&"attacked")
	notes.erase(&"downed")
	notes.erase(&"acted")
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

# Drops the conditions that only last while untouched.
func clear_unhurt_states() -> void:
	for one: Condition in _worn.keys():
		if one.keep == Condition.Keep.UNHURT:
			_worn.erase(one)
	_dress()
	pass

# A small glad gesture, for a victory.
func cheer() -> void:
	body.react(&"glad")
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the ring and line materials, puts a Character's model on the body, wires the plate as a
# target picker, and paints it.
func _ready() -> void:
	if character != null:
		body.wear(Avatar.model_for(character))
	body.set_tint(tint())
	_halo = StandardMaterial3D.new()
	_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = _halo
	var streak: StandardMaterial3D = StandardMaterial3D.new()
	streak.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	streak.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	streak.albedo_color = THREAT_TINT
	aim_line.material_override = streak
	aim_line.top_level = true
	plate.mouse_entered.connect(func() -> void: pointed.emit(self))
	plate.gui_input.connect(_on_plate_input)
	_ring()
	pass

# Keeps the plate, the forecast and the intent over the body's head, and hides them off-camera.
func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var shown: bool = camera != null and visible and not camera.is_position_behind(global_position)
	var mine: bool = team == Team.FOE and alive()
	plate.visible = shown and mine
	chips.visible = chips.get_child_count() > 0
	omen.visible = omen.visible and shown
	intent.visible = shown and mine and not intent.text.is_empty()
	if not shown:
		return
	var at: Vector2 = _head(camera)
	plate.size.y = 0.0
	plate.position = at - Vector2(plate.size.x * 0.5, plate.size.y + PLATE_GAP)
	omen.position = Vector2(at.x - omen.size.x * 0.5, plate.position.y - omen.size.y)
	var roof: float = omen.position.y if omen.visible else plate.position.y
	intent.size.y = 0.0
	intent.position = Vector2(at.x - intent.size.x * 0.5, roof - intent.size.y)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# A click on the plate picks this unit as the target.
func _on_plate_input(event: InputEvent) -> void:
	var press: InputEventMouseButton = event as InputEventMouseButton
	if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
		picked.emit(self)
	pass

# What the live rules add to one attribute.
func _boost(kind: Attributes.Kind) -> int:
	var total: int = 0
	for one: Rule in rules():
		if one.boost != null:
			total += one.boost.value(kind)
	return total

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
	_draw_aim()
	pass

# Tilts the ring under the body to lie on the ground it stands on, in the body's own frame.
func _settle_ring() -> void:
	if ring == null or not is_inside_tree():
		return
	var facing: Vector3 = GroundRay.normal_below(get_world_3d(), global_position)
	var local: Vector3 = (global_basis.inverse() * facing).normalized()
	ring.basis = Basis(Quaternion(Vector3.UP, local)) \
			* Basis.from_scale(Vector3(stature(), 0.1, stature()))
	_draw_aim()
	pass

# Lays the line from this body to whoever its intent names along the ground, or hides it.
func _draw_aim() -> void:
	if aim_line == null or not is_inside_tree():
		return
	var mark: Entity = _aimed_at
	aim_line.visible = mark != null and is_instance_valid(mark) and mark.alive() and alive()
	if not aim_line.visible:
		return
	var from: Vector3 = global_position + Vector3.UP * AIM_LIFT
	var to: Vector3 = mark.global_position + Vector3.UP * AIM_LIFT
	var span: float = from.distance_to(to)
	if span < 0.1:
		aim_line.visible = false
		return
	var basis_at: Basis = Basis.looking_at(to - from, Vector3.UP)
	aim_line.global_transform = Transform3D(basis_at.scaled(Vector3(AIM_WIDE, 1.0, span)),
			(from + to) * 0.5)
	pass

# Hides everything that marks a unit on the field, once it has fallen.
func _lay_down_marks() -> void:
	unforecast()
	set_highlight(Glow.NONE)
	act(false)
	intend("")
	pass

# Paints the ring under the body by what it is: hovered, lit, acting, a foe's declared target,
# or off; and the name on its plate with it.
func _ring() -> void:
	if _halo == null:
		return
	ring.visible = _acting or threatened or _glow != Glow.NONE
	if _glow == Glow.HOVER:
		_halo.albedo_color = HOVER_TINT
	elif _glow == Glow.LIT:
		_halo.albedo_color = LIT_TINT
	elif _acting:
		_halo.albedo_color = ACT_TINT
	else:
		_halo.albedo_color = THREAT_TINT
	var shade: Color = NAME_HOVER_TINT if _glow == Glow.HOVER else (NAME_LIT_TINT
			if _glow == Glow.LIT else NAME_TINT)
	called.add_theme_color_override(&"font_color", shade)
	pass

# Repaints the plate: the name, the Life line, and one chip per element, Condition and held
# Defiance.
func _dress() -> void:
	if body == null:
		return
	body.set_tint(tint())
	called.text = title()
	health.max_value = maxi(vitals().life, 1)
	health.value = life
	tally.text = "%d / %d" % [life, vitals().life]
	Widgets.clear(chips)
	if not alive():
		return
	for key: StringName in stacks:
		var kind: Element = Element.of(key)
		chips.add_child(Entity.chip("%s %d" % [kind.display_name, stacks[key]], kind.tint,
				kind.blurb))
	for one: Condition in _worn:
		chips.add_child(Entity.chip(one.display_name, one.tint, one.blurb))
	if held != null:
		chips.add_child(Entity.chip("Defiant", Palette.GOLD, "Holds %s ready" % held.display_name))
	pass

# One small labelled chip in a colour, with its meaning on hover: an element's stacks, a
# Condition, or a Defiance held ready.
static func chip(text: String, shade: Color, meaning: String) -> PanelContainer:
	var made: PanelContainer = PanelContainer.new()
	var skin: StyleBoxFlat = StyleBoxFlat.new()
	skin.bg_color = shade.darkened(0.35)
	skin.set_corner_radius_all(3)
	skin.set_content_margin_all(2.0)
	made.add_theme_stylebox_override(&"panel", skin)
	made.tooltip_text = meaning
	var tag: Label = Label.new()
	tag.text = text
	tag.add_theme_font_size_override(&"font_size", CHIP_TEXT)
	made.add_child(tag)
	return made
