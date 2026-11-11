extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

var _fails: int = 0

# =================================================================================================
# HOOKS
# =================================================================================================

# Exercises the actual party's input, animations, spectral fades, speed and Tower restrictions.
func _ready() -> void:
	await get_tree().process_frame
	GameState.start_run(GameState.new_run())
	get_tree().change_scene_to_file("res://world/overworld.tscn")
	await _frames(12)
	var world: Overworld = get_tree().current_scene as Overworld
	var hero: PlayerBody = world.player
	var riding: PartyRiding = world.riding
	hero.shelter(9999.0)
	_expect(not riding.toggle(), "horses cannot be summoned inside the Tower")
	hero.global_position = world.terrain.ground_at(Vector3(0.0, 0.0, 112.0))
	hero.reset_physics_interpolation()
	world.followers.regroup()
	await _frames(20)
	_expect(riding.riders().size() == SaveData.PARTY_SIZE and _mounted(riding) == 0,
			"all three party members begin on foot regardless of their combat Traits")
	var pace: float = hero.pace()
	_check_reins(hero)
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_H
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(3)
	_expect(riding.phase == PartyRiding.Phase.MOUNTING
			and _mounted(riding) == SaveData.PARTY_SIZE
			and hero.holds().has(PlayerBody.Hold.MOUNT),
			"H starts one simultaneous summon and holds movement through the animation")
	_expect(not riding.toggle(), "a second request cannot overlap an active animation")
	var horse: Creature = hero.body.steed
	_expect(horse.faded() > 0.0 and horse.faded() < 0.5 and horse.beast.opacity < 1.0,
			"spectral horses emerge from transparency during the mount animation")
	_expect(String(hero.body._player.current_animation).ends_with("Sitting_Enter"),
			"the existing entry animation plays while the rider rises into the saddle")
	await _frames(24)
	await _capture("mounting")
	await _frames(120)
	_expect(riding.phase == PartyRiding.Phase.MOUNTED and not hero.is_frozen(),
			"holding H produces one summon, and the animation releases its movement hold")
	key.pressed = false
	Input.parse_input_event(key)
	_expect(is_equal_approx(hero.pace(), pace * 2.25), "the leader travels at exactly 2.25x pace")
	var boosted: bool = true
	for rider: Walker in riding.riders():
		boosted = boosted and is_equal_approx(rider.gait(), 2.25)
	_expect(boosted, "every party member receives the same 2.25x boost")
	_expect(horse._paints[0].transparency == BaseMaterial3D.TRANSPARENCY_ALPHA
			and horse._paints[0].emission.b > 0.0,
			"each summoned horse stays translucent with a spectral blue emission")
	await _capture("mounted")
	hero.freeze(PlayerBody.Hold.PANEL)
	_expect(not riding.toggle(), "an open panel blocks mount input")
	hero.thaw(PlayerBody.Hold.PANEL)
	world.call(&"_muster", true)
	await _frames(3)
	_expect(_mounted(riding) == SaveData.PARTY_SIZE,
			"reforming the party after battle preserves riding")
	var companion: Follower = world.followers.walkers()[0]
	var member: Character = companion.record
	var old_horse: Creature = companion.body.steed
	GameState.save_data.enlist(member, false)
	world.call(&"_muster", true)
	await _frames(3)
	_expect(_mounted(riding) == SaveData.PARTY_SIZE - 1 and not is_instance_valid(old_horse),
			"a member leaving the party takes their horse with them")
	GameState.save_data.enlist(member, true)
	world.call(&"_muster", true)
	await _frames(3)
	_expect(_mounted(riding) == SaveData.PARTY_SIZE,
			"newly formed followers receive the shared travel mount")
	var packed: Dictionary = SaveManager._pack(GameState.save_data)
	var restored: SaveData = SaveManager._unpack(packed)
	_expect(restored.world_riding, "the mounted travel choice survives a save round trip")
	packed.erase("riding")
	_expect(not SaveManager._unpack(packed).world_riding,
			"older saves load on foot without a migration")
	var start: Vector3 = hero.global_position
	var hoofprints: int = world.sand_marks.hoofprints
	Input.action_press(&"move_up")
	await _frames(120)
	Input.action_release(&"move_up")
	await _frames(30)
	_expect(Walker.flat(hero.global_position - start).length() > 16.0,
			"the mounted party actually moves faster across the world")
	_expect(world.sand_marks.hoofprints > hoofprints,
			"spectral horses retain the existing hoofprints")
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_X
	pad.pressed = true
	Input.parse_input_event(pad)
	await _frames(3)
	_expect(riding.phase == PartyRiding.Phase.DISMOUNTING and _mounted(riding) == 0,
			"Sony Square dismisses all party horses without triggering a shape change")
	_expect(String(hero.body._player.current_animation).ends_with("Sitting_Exit"),
			"the existing exit animation plays during dismount")
	hero.freeze(PlayerBody.Hold.PANEL)
	await _frames(35)
	await _capture("dismounting")
	pad.pressed = false
	Input.parse_input_event(pad)
	await _frames(70)
	_expect(riding.phase == PartyRiding.Phase.AFOOT and riding.get_child_count() == 0,
			"all dismissed horses disappear and leave no orphan mounts")
	_expect(hero.is_frozen() and hero.holds() == [PlayerBody.Hold.PANEL],
			"finishing a dismount leaves another system's hold intact")
	hero.thaw(PlayerBody.Hold.PANEL)
	_expect(is_equal_approx(hero.pace(), pace), "dismounting restores normal movement speed")
	await _capture("afoot")
	_expect(riding.toggle(), "the horses can be summoned repeatedly")
	await _frames(110)
	hero.global_position = world.terrain.ground_at(Vector3(0.0, 0.0,
			PartyRiding.BASE_REACH - 1.0))
	hero.reset_physics_interpolation()
	world.followers.regroup()
	await _frames(100)
	_expect(_mounted(riding) == 0 and riding.phase == PartyRiding.Phase.AFOOT
			and not riding.toggle(), "the Tower approach dismisses and blocks every mount")
	print("RIDING done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Nearly parallel headings stay finite and planar without unstable axis-angle interpolation.
func _check_reins(hero: PlayerBody) -> void:
	var prior: Vector3 = hero.velocity
	var settled: bool = true
	for step: int in range(100):
		var heading: float = float(step) * 0.001
		hero.velocity = Vector3(sin(heading), 0.0, cos(heading)) * 12.0
		var next: Vector3 = hero.reined(Vector3(sin(heading + 0.0001), 0.0,
				cos(heading + 0.0001)) * 12.0, 1.0 / 60.0)
		settled = settled and next.is_finite() and is_zero_approx(next.y) \
				and absf(next.length() - 12.0) < 0.001
	hero.velocity = prior
	_expect(settled, "near-parallel mounted steering stays finite and preserves its pace")
	pass

# Counts real party bodies with an attached horse.
func _mounted(riding: PartyRiding) -> int:
	var found: int = 0
	for rider: Walker in riding.riders():
		found += 1 if rider.riding() else 0
	return found

# Saves optional real-renderer frames of each transition through the look runner.
func _capture(called: String) -> void:
	if DisplayServer.get_name() == "headless" or not OS.has_environment("SHOTS"):
		return
	await RenderingServer.frame_post_draw
	var path: String = OS.get_environment("SHOTS").path_join(called + ".png")
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT %s" % path)
	pass

# Advances both movement and rendering so transition clocks and animation tweens finish together.
func _frames(count: int) -> void:
	for tick: int in range(count):
		await get_tree().physics_frame
		await get_tree().process_frame
	pass

# Records one measured result.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
