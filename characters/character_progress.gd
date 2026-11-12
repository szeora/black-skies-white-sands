class_name CharacterProgress
extends RefCounted

# What a run changes on a Character, which is all a save keeps of one: whether they march, their
# level and the nodes of the web they took with it (by their keys, TraitWeb), what the last fights
# left of their four pools, their scars and the rings they wear. Everything else (who they are,
# their Identity) comes back from their authored template (Character.template()) when the save
# is loaded, so an edit to a template reaches every journey. The Dreamer keeps beside it what New
# Game chose: the name, the face, the gender, the race and the starting attributes. The authored
# resources are named by their keys (SaveKeys), never by their paths. This is the one list of
# what progress is: a new thing a run changes on a Character is added here, once, or a save loses
# it.

# =================================================================================================
# METHODS
# =================================================================================================

# A Character's progress as a plain dictionary ready for JSON.
static func pack(one: Character) -> Dictionary:
	var marks: Array = []
	for scar: Scar in one.scars:
		marks.append({"name": scar.display_name, "attribute": int(scar.attribute)})
	var nodes: Array = []
	for key: StringName in one.taken:
		nodes.append(String(key))
	var worn: Array = []
	for ring: Item in one.rings:
		worn.append(ring.packed())
	var held: Variant = null
	if one.weapon != null:
		held = one.weapon.packed()
	var packed: Dictionary = {
		"id": String(one.id),
		"party": one.in_party,
		"level": one.level,
		"lost": [one.life_lost, one.guard_lost, one.power_lost, one.essence_lost],
		"scars": marks,
		"taken": nodes,
		"rings": worn,
		"weapon": held,
	}
	if one.immortal():
		var start: Attributes = one.base if one.base != null else Attributes.new()
		packed["name"] = one.display_name
		packed["face"] = SaveKeys.key_of(one.portrait)
		packed["gender"] = one.gender
		packed["race"] = SaveKeys.key_of(one.race)
		packed["base"] = [start.strength, start.dexterity, start.intellect, start.psyche]
	return packed

# A Character rebuilt from a save's progress: from their template, or, for the Dreamer, from the
# Dreamer's template and what New Game chose; null when their template is gone. Nodes of the web
# it no longer has are dropped, and so their points come back.
static func unpack(raw: Dictionary) -> Character:
	var id: StringName = StringName(str(raw.get("id", "")))
	var made: Character = null
	if raw.has("race"):
		var gender: Character.Gender = clampi(int(raw.get("gender", Character.Gender.FEMALE)), 0,
				Character.Gender.size() - 1) as Character.Gender
		made = Character.dreamer(str(raw.get("name", "")), SaveKeys.find(
				SaveKeys.Kind.PORTRAIT, str(raw.get("face", ""))) as Texture2D, gender, null)
		var born: Race = SaveKeys.find(SaveKeys.Kind.RACE, str(raw.get("race", ""))) as Race
		if born != null:
			made.race = born
		var start: Array = raw.get("base", []) as Array
		if start != null and start.size() == 4:
			made.base = Attributes.rolled(int(start[0]), int(start[1]), int(start[2]),
					int(start[3]))
	else:
		var template: Character = Character.template(id)
		if template == null:
			return null
		made = template.copied()
	made.in_party = bool(raw.get("party", false))
	made.level = clampi(int(raw.get("level", 0)), 0, Character.LEVEL_CAP)
	var nodes: Array[StringName] = []
	for key: Variant in raw.get("taken", []):
		var named: StringName = StringName(str(key))
		if TraitWeb.node(named) != null and not nodes.has(named):
			nodes.append(named)
	made.taken = nodes
	var worn: Array[Item] = []
	for entry: Variant in raw.get("rings", []) as Array:
		var item: Item = Item.unpacked(entry)
		if item != null and worn.size() < Character.RING_SLOTS:
			worn.append(item)
	made.rings = worn
	made.weapon = Item.unpacked(raw.get("weapon", null))
	var marks: Array[Scar] = []
	for entry: Variant in raw.get("scars", []):
		var mark: Dictionary = entry as Dictionary
		marks.append(Scar.taken(str(mark.get("name", "Wound")),
				int(mark.get("attribute", 0)) as Attributes.Kind))
	made.scars = marks
	var lost: Array = raw.get("lost", [0, 0, 0, 0]) as Array
	if lost != null and lost.size() == 4:
		made.life_lost = int(lost[0])
		made.guard_lost = int(lost[1])
		made.power_lost = int(lost[2])
		made.essence_lost = int(lost[3])
		for pool: Vitals.Pool in [Vitals.Pool.LIFE, Vitals.Pool.GUARD, Vitals.Pool.POWER,
				Vitals.Pool.ESSENCE]:
			made.set_pool_lost(pool, made.pool_lost(pool))
	return made

# A Character's progress as a save of version 10 kept it, its resources named by their paths,
# carried forward to their keys.
static func carried_forward(raw: Dictionary) -> Dictionary:
	var carried: Dictionary = raw.duplicate(true)
	var paths: Array = []
	for path: Variant in raw.get("archetypes", []):
		paths.append(SaveKeys.key_of_path(str(path)))
	carried["archetypes"] = paths
	for field: String in ["vocation", "race", "face"]:
		if carried.has(field):
			carried[field] = SaveKeys.key_of_path(str(carried[field]))
	carried["rings"] = carried_items(raw.get("rings", []))
	return carried

# A Character's progress as a save of version 11 kept it, with a class, archetypes and a level
# from 1, carried to Identities: the class, the archetypes and the points they bought are gone,
# the level is one lower (levels begin at 0 now), nothing is taken on the web, and the Life and
# Essence still down are kept as what those pools lost.
static func carried_to_identities(raw: Dictionary) -> Dictionary:
	var carried: Dictionary = raw.duplicate(true)
	for field: String in ["vocation", "archetypes", "traits", "points", "origin", "hurt",
			"strain"]:
		carried.erase(field)
	carried["level"] = maxi(int(raw.get("level", 1)) - 1, 0)
	carried["taken"] = []
	carried["lost"] = [int(raw.get("hurt", 0)), 0, 0, int(raw.get("strain", 0))]
	return carried

# Stacks of items as a save of version 10 kept them, each article named by its path, carried
# forward to their keys.
static func carried_items(raw: Variant) -> Array:
	var carried: Array = []
	if not raw is Array:
		return carried
	for entry: Variant in raw as Array:
		if entry is Dictionary:
			var stack: Dictionary = (entry as Dictionary).duplicate()
			stack["article"] = SaveKeys.key_of_path(str(stack.get("path", "")))
			stack.erase("path")
			carried.append(stack)
		else:
			carried.append(entry)
	return carried
