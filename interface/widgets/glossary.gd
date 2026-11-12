class_name Glossary
extends RefCounted

# The keywords a card can name and what each one means: Life, Energy and the four attributes.
# A keyword is marked in bold, behind a dot of its own colour: the colour sits beside the word
# rather than in it, so it reads on the sky and on the sand alike. The texts are placeholders
# for Roberto to replace.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const POOLS: Dictionary[String, String] = {
	"Life": "At none, the bearer falls. Half of what a fight took comes back once it is won, "
			+ "and all of it on a Rest.",
	"Energy": "Charges that pay for a burst of movement, a dash or a jump in the air, and "
			+ "come back by themselves.",
}
const POOL_TINTS: Dictionary[String, Color] = {
	"Life": Palette.LIFE, "Energy": Palette.ENERGY,
}

# -------------------------------------------------------------------------------------------------

static var _entries: Dictionary[String, Dictionary] = {}
static var _pattern: RegEx = null

# =================================================================================================
# METHODS
# =================================================================================================

# Every keyword and what it means, gathered once: its text, the colour it is shown in, and what
# kind of thing it is (a Pool or an Attribute).
static func entries() -> Dictionary[String, Dictionary]:
	if not _entries.is_empty():
		return _entries
	for word: String in POOLS:
		_entries[word] = {"text": POOLS[word], "kind": "Pool", "tint": POOL_TINTS[word]}
	for kind: Attributes.Kind in Attributes.NAMES:
		var word: String = Attributes.NAMES[kind]
		_entries[word] = {"text": Attributes.BLURBS[kind], "kind": "Attribute",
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

# One pattern matching any keyword as a whole word, the longest first.
static func _keywords() -> RegEx:
	if _pattern != null:
		return _pattern
	var words: Array[String] = []
	words.assign(Glossary.entries().keys())
	words.sort_custom(func(first: String, second: String) -> bool:
			return first.length() > second.length())
	_pattern = RegEx.create_from_string("\\b(%s)\\b" % "|".join(words))
	return _pattern
