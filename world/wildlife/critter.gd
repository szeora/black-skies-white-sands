class_name Critter
extends Node3D

# What every small creature of the wildlife shares (Wildlife): its model, fitted to a length and
# turned to face along its own -z the way every walker in the game does, playing one of its clips
# on a loop; and the walkers near it, which it shies away from.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var model: Node3D = null
var player: AnimationPlayer = null

# =================================================================================================
# METHODS
# =================================================================================================

# The distance on the level to the nearest walker (the party, a pack), and INF with none.
static func nearest_walker(tree: SceneTree, at: Vector3) -> float:
	var nearest: float = INF
	for node: Node in tree.get_nodes_in_group(Walker.GROUP):
		var walker: Node3D = node as Node3D
		if walker != null:
			nearest = minf(nearest, Walker.flat(walker.global_position - at).length())
	return nearest

# The box a model's meshes fill, in its own frame, with every node's transform under it applied.
static func bounds_of(root: Node3D) -> AABB:
	var box: AABB = AABB()
	var first: bool = true
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var placed: Transform3D = Transform3D.IDENTITY
		var walk: Node = mesh
		while walk != root and walk is Node3D:
			placed = (walk as Node3D).transform * placed
			walk = walk.get_parent()
		var part: AABB = placed * mesh.get_aabb()
		box = part if first else box.merge(part)
		first = false
	return box

# Puts a model on the creature, scaled so its longest side is `length` metres and turned by `turn`
# so its head points along -z, and returns it.
func wear(scene: PackedScene, length: float, turn: float) -> Node3D:
	model = scene.instantiate() as Node3D
	var box: AABB = Critter.bounds_of(model)
	var longest: float = maxf(maxf(box.size.x, box.size.y), box.size.z)
	model.scale *= length / maxf(longest, 0.001)
	model.rotation.y = turn
	add_child(model)
	var found: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
	player = found[0] as AnimationPlayer if not found.is_empty() else null
	return model

# Loops one of the model's clips, the first whose name holds `called`, at a rate.
func loop(called: String, rate: float = 1.0) -> void:
	if player == null:
		return
	for clip: String in player.get_animation_list():
		if clip.contains(called):
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
			player.play(clip)
			player.speed_scale = rate
			return
	pass

# Plays one of the model's clips once, the first whose name holds `called`, at a rate.
func once(called: String, rate: float = 1.0) -> void:
	if player == null:
		return
	for clip: String in player.get_animation_list():
		if clip.contains(called):
			player.play(clip)
			player.speed_scale = rate
			return
	pass
