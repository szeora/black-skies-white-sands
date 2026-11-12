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
# Placeholder looks: a lit ball, a flat ring for whatever reaches round it, a streak for an arc.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal ended(body: SpellBody)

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
const ARC_TIME: float = 0.15
const ARC_THICK: float = 0.06
const RING_THICK: float = 0.04
const TWIN_APART: float = 0.5

# -------------------------------------------------------------------------------------------------

var plan: SpellPlan = null
var caster: Walker = null
var target: Node3D = null
var way: Vector3 = Vector3.FORWARD
var speed: float = SPEED
var box: Vector3 = BOX
var lesser: float = 1.0
var breaks: bool = false
var pierces: bool = false
var struck: Array[Node3D] = []
var phases: Array[SpellPhase] = []
var index: int = -1
var age: float = 0.0

@onready var hit_box: HitBox = %Hit
@onready var arc_box: HitBox = %Arc
@onready var shape: MeshInstance3D = %Shape
@onready var ring: MeshInstance3D = %Ring

var _ring_left: float = 0.0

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
	shape.scale = Vector3.ONE * lerpf(0.6, 1.0, clampf(share, 0.0, 1.0))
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
	made.breaks = breaks
	made.pierces = pierces
	return made

# Puts a phase in to run right after the one under way.
func run_next(phase: SpellPhase) -> void:
	phases.insert(index + 1, phase.duplicate() as SpellPhase)
	pass

# Shows a flat ring so far round the body for a time: what reaches round it.
func show_ring(radius: float, time: float) -> void:
	ring.scale = Vector3(radius, 1.0, radius)
	ring.visible = true
	_ring_left = time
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
	ring.visible = false
	pass

# Runs the phase under way for a tick, and begins the next when it is over; ends after the
# last, when its caster is gone, or when it has gone on far too long.
func _physics_process(delta: float) -> void:
	age += delta
	if _ring_left > 0.0:
		_ring_left -= delta
		ring.visible = _ring_left > 0.0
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
	var landed: int = hit_box.damage
	if foe != null and not struck.has(foe):
		struck.append(foe)
		lesser *= 1.0 + plan.per_foe
		hit_box.damage = maxi(roundi(float(hit_box.damage) * (1.0 + plan.per_foe)), 1)
	if plan.siphon > 0.0:
		mend_caster(maxi(roundi(float(landed) * plan.siphon), 1))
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
		arc_box.damage = maxi(roundi(float(landed) * plan.arc_share), 1)
		arc_box.wielder = foe
		_show_arc(middle_of(foe), middle_of(near))
		near.hurt_box.take_hit(arc_box)
	pass

# Shows a streak between two points for a moment: an arc of the spell.
func _show_arc(from: Vector3, to: Vector3) -> void:
	var streak: MeshInstance3D = MeshInstance3D.new()
	var bar: BoxMesh = BoxMesh.new()
	bar.size = Vector3(ARC_THICK, ARC_THICK, maxf(from.distance_to(to), 0.1))
	bar.material = shape.get_surface_override_material(0)
	streak.mesh = bar
	streak.name = "ArcStreak"
	get_parent().add_child(streak)
	streak.global_position = (from + to) * 0.5
	if not from.is_equal_approx(to) and absf((to - from).normalized().y) < 0.99:
		streak.look_at(to)
	get_tree().create_timer(ARC_TIME).timeout.connect(streak.queue_free)
	pass
