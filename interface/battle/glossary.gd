class_name Glossary
extends RefCounted

# The keywords an action's card can name and what each one means, for the help boxes the battle
# shows beside the cards (BattleHud): every element and Condition under its own name and blurb
# (their resources hold the rule, so the box and the rule never disagree), the fundamentals, the
# four attributes, and the few rules a card leans on. A keyword is marked in bold, behind a dot of
# its own colour where it has one (an element's, a Condition's, an attribute's): the colour sits
# beside the word rather than in it, so it reads on the sky and on the sand alike. The texts of
# the pools, attributes and rules are placeholders written from GAME.md and KITS.md, for Roberto
# to replace.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const CONDITIONS: String = "res://characters/conditions/"
const NO_TINT: Color = Color.TRANSPARENT
const POOL_TINTS: Dictionary[String, Color] = {
	"Power": Palette.POWER, "Essence": Palette.ESSENCE, "Guard": Palette.GUARD,
	"Life": Palette.LIFE,
}
const RULES: Dictionary[String, String] = {
	"burst": "A fourth stack of an element bursts every stack of it at once, those there and "
			+ "those laid: a blow that grows faster than the stacks do, and the element's "
			+ "Condition at a level of that many. Bursting one earns a follow-up.",
	"Empowered": "An Action taken for as much Essence as it costs Power: its own empowered "
			+ "form, or half again as strong, laying a stack of an affinity.",
	"poise": "What a Nightmare's weaknesses wear down. At none it is Broken: it loses its next "
			+ "turn and takes half again the damage until then. Breaking one earns a follow-up.",
	"follow-up": "One more Action, once a turn, for an Action that bursts an element or Breaks "
			+ "a Nightmare.",
}
const POOLS: Dictionary[String, String] = {
	"Power": "Paid for every Action. Spent in a fight, restored only by Defend, an Action or "
			+ "an item, and half of what was lost after the fight.",
	"Essence": "Spent to empower an Action. Restored only by an Action or an item, and half of "
			+ "what was lost after the fight; whole again on a Rest.",
	"Guard": "Barriers against blows: each takes three quarters off one blow and is spent by it. "
			+ "Restored by Defend and Wards, and half of what was lost after the fight.",
	"Life": "At none, the bearer falls, out of the fight, and takes a Scar on a random "
			+ "attribute. Half of what was lost comes back after the fight.",
}
const ATTRIBUTES: Dictionary[String, String] = {
	"Strength": "Raises Life, and drives ferocity: the Actions it is named in.",
	"Dexterity": "Raises Guard, decides who acts first, and drives finesse: the Actions it is "
			+ "named in.",
	"Intellect": "Raises Power, and drives magic: the Actions it is named in.",
	"Psyche": "Raises Essence, and drives divinity: the Actions it is named in.",
}

# -------------------------------------------------------------------------------------------------

static var _entries: Dictionary[String, Dictionary] = {}
static var _pattern: RegEx = null

# =================================================================================================
# METHODS
# =================================================================================================

# Every keyword and what it means, gathered once: its text, the colour it is shown in, and what
# kind of thing it is (an Element, a Condition or a Rule).
static func entries() -> Dictionary[String, Dictionary]:
	if not _entries.is_empty():
		return _entries
	for key: StringName in Element.KEYS:
		var element: Element = Element.of(key)
		if element != null:
			_entries[element.display_name] = {"text": element.blurb, "kind": "Element",
					"tint": element.tint}
	for file: String in ResourceLoader.list_directory(CONDITIONS):
		var condition: Condition = load(CONDITIONS + file) as Condition \
				if file.ends_with(".tres") else null
		if condition != null and not condition.blurb.is_empty():
			_entries[condition.display_name] = {"text": condition.blurb, "kind": "Condition",
					"tint": condition.tint}
	for word: String in RULES:
		_entries[word] = {"text": RULES[word], "kind": "Rule", "tint": NO_TINT}
	for word: String in POOLS:
		_entries[word] = {"text": POOLS[word], "kind": "Pool", "tint": POOL_TINTS[word]}
	for kind: Attributes.Kind in Attributes.NAMES:
		var word: String = Attributes.NAMES[kind]
		_entries[word] = {"text": ATTRIBUTES[word], "kind": "Attribute",
				"tint": Attributes.TINTS[kind]}
	return _entries

# The keywords a text names, each once, in the order it first names them.
static func found_in(text: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for hit: RegExMatch in Glossary._keywords().search_all(text):
		if not found.has(hit.get_string()):
			found.append(hit.get_string())
	return found

# A text with every keyword in it marked, as BBCode: bold, behind a dot of its colour.
static func marked(text: String) -> String:
	var shown: String = ""
	var from: int = 0
	var known: Dictionary[String, Dictionary] = Glossary.entries()
	for hit: RegExMatch in Glossary._keywords().search_all(text):
		var word: String = hit.get_string()
		shown += text.substr(from, hit.get_start() - from)
		shown += Widgets.keyword_code(word, known[word]["tint"])
		from = hit.get_end()
	return shown + text.substr(from)

# =================================================================================================
# OPERATIONS
# =================================================================================================

# One pattern matching any keyword as a whole word, the longest first, so "Iron Body" wins over
# a shorter name inside it.
static func _keywords() -> RegEx:
	if _pattern != null:
		return _pattern
	var words: Array[String] = []
	words.assign(Glossary.entries().keys())
	words.sort_custom(func(first: String, second: String) -> bool:
			return first.length() > second.length())
	var escaped: PackedStringArray = []
	for word: String in words:
		escaped.append(word.replace("'", "\\'"))
	_pattern = RegEx.create_from_string("\\b(%s)\\b" % "|".join(escaped))
	return _pattern
