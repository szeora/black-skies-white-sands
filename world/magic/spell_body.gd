class_name SpellBody
extends Node3D

# A spell out in the world: one of the things a part of its plan makes (SpellPart), wherever
# it is. `cast()` makes them: as many bodies as the part has of itself, each stood where its
# shape stands the nth of several (SpellShape.arrange()), and, for a part made again, as many
# again a beat later and lesser (`SpellPart.again`), which wait their moment.
#
# A body lives through what its part says, and its shape says how. It **acts**: the shape
# moves it, opens its hit box and says when it is done. If its part comes back it **returns**,
# the shape's own way or, for a shape with none, by striking once more where it is. If its
# part stays it **lingers**, striking on in beats, the shape's own way or as a field round
# where it is. Then it is over, and what its part ends in (`after`) is cast where its shape
# says it ended (`SpellShape.end_point()`: a beam's tip). All the while it draws foes in, if
# its part does. So the steps of a spell are never things of their own set off one after
# another: they are what this one body does, which is why they blend.
#
# **Several that join** (Convergence: `SpellPart.joins`; Roberto, November 2026) go to where
# they meet, each its shape's way, and end there (SpellGathering): what the part would do after
# (come back, stay, end in something) the one they become does, made there once they all have
# come (`cast_joined()`). A beam of several that rejoin is laid bent, the second leg a body of
# its own (`bend()`).
#
# It strikes through the game's own HitBox on the layer the foes are hurt on, so a spell's
# blow is taken like any other, and what the plan's modifiers add is done here for every
# shape alike (a strike arcs on, gives Life back, holds a foe's blows back). A blow shared
# evenly (Equilibrium) is divided among the foes it reaches: round the body
# (`strike_round()`), or inside a box of its own (`strike_along()`, a beam's length, a bolt's
# path). The body knows nothing of Principia, and nothing of what it looks like: it says what
# happens to it, and its Look draws it (SpellLook, wired in the scene): the form it takes
# (`take_form()`), what it shows once where it is (`display()`), that it draws foes in
# (`drew`), a blow landed (`landed`), a strike arcing on (`arced`). `girth` is how large its
# form is. Where a part is several, the first of them shows the spell coming apart where it
# came from (`SPLIT`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal ended(body: SpellBody)
signal formed(key: StringName, size: float)
signal displayed(key: StringName, size: float, at: Vector3)
signal drew(reach: float)
signal landed(at: Vector3)
signal arced(from: Vector3, to: Vector3)

# -------------------------------------------------------------------------------------------------

enum Stage { WAITING, ACTING, RETURNING, LINGERING }

const SCENE: String = "res://world/magic/spell_body.tscn"
const GROUP: StringName = &"spells"
const FIELD: StringName = &"field"
const BEAT: StringName = &"beat"
const SPLIT: StringName = &"split"
const HIGH: float = 1.1
const GROUND_REACH: float = 3.0
const GROUND_GRIP: float = 10.0
const ROUND_HIGH: float = 2.5
const AGE_MOST: float = 30.0
const GIRTH_LEAST: float = 0.6
const RETURN_BEAT: float = 0.4
const CLOSE_TIME: float = 0.35
const BOX_SLACK: float = 0.5
const MAKINGS: int = 8

# -------------------------------------------------------------------------------------------------

var plan: SpellPlan = null
var part: SpellPart = null
var caster: Walker = null
var target: Node3D = null
var casting: SpellCasting = null
var gathering: SpellGathering = null
var origin: Transform3D = Transform3D.IDENTITY
var held: bool = false
var aside: float = 0.0
var place: int = 0
var leg: int = 0
var lineage: int = 0
var stage: Stage = Stage.WAITING

# -------------------------------------------------------------------------------------------------

var way: Vector3 = Vector3.FORWARD
var speed: float = 0.0
var box: Vector3 = Vector3.ONE
var girth: Vector3 = Vector3.ONE
var form: StringName = &""
var lesser: float = 1.0
var breaks: bool = false
var pierces: bool = false
var struck: Array[Node3D] = []

# -------------------------------------------------------------------------------------------------

var wait: float = 0.0
var clock: float = 0.0
var flown: float = 0.0
var beat_at: float = 0.0
var landed_once: bool = false
var goal: Node3D = null
var again: int = 0
var age: float = 0.0

var _own_way: bool = false

@onready var hit_box: HitBox = %Hit
@onready var arc_box: HitBox = %Arc

# =================================================================================================
# METHODS
# =================================================================================================

# Casts a part of a plan for a walker at a foe (or at none), from where the spell comes
# (`from`: a point at the caster's middle facing as they face, or where the part before it
# ended), landing a share of the plan's damage. `rooted` is for what leaves the caster: it is
# stood anew by where they are when its moment comes; `beside` sets it that far to their
# right. Every body made is the casting's (one made here when none is given), and so is every
# body they make in turn; `line` tells a copy's from another's. The bodies made: the part's
# own, and those of every making of it again.
static func cast(of: SpellPlan, what: SpellPart, by: Walker, at: Node3D, from: Transform3D,
		rooted: bool, share: float, room: Node, beside: float = 0.0,
		into: SpellCasting = null, line: int = 0) -> Array[SpellBody]:
	var tally: Array[Node3D] = []
	return _cast_all(of, what, by, at, from, rooted, share, room, beside, tally, 0.0,
			into if into != null else SpellCasting.new(), line + 1)

# The several of a gathering have all come where they meet: the one they become is made there,
# or held from the hand for a shape that is held (a beam, which begins where they met), facing
# on toward what the spell was cast at.
static func cast_joined(gathering_done: SpellGathering) -> void:
	var one: SpellPart = gathering_done.part.joins
	if one == null or not is_instance_valid(gathering_done.caster) \
			or not is_instance_valid(gathering_done.room):
		return
	if one.shape.held:
		_cast_all(gathering_done.plan, one, gathering_done.caster, gathering_done.target,
				origin_of(gathering_done.caster, gathering_done.aside), true,
				gathering_done.lesser, gathering_done.room, gathering_done.aside,
				gathering_done.tally, 0.0, gathering_done.casting, gathering_done.lineage)
		return
	var meeting: Vector3 = gathering_done.point()
	var facing: Basis = gathering_done.facing
	if is_instance_valid(gathering_done.target):
		var onward: Vector3 = Walker.flat(gathering_done.target.global_position - meeting)
		if onward.length() > 0.01:
			facing = Basis.looking_at(onward.normalized())
	_cast_all(gathering_done.plan, one, gathering_done.caster, gathering_done.target,
			Transform3D(facing, meeting), false, gathering_done.lesser, gathering_done.room,
			0.0, gathering_done.tally, 0.0, gathering_done.casting, gathering_done.lineage)
	pass

# Whether the body holds its caster where they stand: a part of a held shape (the beam) cast
# from the hand, waiting its moment, doing what it does or coming back; not once it stays on
# by itself.
func holds_caster() -> bool:
	return held and part != null and part.shape.held and stage != Stage.LINGERING

# Where a spell cast by a walker comes from: a point at their middle, facing the way they
# head, so far to their right.
static func origin_of(by: Walker, beside: float = 0.0) -> Transform3D:
	var facing: Basis = Basis.looking_at(by.heading)
	return Transform3D(facing, by.global_position + Vector3.UP * HIGH + facing.x * beside)

# Makes the second leg of a beam that bends back to where several rejoin: a body of the same
# part, held from the same hand and striking along its own length, which joins no gathering.
func bend() -> SpellBody:
	var made: SpellBody = (load(SCENE) as PackedScene).instantiate() as SpellBody
	get_parent().add_child(made)
	made._set_up(plan, part, caster, target, origin, held, lesser, aside, struck, 0.0, place,
			casting, lineage, gathering)
	made.leg = 1
	return made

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

# Stands the body anew where its shape stands it, by where its caster is now: for what stays
# with the caster while it lasts (a beam held from the hand).
func reseat() -> void:
	if held and is_instance_valid(caster):
		origin = origin_of(caster, aside)
	global_transform = part.shape.arrange(part, place, origin, target)
	way = -global_basis.z.normalized()
	pass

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

# Waits until every one of the several it joins has come, then slides to where they meet over
# a moment: how one that stands (a circle, a glyph, a burst) closes on the point. True once it
# is there.
func close_in(delta: float) -> bool:
	if not gathering.closed():
		gathering.wait(delta)
		return false
	clock += delta
	var left: float = maxf(CLOSE_TIME - clock, 0.001)
	global_position = global_position.lerp(gathering.point(), minf(delta / left, 1.0))
	return clock >= CLOSE_TIME

# Opens the hit box for a blow of a share of the spell's damage, as large as the body is or
# as asked, about the body or about a point of its own (`at`, as the body is turned); `once`
# for a single look (a burst), else until `disarm()`. Opening it anew lets it strike again
# whoever it struck before.
func arm(share: float, size: Vector3 = Vector3.ZERO, once: bool = false,
		at: Vector3 = Vector3.ZERO) -> void:
	hit_box.open(plan.blow(share * lesser), size if size != Vector3.ZERO else box, self,
			breaks)
	hit_box.position = at
	if once:
		hit_box.close()
	pass

# Closes the hit box.
func disarm() -> void:
	hit_box.close()
	pass

# One blow all round the body, reaching so far on every side, at a share of the spell's
# damage: each foe takes it, or, for a part whose blow is shared, they divide it evenly.
func strike_round(share: float, reach: float) -> void:
	var each: float = share
	if part.even:
		each /= float(maxi(foes_near(global_position, reach).size(), 1))
	arm(each, round_box(reach), true)
	pass

# One blow along a box of the body's own, about a point of its own (as the body is turned), at
# a share of the spell's damage: each foe in it takes it, or, for a part whose blow is shared,
# they divide it evenly (a beam's length).
func strike_along(share: float, size: Vector3, at: Vector3) -> void:
	arm(shared_in(share, size, at), size, true, at)
	pass

# A share of a blow as each foe inside a box of the body's takes it: all of it, or, for a part
# whose blow is shared, as much as falls to each of them.
func shared_in(share: float, size: Vector3, at: Vector3) -> float:
	return share / float(maxi(foes_in_box(size, at).size(), 1)) if part.even else share

# The box of a blow that reaches so far round the body on every side.
static func round_box(reach: float) -> Vector3:
	return Vector3(reach * 2.0, ROUND_HIGH, reach * 2.0)

# How much of its full girth a body of a lesser share has.
func slimness() -> float:
	return lerpf(GIRTH_LEAST, 1.0, clampf(lesser, 0.0, 1.0))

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

# Every foe on its feet inside a box of the body's own, about a point of its own (as the body
# is turned), with a little room for how wide a foe is.
func foes_in_box(size: Vector3, at: Vector3) -> Array[Foe]:
	var found: Array[Foe] = []
	var inward: Transform3D = global_transform.affine_inverse()
	for node: Node in get_tree().get_nodes_in_group(Foe.GROUP):
		var foe: Foe = node as Foe
		if foe == null or not foe.lockable():
			continue
		var local: Vector3 = inward * middle_of(foe) - at
		if absf(local.x) <= size.x * 0.5 + BOX_SLACK and absf(local.y) <= size.y * 0.5 + HIGH \
				and absf(local.z) <= size.z * 0.5 + BOX_SLACK:
			found.append(foe)
	return found

# The nearest foe within a reach of the body that the spell has not struck yet, or none.
func fresh_foe(reach: float) -> Foe:
	for foe: Foe in foes_near(global_position, reach):
		if not struck.has(foe):
			return foe
	return null

# Has the spell take a form from now on, by the key of its look and as large as asked: what it
# is until it takes another or ends (a bolt, a wave, a field). No key is no form at all.
func take_form(key: StringName, size: float = 1.0) -> void:
	form = key
	formed.emit(key, size)
	pass

# Shows something once where the spell is, by the key of its look and as large as asked: a
# burst, a beat.
func display(key: StringName, size: float = 1.0) -> void:
	displayed.emit(key, size, global_position)
	pass

# Gives its caster back some Life.
func mend_caster(amount: int) -> void:
	if is_instance_valid(caster):
		caster.mend(amount)
	pass

# Ends the body: its shape is told if it was in the middle of what it does, and it is gone.
# What its part ends in is not cast: that is for a body that came to its own end.
func finish() -> void:
	if is_queued_for_deletion():
		return
	if stage == Stage.ACTING or stage == Stage.RETURNING:
		part.shape.end(self)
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

# Lives a tick of whatever it is doing; ends when its caster is gone, or when it has gone on
# far too long.
func _physics_process(delta: float) -> void:
	age += delta
	if plan == null or part == null or not is_instance_valid(caster) or age > AGE_MOST:
		finish()
		return
	match stage:
		Stage.WAITING:
			wait -= delta
			if wait <= 0.0:
				_begin()
		Stage.ACTING:
			_pull()
			if part.shape.advance(self, delta):
				part.shape.end(self)
				_acted()
		Stage.RETURNING:
			_pull()
			if part.shape.come_back(self, delta) if _own_way else _strike_back(delta):
				if _own_way:
					part.shape.end(self)
				_stay()
		Stage.LINGERING:
			_pull()
			_linger(delta)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Casts a part and every making of it again: the first after its own wait, each again a beat
# later and lesser, every making a line of its own (for its several to join apart).
static func _cast_all(of: SpellPlan, what: SpellPart, by: Walker, at: Node3D,
		from: Transform3D, rooted: bool, share: float, room: Node, beside: float,
		tally: Array[Node3D], waited: float, into: SpellCasting,
		line: int) -> Array[SpellBody]:
	var made: Array[SpellBody] = []
	for making: int in range(what.again + 1):
		made.append_array(_cast_part(of, what, by, at, from, rooted,
				share * what.again_strength(making), room, beside, tally,
				waited + what.again_after(making), into, line * MAKINGS + making))
	return made

# Casts one making of a part: a body for each of it, all of them the casting's, joining one
# gathering when the several of it become one.
static func _cast_part(of: SpellPlan, what: SpellPart, by: Walker, at: Node3D,
		from: Transform3D, rooted: bool, share: float, room: Node, beside: float,
		tally: Array[Node3D], waited: float, into: SpellCasting,
		line: int) -> Array[SpellBody]:
	var made: Array[SpellBody] = []
	var due: float = waited + what.delay
	var gathered: SpellGathering = into.gathering_for(what, line, of.many_of(what)) \
			if what.joins != null else null
	for index: int in range(what.count):
		var body: SpellBody = (load(SCENE) as PackedScene).instantiate() as SpellBody
		room.add_child(body)
		body._set_up(of, what, by, at, from, rooted, share, beside, tally, due, index, into,
				line, gathered)
		made.append(body)
	return made

# Takes what a body is cast with, and stands it where its shape stands it.
func _set_up(of: SpellPlan, what: SpellPart, by: Walker, at: Node3D, from: Transform3D,
		rooted: bool, share: float, beside: float, tally: Array[Node3D], due: float,
		index: int, into: SpellCasting, line: int, gathered: SpellGathering) -> void:
	plan = of
	part = what
	caster = by
	target = at
	casting = into
	casting.add(self)
	gathering = gathered
	lineage = line
	origin = from
	held = rooted
	aside = beside
	lesser = share
	struck = tally
	wait = due
	place = index
	speed = what.pace()
	pierces = what.pierces
	breaks = what.breaks or of.staggers
	global_transform = what.shape.arrange(what, index, from, at)
	way = -global_basis.z.normalized()
	reset_physics_interpolation()
	pass

# Its moment has come: it is stood where its shape stands it now, it comes to the gathering of
# the several it joins, and its shape begins.
func _begin() -> void:
	reseat()
	reset_physics_interpolation()
	stage = Stage.ACTING
	clock = 0.0
	if part.draw > 0.0:
		drew.emit(part.draw_reach)
	if part.count > 1 and place == 0 and leg == 0:
		displayed.emit(SPLIT, 1.0, origin.origin)
	if gathering != null and leg == 0:
		gathering.join(self, part.shape.meeting_point(part, origin, target))
	part.shape.begin(self)
	pass

# What it does is done: one of several that join is where they meet and ends in the one they
# become; any other comes back, if its part does, or goes on to stay or to end.
func _acted() -> void:
	if gathering != null:
		stage = Stage.WAITING
		gathering.arrive(self)
		finish()
		return
	if not part.returns:
		_stay()
		return
	stage = Stage.RETURNING
	clock = 0.0
	landed_once = false
	_own_way = part.shape.turn_back(self)
	pass

# The way back of a shape with none of its own: a moment, then one more blow where it is.
func _strike_back(delta: float) -> bool:
	clock += delta
	if clock < RETURN_BEAT:
		return false
	strike_round(part.share, part.radius())
	display(BEAT, part.radius())
	return true

# It stays where it is to strike on, if its part does, its shape's own way or as a field round
# where it is; or it ends.
func _stay() -> void:
	disarm()
	if part.linger <= 0.0:
		_close()
		return
	stage = Stage.LINGERING
	clock = 0.0
	beat_at = 0.0
	if not part.shape.stay(self):
		girth = Vector3.ONE
		take_form(FIELD, part.linger_radius())
	pass

# Strikes on every beat while it stays, the first at once, its shape's own way or all round;
# over when its time is.
func _linger(delta: float) -> void:
	if clock >= beat_at:
		beat_at += part.linger_beat
		if not part.shape.strike_on(self):
			strike_round(part.linger_share, part.linger_radius())
			display(BEAT, part.linger_radius())
	clock += delta
	if clock >= part.linger:
		_close()
	pass

# It came to its end: what its part ends in is cast where its shape says it ended, facing as
# it went, and it is gone.
func _close() -> void:
	var level: Vector3 = Walker.flat(way)
	var facing: Basis = Basis.looking_at(level.normalized()) if level.length() > 0.01 \
			else Basis.IDENTITY
	var ending: Vector3 = part.shape.end_point(self)
	for next: SpellPart in part.after:
		_cast_all(plan, next, caster, target, Transform3D(facing, ending), false, lesser,
				get_parent(), 0.0, struck, 0.0, casting, lineage)
	stage = Stage.WAITING
	finish()
	pass

# Draws every foe within its part's reach toward itself for the tick.
func _pull() -> void:
	if part.draw <= 0.0:
		return
	for foe: Foe in foes_near(global_position, part.draw_reach):
		foe.draw_toward(global_position, part.draw)
	pass

# A blow landed on a hurt box: the foe is remembered (and every blow after lands more, for a plan
# that grows with the foes struck, the rest of the opening that struck it too), the caster is given
# Life back and the foe's blows are held back where the plan or the part has them be, the foe is
# thrown back or left bearing a status where the plan has it be (its element's doing, or a
# modifier's), the shape is told, and the strike arcs on to the foes near it when the plan has it
# arc.
func _on_struck(hurt: HurtBox) -> void:
	var foe: Foe = hurt.get_parent() as Foe
	var took: int = hit_box.damage
	landed.emit(middle_of(foe) if foe != null else hurt.global_position)
	if foe != null and not struck.has(foe):
		struck.append(foe)
		lesser *= 1.0 + plan.per_foe
		hit_box.damage = maxi(roundi(float(hit_box.damage) * (1.0 + plan.per_foe)), 1)
	if plan.siphon + part.drain > 0.0:
		mend_caster(maxi(roundi(float(took) * (plan.siphon + part.drain)), 1))
	if foe != null and plan.silence > 0.0:
		foe.tire(plan.silence)
	if foe != null and plan.push > 0.0:
		foe.shove(global_position, plan.push)
	if foe != null and not plan.status.is_empty():
		foe.status.afflict(plan.status, plan.status_time, plan.status_tick,
				maxi(roundi(float(took) * plan.status_share), 1) if plan.status_tick > 0.0
				else 0, plan.element.body)
	if stage == Stage.ACTING or stage == Stage.RETURNING:
		part.shape.on_hit(self, hurt)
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
