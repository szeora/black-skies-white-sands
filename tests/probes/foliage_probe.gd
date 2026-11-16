extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

var _fails: int = 0

# =================================================================================================
# HOOKS
# =================================================================================================

# Checks persistent vegetation, actual tree LODs and coverage across streaming boundaries.
func _ready() -> void:
	await get_tree().process_frame
	GameState.start_run(GameState.new_run())
	get_tree().change_scene_to_file("res://world/overworld.tscn")
	await _frames(12)
	var world: Overworld = get_tree().current_scene as Overworld
	world.player.shelter(9999.0)
	var meadow: GrassField = world.get_node("Meadow") as GrassField
	var golden: GrassField = world.get_node("DryGrass") as GrassField
	var tower: GrassField = world.get_node("GrassField") as GrassField
	_expect(meadow.canopy != null and golden.canopy != null and tower.canopy != null,
			"green, golden and masked Tower grass each have persistent terrain coverage")
	_expect(meadow.canopy.get_shader_parameter(&"tip_tint") == meadow.grass.tip_tint
			and golden.canopy.get_shader_parameter(&"tip_tint") == golden.grass.tip_tint,
			"distant grass uses the same authored colours as its nearby blades")
	_expect(bool(tower.canopy.get_shader_parameter(&"masked"))
			and tower.canopy.get_shader_parameter(&"growth_mask") != null,
			"the Tower's blue cover stays inside its actual growth mask")
	_expect(_cover_nodes(world.terrain, meadow.canopy) == 2,
			"grass shares both near and horizon terrain patches instead of a short draw radius")
	for position: Vector3 in [Vector3(-220.0, 0.0, 1150.0), Vector3(-100.0, 0.0, 1500.0),
			Vector3(280.0, 0.0, 1150.0)]:
		world.player.global_position = world.terrain.ground_at(position)
		world.player.reset_physics_interpolation()
		world.scatter.follow(world.player)
		await _frames(8)
	_expect(_cover_nodes(world.terrain, meadow.canopy) == 2
			and meadow.richness_at(-220.0, 1150.0) > 0.8,
			"moving across the world does not create or remove the distant grass layer")
	_expect(meadow.detail_reach().x > GrassField.CLOSE_TO + GrassField.FADE_OVER,
			"Low draw distance preserves a complete middle grass ring")
	var plain: bool = true
	for kind: ScatterKind in world.scatter.kinds:
		plain = plain and (kind.solid > 0.0 or kind.look == ScatterKind.Look.ROCK)
	_expect(plain, "the overworld scatters only trees and rocks, with no shrubs or small clutter")
	world.scatter.distant.finish()
	var resident: DistantTrees = world.scatter.distant
	var ids: PackedInt64Array = PackedInt64Array()
	var detailed: bool = true
	var captures: bool = true
	var captured: int = 0
	var lod_meshes: Dictionary[Mesh, bool] = {}
	for child: Node in resident.get_children():
		var shown: MultiMeshInstance3D = child as MultiMeshInstance3D
		ids.append(shown.get_instance_id())
		if shown.has_meta(&"impostor"):
			var capture: ShaderMaterial = shown.material_override as ShaderMaterial
			var colour: Texture2D = capture.get_shader_parameter(&"colour_atlas") as Texture2D
			var normal: Texture2D = capture.get_shader_parameter(&"normal_atlas") as Texture2D
			captures = captures and colour != null and normal != null \
					and colour.get_width() == colour.get_height() * 8
			captured += 1
			continue
		var mesh: Mesh = shown.multimesh.mesh
		detailed = detailed and mesh.get_surface_count() > 1 and shown.material_override == null
		var paint: ShaderMaterial = mesh.surface_get_material(0) as ShaderMaterial
		detailed = detailed and paint.shader.resource_path.ends_with("foliage.gdshader")
		detailed = detailed and paint.get_shader_parameter(&"shown_reach") == DistantTrees.HANDOVER
		if not lod_meshes.has(mesh):
			lod_meshes[mesh] = false
			var imported: ImporterMesh = ImporterMesh.from_mesh(mesh)
			for surface: int in range(imported.get_surface_count()):
				var levels: int = imported.get_surface_lod_count(surface)
				if levels > 0:
					var original: PackedInt32Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX]
					lod_meshes[mesh] = lod_meshes[mesh] or imported.get_surface_lod_indices(
							surface, levels - 1).size() < original.size()
	_expect(detailed and resident.planted() > 1000,
			"resident tree geometry keeps its real materials and a broad handover band")
	_expect(captures and captured > 0,
			"far trees use eight captured views and normal maps of their actual models")
	var all_reduced: bool = not lod_meshes.is_empty()
	for reduced: bool in lod_meshes.values():
		all_reduced = all_reduced and reduced
	_expect(all_reduced, "every tree model retains genuinely reduced screen-space LOD meshes")
	world.player.global_position += Vector3(160.0, 0.0, 0.0)
	world.scatter.follow(world.player)
	await _frames(12)
	var unchanged: bool = ids.size() == resident.get_child_count()
	for index: int in range(ids.size()):
		unchanged = unchanged and resident.get_child(index).get_instance_id() == ids[index]
	_expect(unchanged, "crossing the old draw boundary never replaces a tree's visible instance")
	var only_shadows: bool = true
	for cells: Array in (world.scatter.get(&"_cells") as Dictionary).values():
		for child: Node in cells:
			var shown: MultiMeshInstance3D = child as MultiMeshInstance3D
			if shown.multimesh.mesh.get_surface_count() > 1:
				only_shadows = false
	_expect(only_shadows, "near tree streaming adds collision and shadow proxies, not duplicates")
	await _check_lifetime(world)
	print("FOLIAGE done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Counts canopy draws and verifies they share the ground's selected terrain geometry.
func _cover_nodes(terrain: Terrain, material: ShaderMaterial) -> int:
	var found: int = 0
	for child: Node in terrain.get_children(true):
		var shown: MultiMeshInstance3D = child as MultiMeshInstance3D
		if shown != null and shown.material_override == material:
			found += 1
	return found

# A terrain rebuild preserves cover; removing its field releases both copies.
func _check_lifetime(world: Overworld) -> void:
	var field: GrassField = world.get_node("DryGrass") as GrassField
	var material: ShaderMaterial = field.canopy
	world.terrain.rebuild()
	_expect(_cover_nodes(world.terrain, material) == 2,
			"rebuilding the terrain reconnects the canopy to its new LOD geometry")
	field.queue_free()
	await _frames(3)
	_expect(_cover_nodes(world.terrain, material) == 0,
			"removing a grass field also removes its horizon cover")
	pass

# Lets deferred vegetation and camera selection finish.
func _frames(count: int) -> void:
	for tick: int in range(count):
		await get_tree().process_frame
	pass

# Records one measured result.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
