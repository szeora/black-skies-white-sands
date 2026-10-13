class_name CharacterProgress
extends RefCounted

# What a run changes on a Character, which is all a save keeps of one: whether they march, their
# level and the points and traits it bought, the archetypes they took (and the class, chosen again
# at rebirth), the Life and Essence they are down, their scars and the rings they wear. Everything
# else (who they are, their kit, their base attributes) comes back from their authored template
# (Character.template()) when the save is loaded, so an edit to a template reaches every journey.
# The Dreamer has no template, and keeps beside it what New Game chose: the name, the face, the
# gender, the race and the class they began as (`origin`, which their star keeps the tint of; a
# save from before it was kept takes the class it has). Anyone else began as their template says.
# The authored resources are named by their keys (SaveKeys), never by their
# paths. This is the one list of what progress is: a new thing a run changes on a Character is
# added here, once, or a save loses it.

# =================================================================================================
# METHODS
# =================================================================================================

# A Character's progress as a plain dictionary ready for JSON.
static func pack(one: Character) -> Dictionary:
	var marks: Array = []
	for scar: Scar in one.scars:
		marks.append({"name": scar.display_name, "attribute": int(scar.attribute)})
	var paths: Array = []
	for path: Archetype in one.archetypes:
		paths.append(SaveKeys.key_of(path))
	var picks: Array = []
	for pick: Trait in one.traits:
		picks.append(String(pick.key))
	var worn: Array = []
	for ring: Item in one.rings:
		worn.append(ring.packed())
	var spent: Array = [0, 0, 0, 0] if one.points == null else [one.points.strength,
			one.points.dexterity, one.points.intellect, one.points.psyche]
	var packed: Dictionary = {
		"id": String(one.id),
		"party": one.in_party,
		"level": one.level,
		"lost": [one.life_lost, one.guard_lost, one.power_lost, one.essence_lost],
		"scars": marks,
		"archetypes": paths,
		"traits": picks,
		"points": spent,
		"rings": worn,
		"vocation": SaveKeys.key_of(one.vocation),
	}
	if one.immortal():
		packed["name"] = one.display_name
		packed["face"] = SaveKeys.key_of(one.portrait)
		packed["gender"] = one.gender
		packed["race"] = SaveKeys.key_of(one.race)
		packed["origin"] = SaveKeys.key_of(one.starting_class())
	return packed

# A Character rebuilt from a save's progress: from their template, or, for the Dreamer, from what
# New Game chose; null when their template is gone.
static func unpack(raw: Dictionary) -> Character:
	var id: StringName = StringName(str(raw.get("id", "")))
	var made: Character = null
	if raw.has("race"):
		made = Character.new()
		made.id = id
		made.display_name = str(raw.get("name", ""))
		made.cognomen = Character.DREAMER_COGNOMEN
		made.portrait = SaveKeys.find(SaveKeys.Kind.PORTRAIT, str(raw.get("face", ""))) \
				as Texture2D
		made.gender = clampi(int(raw.get("gender", Character.Gender.FEMALE)), 0,
				Character.Gender.size() - 1) as Character.Gender
		made.race = SaveKeys.find(SaveKeys.Kind.RACE, str(raw.get("race", ""))) as Race
		made.tree = load(Character.DREAMER_TREE) as TraitTree
	else:
		var template: Character = Character.template(id)
		if template == null:
			return null
		made = template.copied()
		made.starting_vocation = template.vocation
	made.in_party = bool(raw.get("party", false))
	made.level = int(raw.get("level", 1))
	var lost: Array = raw.get("lost", [0, 0, 0, 0]) as Array
	if lost != null and lost.size() == 4:
		made.life_lost = int(lost[0])
		made.guard_lost = int(lost[1])
		made.power_lost = int(lost[2])
		made.essence_lost = int(lost[3])
	var paths: Array[Archetype] = []
	for key: Variant in raw.get("archetypes", []):
		var one: Archetype = SaveKeys.find(SaveKeys.Kind.ARCHETYPE, str(key)) as Archetype
		if one != null:
			paths.append(one)
	made.archetypes = paths
	var picks: Array[Trait] = []
	for key: Variant in raw.get("traits", []):
		var one: Trait = made.tree.find(StringName(str(key))) if made.tree != null else null
		if one != null:
			picks.append(one)
	made.traits = picks
	var kind: Vocation = SaveKeys.find(SaveKeys.Kind.VOCATION, str(raw.get("vocation", ""))) \
			as Vocation
	if kind != null:
		made.vocation = kind
	if raw.has("race"):
		var began: Vocation = SaveKeys.find(SaveKeys.Kind.VOCATION,
				str(raw.get("origin", ""))) as Vocation
		made.starting_vocation = began if began != null else made.vocation
	var worn: Array[Item] = []
	for entry: Variant in raw.get("rings", []) as Array:
		var item: Item = Item.unpacked(entry)
		if item != null and worn.size() < Character.RING_SLOTS:
			worn.append(item)
	made.rings = worn
	var spent: Array = raw.get("points", [0, 0, 0, 0]) as Array
	if spent != null and spent.size() == 4:
		made.points = Attributes.rolled(int(spent[0]), int(spent[1]), int(spent[2]),
				int(spent[3]))
	var marks: Array[Scar] = []
	for entry: Variant in raw.get("scars", []):
		var mark: Dictionary = entry as Dictionary
		marks.append(Scar.taken(str(mark.get("name", "Wound")),
				int(mark.get("attribute", 0)) as Attributes.Kind))
	made.scars = marks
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
