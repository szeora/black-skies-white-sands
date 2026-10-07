extends Node

# Bakes the moon's shadows over the world (MoonShade) into world/terrain/moon_shade.png: the
# ground of the world's Terrain, the rock formations standing on it (its Outcrops' layout) and the
# Tower, lit from where the night's Moon shines. Run it whenever the ground, the rocks or the moon
# change, with
#   Godot --headless --path . res://world/terrain/bake_moon_shade.tscn
# then import; the placeholder world's script runs it itself once it has written the ground. It is
# a scene rather than a script run on its own, so the game's autoloads are there for the world's
# own scripts to compile against.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const ROCK_SHARE: float = 0.8

# =================================================================================================
# HOOKS
# =================================================================================================

# Reads the world's ground, rocks, Tower and moon, bakes the shade, writes it, and quits.
func _ready() -> void:
	var started: int = Time.get_ticks_msec()
	var world: Node = (load("res://world/overworld.tscn") as PackedScene).instantiate()
	var ground: Terrain = world.get_node("Terrain") as Terrain
	world.remove_child(ground)
	ground.owner = null
	add_child(ground)
	var blockers: PackedVector4Array = _rocks(world.get_node("Outcrops") as Outcrops, ground)
	blockers.append(_tower(world.get_node("Actors/Tower") as Node3D))
	var night: Node = (load("res://world/night.tscn") as PackedScene).instantiate()
	var toward: Vector3 = (night.get_node("Moon") as DirectionalLight3D).transform.basis.z
	var shade: Image = MoonShade.bake(_world_heights(ground), ground.columns, ground.rows,
			ground.pixel_size, ground.extent().position, blockers, toward.normalized())
	var error: Error = shade.save_png(ProjectSettings.globalize_path(MoonShade.PATH))
	print("moon shade %d x %d with %d blockers written to %s in %.1f s: %s" % [shade.get_width(),
			shade.get_height(), blockers.size(), MoonShade.PATH,
			float(Time.get_ticks_msec() - started) / 1000.0, error_string(error)])
	night.free()
	world.free()
	get_tree().quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The ground's heights in the world's own metres.
func _world_heights(ground: Terrain) -> PackedFloat32Array:
	var heights: PackedFloat32Array = ground.samples().duplicate()
	var lift: float = ground.global_position.y
	if not is_zero_approx(lift):
		for index: int in range(heights.size()):
			heights[index] += lift
	return heights

# Every rock formation as a blocker: most of its radius round its spot, up to the top the layout
# asks of it over the ground there, less what it is sunk.
func _rocks(rocks: Outcrops, ground: Terrain) -> PackedVector4Array:
	var found: PackedVector4Array = PackedVector4Array()
	if rocks == null or rocks.layout == null:
		return found
	for index: int in range(rocks.layout.count()):
		var spot: Vector4 = rocks.layout.spots[index]
		var shape: Vector4 = rocks.layout.shapes[index]
		found.append(Vector4(spot.x, spot.y, shape.x * ROCK_SHARE,
				ground.height_at(spot.x, spot.y) + shape.y - shape.w))
	return found

# The Tower as a blocker: its wall round, up to its parapet.
func _tower(tower: Node3D) -> Vector4:
	var at: Vector3 = tower.transform.origin
	return Vector4(at.x, at.z, TowerBuilding.RADIUS, at.y
			+ TowerBuilding.floor_height(TowerBuilding.FLOORS) + TowerBuilding.PARAPET_HIGH)
