class_name SpellBody
extends Node3D

# A spell out in the world: the thing that was made, wherever it is. It runs the phases of its
# plan one after another (SpellPhase), each beginning where the last one left it, which is all
# that makes the order of a spell's steps matter; a phase moves it, opens its hit box, splits
# it, and says when it is over. It strikes through the game's own HitBox on the layer the foes
# are hurt on, so a spell's blow is taken like any other. What the plan's modifiers add is done
# here for every phase alike: a strike arcs on to the foes near the one struck (`SpellPlan.arcs`).
# After its last phase it is gone. The body knows nothing of Principia: only phases.
#
# Nor does it know what it looks like. It says what happens to it, and its Look draws it
# (SpellLook, wired in the scene): the form it takes (`take_form()`: a bolt, a wave, a field,
# by the key the phase names), what it shows once where it is (`display()`: a burst, a split),
# a blow landed (`landed`), a strike arcing on (`arced`); `girth` is how large its form is,
# and `form` the key of the one it has.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal ended(body: SpellBody)
signal formed(key: StringName, size: float)
signal displayed(key: StringName, size: float, at: Vector3)
signal landed(at: Vector3)
signal arced(from: Vector3, to: Vector3)

# -------------------------------------------------------------------------------------------------

const GROUP: StringName = &"spells"
const SPEED: float = 20.0
const BOX: Vector3 = Vector3(0.8, 0.8, 0.8)
const HAND: Vector3 = Vector3(0.0, 1.2, -0.7)
const HIGH: float = 1.1
const GROUND_REACH: float = 3.0
const GROUND_GRIP: float = 10.0
const ROUND_HIGH: float = 2.5
const AGE_MOST: float = 20.0
const TWIN_APART: float = 0.5
const GIRTH_LEAST: float = 0.6

# -------------------------------------------------------------------------------------------------

var plan: SpellPlan = null
var caster: Walker = null
var target: Node3D = null
var way: Vector3 = Vector3.FORWARD
var speed: float = SPEED
var box: Vector3 = BOX
var girth: Vector3 = Vector3.ONE
var form: StringName = &""
var lesser: float = 1.0
var breaks: bool = false
var pierces: bool = false
var struck: Array[Node3D] = []
var phases: Array[SpellPhase] = []
var index: int = -1
var age: float = 0.0

@onready var hit_box: HitBox = %Hit
@onready var arc_box: HitBox = %Arc

# =================================================================================================
# METHODS
# =================================================================================================

# Sets the body off: a plan's phases from one of them on, cast by a walker at a foe (or at
# none), from a place and going a way, landing a share of the plan's damage.
func launch(of: SpellPlan, by: Walker, at: Node3D, from: Vector3, toward: Vector3,
		share: float = 1.0, first: int = 0) -> void:
	plan = of
	caster = by
	target = at
	lesser = share
	phases = of.fresh_phases(first)
	pierces = of.pierces
	global_position = from
	head(toward)
	girth = Vector3.ONE * lerpf(GIRTH_LEAST, 1.0, clampf(share, 0.0, 1.0))
	pass

# Where a spell cast by a walker comes to be: at its hand, in front of it.
static func hand_of(by: Walker) -> Vector3:
	return by.global_position + Basis.looking_at(by.heading) * HAND

# Turns the body to go a way; nothing for no way at all.
func head(toward: Vector3) -> void:
	if toward.length() < 0.01:
		return
	way = toward.normalized()
	if absf(way.y) < 0.99:
		global_basis = Basis.looking_at(way)
	pass

# Turns the body to go toward a point.
func aim_at(point: Vector3) -> void:
	head(point - global_position)
	pass

# Where a blow aimed at something should go: the middle of it, not its feet.
func middle_of(one: Node3D) -> Vector3:
	return one.global_position + Vector3.UP * HIGH

# Goes on the way it heads for a tick, keeping its height over level ground when asked to;
# false when something solid stands in the way, where it stops.
func fly(delta: float, hugging: bool) -> bool:
	var from: Vector3 = global_position
	var to: Vector3 = from + way * speed * delta
	if SpaceQuery.blocked(get_world_3d(), from, to, PhysicsLayers.WORLD):
		return false
	if hugging:
		var under: PhysicsIntersectRayResult3D = SpaceQuery.ray(get_world_3d(),
				to + Vector3.UP * GROUND_REACH, to + Vector3.DOWN * GROUND_REACH,
				Walker.FLOOR_MASK)
		if under != null:
			to.y = lerpf(to.y, under.get_position().y + HIGH, minf(GROUND_GRIP * delta, 1.0))
	global_position = to
	return true

# Opens the hit box round the body for a blow of a share of the spell's damage, as large as
# the body is or as asked; `once` for a single look (a burst), else until `disarm()`. Opening
# it anew lets it strike again whoever it struck before.
func arm(share: float, size: Vector3 = Vector3.ZERO, once: bool = false) -> void:
	hit_box.open(plan.blow(share * lesser), size if size != Vector3.ZERO else box, self,
			breaks)
	hit_box.position = Vector3.ZERO
	if once:
		hit_box.close()
	pass

# Closes the hit box.
func disarm() -> void:
	hit_box.close()
	pass

# The box of a blow that reaches so far round the body on every side.
static func round_box(radius: float) -> Vector3:
	return Vector3(radius * 2.0, ROUND_HIGH, radius * 2.0)

# Every foe on its feet within a reach of a point, the nearest first.
func foes_near(point: Vector3, reach: float) -> Array[Foe]:
	var found: Array[Foe] = []
	for node: Node in get_tree().get_nodes_in_group(Foe.GROUP):
		var foe: Foe = node as Foe
		if foe != null and foe.lockable() \
				and Walker.flat(foe.global_position - point).length() <= reach:
			found.append(foe)
	found.sort_custom(func(one: Foe, other: Foe) -> bool:
			return one.global_position.distance_squared_to(point) \
					< other.global_position.distance_squared_to(point))
	return found

# The nearest foe within a reach of the body that it has not struck yet, or none.
func fresh_foe(reach: float) -> Foe:
	for foe: Foe in foes_near(global_position, reach):
		if not struck.has(foe):
			return foe
	return null

# Another body of the same spell where this one is, heading a way turned so many degrees from
# its own, landing a share of what this one lands, and running first a phase of its own (or
# none) and then the phases this one has still to run, or none of them.
func twin(turned: float, share: float, first: SpellPhase = null,
		carrying: bool = true) -> SpellBody:
	var made: SpellBody = (load(scene_file_path) as PackedScene).instantiate() as SpellBody
	get_parent().add_child(made)
	var toward: Vector3 = way.rotated(Vector3.UP, deg_to_rad(turned))
	made.launch(plan, caster, target, global_position + toward * TWIN_APART, toward,
			lesser * share, plan.phases.size())
	if first != null:
		made.phases.append(first.duplicate() as SpellPhase)
	if carrying:
		for later: int in range(index + 1, phases.size()):
			made.phases.append(phases[later].duplicate() as SpellPhase)
	made.speed = speed
	made.box = box
	made.girth = girth
	made.breaks = breaks
	made.pierces = pierces
	return made

# Puts a phase in to run right after the one under way.
func run_next(phase: SpellPhase) -> void:
	phases.insert(index + 1, phase.duplicate() as SpellPhase)
	pass

# Has the spell take a form from now on, by the key of its look and as large as asked: what it
# is until it takes another or ends (a bolt, a wave, a field). No key is no form at all.
func take_form(key: StringName, size: float = 1.0) -> void:
	form = key
	formed.emit(key, size)
	pass

# Shows something once where the spell is, by the key of its look and as large as asked: a
# burst, a split.
func display(key: StringName, size: float = 1.0) -> void:
	displayed.emit(key, size, global_position)
	pass

# Gives its caster back some Life.
func mend_caster(amount: int) -> void:
	if is_instance_valid(caster):
		caster.mend(amount)
	pass

# Ends the body: whatever phase is under way is told, and it is gone.
func finish() -> void:
	if is_queued_for_deletion():
		return
	if index >= 0 and index < phases.size():
		phases[index].end(self)
	hit_box.close()
	ended.emit(self)
	queue_free()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Joins the spells out in the world and hears its own blows land.
func _ready() -> void:
	add_to_group(GROUP)
	hit_box.struck.connect(_on_struck)
	pass

# Runs the phase under way for a tick, and begins the next when it is over; ends after the
# last, when its caster is gone, or when it has gone on far too long.
func _physics_process(delta: float) -> void:
	age += delta
	if plan == null or not is_instance_valid(caster) or age > AGE_MOST:
		finish()
		return
	if index < 0:
		_begin(0)
	elif phases[index].tick(self, delta):
		phases[index].end(self)
		_begin(index + 1)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Begins one of its phases, or ends when there is none left.
func _begin(which: int) -> void:
	index = which
	if index >= phases.size():
		index = phases.size()
		finish()
		return
	phases[index].begin(self)
	pass

# A blow landed on a hurt box: the foe is remembered (and every blow after lands more, for a plan
# that grows with the foes struck, the rest of the opening that struck it too), the caster is given
# Life back and the foe's blows are held back where the plan has them be, the phase under way is
# told, and the strike arcs on to the foes near it when the plan has it arc.
func _on_struck(hurt: HurtBox) -> void:
	var foe: Foe = hurt.get_parent() as Foe
	var took: int = hit_box.damage
	landed.emit(middle_of(foe) if foe != null else hurt.global_position)
	if foe != null and not struck.has(foe):
		struck.append(foe)
		lesser *= 1.0 + plan.per_foe
		hit_box.damage = maxi(roundi(float(hit_box.damage) * (1.0 + plan.per_foe)), 1)
	if plan.siphon > 0.0:
		mend_caster(maxi(roundi(float(took) * plan.siphon), 1))
	if foe != null and plan.silence > 0.0:
		foe.tire(plan.silence)
	if index >= 0 and index < phases.size():
		phases[index].on_hit(self, hurt)
	if foe == null or plan.arcs <= 0:
		return
	var reached: int = 0
	for near: Foe in foes_near(foe.global_position, plan.arc_reach):
		if near == foe or reached >= plan.arcs:
			continue
		reached += 1
		arc_box.damage = maxi(roundi(float(took) * plan.arc_share), 1)
		arc_box.wielder = foe
		arced.emit(middle_of(foe), middle_of(near))
		near.hurt_box.take_hit(arc_box)
	pass
