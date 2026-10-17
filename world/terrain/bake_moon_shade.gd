extends Node

# Bakes the actual terrain and Tower's moon shadows into maps/moon_shade.png.
# Run the bake_moon_shade.tscn scene after changing the terrain, Tower or moon, then import.
# A scene supplies the game's autoloads, which the world scripts require to compile.

# =================================================================================================
# ELEMENTS
# =================================================================================================

# =================================================================================================
# HOOKS
# =================================================================================================

# Reads the world's ground, Tower and moon, bakes the shade, writes it, and quits.
func _ready() -> void:
	var started: int = Time.get_ticks_msec()
	var world: Node = (load("res://world/overworld.tscn") as PackedScene).instantiate()
	var ground: Terrain = world.get_node("Terrain") as Terrain
	world.remove_child(ground)
	ground.owner = null
	add_child(ground)
	var blockers: PackedVector4Array = PackedVector4Array()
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


# The Tower as a blocker: its wall round, up to its parapet.
func _tower(tower: Node3D) -> Vector4:
	var at: Vector3 = tower.transform.origin
	return Vector4(at.x, at.z, TowerBuilding.RADIUS, at.y
			+ TowerBuilding.floor_height(TowerBuilding.FLOORS) + TowerBuilding.PARAPET_HIGH)
