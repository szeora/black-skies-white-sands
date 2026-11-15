extends Node

# Shoots effects for tests/look.sh, which runs it windowed, over the ground at `SHOT_AT` ("x,z",
# open sand by the Tower by default). Each thing shot is shot at every age of `SHOT_AGES`
# (seconds, split by ","), the middle of each picture cut out and laid side by side on one
# sheet, so it is judged through its whole life at a glance.
#
# `SHOT_EFFECTS` (names split by ",", scenes of world/magic/looks/ or world/effects/library/)
# sets each effect off by itself, as SHOTS/effect_<name>.png: one that is sustained is carried
# across the view at `SHOT_SPEED` metres a second, as a bolt flies, and shot once more as it
# dies; `SHOT_REACH` scales it (a burst's reach); `SHOT_TINT` names the element whose colours
# it is given (a file of magic/elements/, `regular` by default; `plain` for the scene's own).
#
# `SHOT_SPELLS` (spells split by ";", each its shape, then its Principia after a ":" and
# split by "+", as "bolt;circle:divergence;bolt:calamity+divergence") has the leader cast each
# for real at a band of two foes that stand still, seen whole from beside the spell's way, as
# SHOTS/spell_<shape>_<steps>.png; `SHOT_ABOVE` (metres) looks down on it from so high instead;
# `SHOT_ELEMENT` names the element every spell shot is made of (`fire`), in the file's name too;
# `SHOT_RING` names a ring of items/library/ the leader wears for it (`lightning_ring`).
#
# `SHOT_ICONS` (spells written the same way, an element before a "/" if it has one, as
# "circle:divergence;fire/bolt;bolt:calamity+divergence") has the studio draw each spell's
# picture as the leader would cast it (SpellStudio) and lays them side by side as
# SHOTS/icons.png, in the order given.
#
# `SHOT_SADDLE` (any value) has the leader sweep from the saddle at a foe standing beside the
# mount, once on its right and once on its left, seen from behind and above, as
# SHOTS/saddle_right.png and SHOTS/saddle_left.png.
#
# `SHOT_SWINGS` (a number) has the leader swing their sword so many times at a foe standing
# before them, seen as the game's camera sees it, as SHOTS/swings.png.
#
# `SHOT_TIER` is the graphics tier (Low by default), `SHOT_FOV` the lens and `SHOT_BACK` how
# many metres back the eye stands.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const FOLDERS: Array[String] = ["res://world/magic/looks/%s.tscn",
		"res://world/effects/library/%s.tscn"]
const RINGS: String = "res://items/library/%s.tres"
const BEAST: String = "res://characters/nightmares/husk.tres"
const TILE: Vector2i = Vector2i(640, 540)
const EYE_BACK: float = 9.0
const EYE_HIGH: float = 2.25
const HIGH: float = 1.1
const SETTLE: int = 60
const WARM: int = 30
const FOES_AHEAD: float = 9.0
const FOES_APART: float = 3.0
const STURDY: int = 100000
const SWING_AHEAD: float = 1.75
const SWING_EVERY: float = 0.75
const HORSE: String = "res://characters/beasts/spectral_horse.tres"
const BESIDE: float = 1.8

# =================================================================================================
# HOOKS
# =================================================================================================

# Shoots every effect and every spell asked for, one sheet each, then quits.
func _ready() -> void:
	await get_tree().process_frame
	Settings.set_quality(int(OS.get_environment("SHOT_TIER"))
			if OS.has_environment("SHOT_TIER") else Graphics.Tier.LOW)
	GameState.start_run(GameState.new_run())
	get_tree().change_scene_to_file("res://world/overworld.tscn")
	var world: Overworld = null
	while world == null:
		await get_tree().process_frame
		world = get_tree().current_scene as Overworld
	await _frames(30)
	world.hud.hide()
	var spot: Vector3 = _spot(world)
	var eye: Camera3D = Camera3D.new()
	eye.far = world.camera.far
	eye.fov = float(OS.get_environment("SHOT_FOV")) if OS.has_environment("SHOT_FOV") else 40.0
	world.add_child(eye)
	world.player.global_position = world.terrain.ground_at(spot + Vector3(0.0, 0.0, 40.0))
	world.player.reset_physics_interpolation()
	world.followers.regroup()
	world.scatter.follow(world.player)
	var back: float = float(OS.get_environment("SHOT_BACK")) \
			if OS.has_environment("SHOT_BACK") else EYE_BACK
	eye.global_position = spot + Vector3(0.0, EYE_HIGH, back)
	eye.look_at(spot + Vector3.UP * HIGH)
	eye.make_current()
	await _frames(SETTLE)
	for called: String in OS.get_environment("SHOT_EFFECTS").split(",", false):
		await _shoot(world, called, spot)
	if OS.has_environment("SHOT_SPELLS"):
		await _shoot_spells(world, spot, eye, back)
	if OS.has_environment("SHOT_ICONS"):
		await _shoot_icons()
	if OS.has_environment("SHOT_SWINGS"):
		await _shoot_swings(world, spot, eye)
	if OS.has_environment("SHOT_SADDLE"):
		await _shoot_saddle(world, spot, eye)
	SaveManager.delete_journey(GameState.save_data.journey)
	get_tree().quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Shoots one effect at every age asked for and saves its sheet.
func _shoot(world: Overworld, called: String, spot: Vector3) -> void:
	var scene: PackedScene = null
	for folder: String in FOLDERS:
		if scene == null and ResourceLoader.exists(folder % called):
			scene = load(folder % called) as PackedScene
	if scene == null:
		print("SHOT no effect is called %s" % called)
		return
	var ages: PackedStringArray = _ages()
	var warm: Effect = _set_off(world, scene, spot + Vector3(0.0, -40.0, 0.0))
	await _frames(WARM)
	if is_instance_valid(warm):
		warm.queue_free()
	var speed: float = float(OS.get_environment("SHOT_SPEED")) \
			if OS.has_environment("SHOT_SPEED") else 14.0
	var from: Vector3 = spot + Vector3.UP * HIGH
	var shown: Effect = _set_off(world, scene, from)
	var carried: bool = shown.sustained and not shown.grounded
	if carried:
		from += Vector3.LEFT * speed * float(ages[ages.size() - 1]) * 0.5
		shown.global_basis = Basis.looking_at(Vector3.RIGHT)
	elif shown.grounded:
		shown.global_position = spot
	var tiles: Array[Image] = []
	for age: String in ages:
		while is_instance_valid(shown) and shown.age < float(age):
			if carried:
				shown.global_position = from + Vector3.RIGHT * speed * shown.age
			await get_tree().process_frame
		tiles.append(_middle())
	if is_instance_valid(shown) and shown.sustained:
		shown.stop()
		await _frames(6)
		tiles.append(_middle())
	_save(tiles, "effect_%s" % called)
	await _frames(SETTLE)
	pass

# Has the leader cast every spell asked for at a band of two foes standing still ahead of
# them, seen from beside the way the spell goes, and saves a sheet for each.
func _shoot_spells(world: Overworld, spot: Vector3, eye: Camera3D, back: float) -> void:
	var hero: PlayerBody = world.player
	var mage: Character = GameState.save_data.leader()
	hero.global_position = spot
	hero.reset_physics_interpolation()
	hero.safe_for(99999.0)
	hero.freeze(PlayerBody.Hold.PANEL)
	if OS.has_environment("SHOT_RING"):
		mage.wear(Item.of(load(RINGS % OS.get_environment("SHOT_RING")) as Article))
	var middle: Vector3 = spot + Vector3.FORWARD * FOES_AHEAD * 0.5
	eye.global_position = middle + Vector3(back, EYE_HIGH + 1.0, 0.0)
	eye.look_at(middle + Vector3.UP * HIGH)
	if OS.has_environment("SHOT_ABOVE"):
		eye.global_position = middle + Vector3(0.0, float(OS.get_environment("SHOT_ABOVE")),
				back * 0.5)
		eye.look_at(middle)
	var band: EnemyGroup = await _band(world, hero, spot + Vector3.FORWARD * FOES_AHEAD)
	for written: String in OS.get_environment("SHOT_SPELLS").split(";", false):
		var spell: Spell = _spell_of(written)
		for round_of: int in range(2):
			hero.heading = Vector3.FORWARD
			hero.spell_book.learn(mage, [spell, null, null, null])
			hero.spell_book.rest_all()
			hero.spell_book.loose(0, hero)
			var clock: float = 0.0
			var tiles: Array[Image] = []
			for age: String in _ages():
				while clock < float(age):
					await get_tree().process_frame
					clock += get_process_delta_time()
				tiles.append(_whole())
			if round_of == 1:
				_save(tiles, "spell_%s%s" % [written.replace("+", "_").replace(":", "_"),
						"_" + OS.get_environment("SHOT_ELEMENT")
						if OS.has_environment("SHOT_ELEMENT") else ""])
			while not get_tree().get_nodes_in_group(SpellBody.GROUP).is_empty():
				await get_tree().process_frame
			await _frames(SETTLE)
	band.queue_free()
	pass

# Has the studio draw the picture of every spell asked for, as the leader would cast it, and
# saves them side by side on one sheet.
func _shoot_icons() -> void:
	var mage: Character = GameState.save_data.leader()
	var pictures: Array[Texture2D] = []
	for written: String in OS.get_environment("SHOT_ICONS").split(";", false):
		pictures.append(SpellStudio.picture_of(mage.plan_of(_spell_of(written))))
	await _frames(4)
	while SpellStudio.standing().pending() > 0:
		await get_tree().process_frame
	await _frames(SpellStudio.SETTLE + 8)
	var side: int = SpellStudio.SIDE
	var sheet: Image = Image.create(side * pictures.size(), side, false, Image.FORMAT_RGBA8)
	for index: int in range(pictures.size()):
		if pictures[index] != null:
			sheet.blit_rect(pictures[index].get_image(), Rect2i(0, 0, side, side),
					Vector2i(side * index, 0))
	var path: String = OS.get_environment("SHOTS").path_join("icons.png")
	sheet.save_png(path)
	print("SHOT icons of %d spells: %s" % [pictures.size(), path])
	pass

# A spell as it is written for a look: its shape, its Principia after a ":" and split by "+",
# and before a "/" its element, or else the one `SHOT_ELEMENT` names.
func _spell_of(written: String) -> Spell:
	var made_of: String = OS.get_environment("SHOT_ELEMENT")
	var recipe: String = written
	if written.contains("/"):
		made_of = written.get_slice("/", 0)
		recipe = written.get_slice("/", 1)
	var halves: PackedStringArray = recipe.split(":")
	var steps: Array[StringName] = []
	for step: String in (halves[1] if halves.size() > 1 else "").split("+", false):
		steps.append(StringName(step))
	var spell: Spell = Spell.of(Spell.Nature.OFFENSIVE, steps, StringName(halves[0]))
	spell.element = StringName(made_of)
	return spell

# Has the leader swing their sword at a foe standing still before them, as many times as
# asked, seen from behind and above as the game's camera sees it, and saves the sheet.
func _shoot_swings(world: Overworld, spot: Vector3, eye: Camera3D) -> void:
	var hero: PlayerBody = world.player
	hero.global_position = spot
	hero.heading = Vector3.FORWARD
	hero.face(Vector3.FORWARD)
	hero.reset_physics_interpolation()
	hero.safe_for(99999.0)
	eye.global_position = spot + Vector3(2.5, 3.0, 5.0)
	eye.look_at(spot + Vector3.FORWARD * SWING_AHEAD + Vector3.UP * HIGH)
	var band: EnemyGroup = await _band(world, hero, spot + Vector3.FORWARD * SWING_AHEAD)
	await _frames(SETTLE)
	var swings: int = int(OS.get_environment("SHOT_SWINGS"))
	var tiles: Array[Image] = []
	var clock: float = 0.0
	var pressed: int = 0
	for age: String in _ages():
		while clock < float(age):
			if pressed < swings and clock >= float(pressed) * SWING_EVERY:
				hero.press(MotionInput.ATTACK)
				pressed += 1
			await get_tree().process_frame
			clock += get_process_delta_time()
		tiles.append(_whole())
	_save(tiles, "swings")
	band.queue_free()
	pass

# Has the leader, mounted, sweep at a foe standing beside the mount on its right, then on its
# left, and saves a sheet of each.
func _shoot_saddle(world: Overworld, spot: Vector3, eye: Camera3D) -> void:
	var hero: PlayerBody = world.player
	hero.safe_for(99999.0)
	hero.saddle(load(HORSE) as Beast)
	var band: EnemyGroup = await _band(world, hero, spot + Vector3.RIGHT * BESIDE)
	for side: float in [1.0, -1.0]:
		hero.global_position = spot
		hero.heading = Vector3.FORWARD
		hero.face(Vector3.FORWARD)
		hero.reset_physics_interpolation()
		band.foes[0].global_position = world.terrain.ground_at(spot + Vector3.RIGHT * BESIDE
				* side)
		band.foes[1].global_position = world.terrain.ground_at(spot + Vector3.BACK * 60.0)
		for foe: Foe in band.foes:
			foe.reset_physics_interpolation()
		eye.global_position = spot + Vector3(0.0, 4.0, 5.5)
		eye.look_at(spot + Vector3.UP * HIGH)
		await _frames(SETTLE)
		var tiles: Array[Image] = []
		var clock: float = 0.0
		var pressed: bool = false
		for age: String in _ages():
			while clock < float(age):
				if not pressed:
					hero.press(MotionInput.ATTACK)
					pressed = true
				await get_tree().process_frame
				clock += get_process_delta_time()
			tiles.append(_whole())
		_save(tiles, "saddle_%s" % ("right" if side > 0.0 else "left"))
		await _frames(SETTLE)
	hero.saddle(null)
	band.queue_free()
	pass

# Stands a band of two sturdy foes, hittable and stock-still: one at a place, one beside it.
func _band(world: Overworld, hero: PlayerBody, at: Vector3) -> EnemyGroup:
	var beast: Nightmare = load(BEAST) as Nightmare
	var pack: Encounter = Encounter.new()
	pack.foes.append(beast)
	pack.foes.append(beast)
	var band: EnemyGroup = EnemyGroup.new()
	band.key = &"look_band"
	band.encounter = pack
	world.add_child(band)
	band.global_position = at
	band.watch(hero)
	band.set_hittable(true)
	await _frames(6)
	band.set_physics_process(false)
	for index: int in range(band.foes.size()):
		var foe: Foe = band.foes[index]
		foe.set_hittable(true)
		foe.set_physics_process(false)
		foe.whole = STURDY
		foe.life = STURDY
		foe.global_position = world.terrain.ground_at(at + Vector3.RIGHT * FOES_APART
				* float(index))
		foe.reset_physics_interpolation()
	return band

# The ages asked for, or the usual ones.
func _ages() -> PackedStringArray:
	return (OS.get_environment("SHOT_AGES") if OS.has_environment("SHOT_AGES")
			else "0.06,0.16,0.3,0.5").split(",", false)

# Lays the pictures taken side by side on one sheet and saves it under a name.
func _save(tiles: Array[Image], called: String) -> void:
	var wide: int = tiles[0].get_width()
	var sheet: Image = Image.create(wide * tiles.size(), TILE.y, false, Image.FORMAT_RGB8)
	for index: int in range(tiles.size()):
		sheet.blit_rect(tiles[index], Rect2i(0, 0, wide, TILE.y), Vector2i(wide * index, 0))
	var path: String = OS.get_environment("SHOTS").path_join(called + ".png")
	sheet.save_png(path)
	print("SHOT %s at ages %s: %s" % [called, ", ".join(_ages()), path])
	pass

# Sets an effect off in the world at a point, sized and tinted as the run asks.
func _set_off(world: Overworld, scene: PackedScene, at: Vector3) -> Effect:
	var made: Effect = Effect.spawn(scene, world, at)
	if OS.has_environment("SHOT_REACH"):
		made.scale = Vector3.ONE * float(OS.get_environment("SHOT_REACH"))
	var named: String = OS.get_environment("SHOT_TINT") if OS.has_environment("SHOT_TINT") \
			else "regular"
	if named != "plain":
		var made_of: SpellElement = SpellElement.find(StringName(named))
		var rune: SpellElement = SpellPlan.RUNE
		made.heart(rune.core, rune.body, rune.shade)
		made.tint(made_of.core, made_of.body, made_of.shade, made_of.light)
	return made

# The whole picture on screen now, at half its size.
func _whole() -> Image:
	var whole: Image = get_viewport().get_texture().get_image()
	whole.convert(Image.FORMAT_RGB8)
	var wide: int = roundi(float(TILE.y) * float(whole.get_width()) / float(whole.get_height()))
	whole.resize(wide, TILE.y, Image.INTERPOLATE_LANCZOS)
	return whole

# The middle of the picture on screen now.
func _middle() -> Image:
	var whole: Image = get_viewport().get_texture().get_image()
	whole.convert(Image.FORMAT_RGB8)
	@warning_ignore("integer_division")
	var corner: Vector2i = (whole.get_size() - TILE) / 2
	return whole.get_region(Rect2i(corner, TILE))

# The point of the ground the effects are set off over.
func _spot(world: Overworld) -> Vector3:
	var asked: PackedStringArray = OS.get_environment("SHOT_AT").split(",", false)
	var flat: Vector2 = Vector2(float(asked[0]), float(asked[1])) if asked.size() == 2 \
			else Vector2(60.0, 70.0)
	return world.terrain.ground_at(Vector3(flat.x, 0.0, flat.y))

# Waits a number of frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().process_frame
	pass
