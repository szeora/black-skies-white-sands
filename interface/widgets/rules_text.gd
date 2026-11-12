class_name RulesText
extends RefCounted

# What a thing gives, written the way a card writes it, as BBCode in the player's language: the
# attributes it adds each behind a dot of its colour, a Passive or a skill marked as what it is
# with its name in bold and what it does under it, every keyword marked (Glossary). The Party
# page, the web of principia and the new-game page's account of a choice are written by it,
# so they never say one thing in two ways.

# =================================================================================================
# METHODS
# =================================================================================================

# A small word in capitals saying what kind of thing follows, as a card's ledger does.
static func kind_mark(word: String) -> String:
	return "[font_size=%d]%s[/font_size]" % [SkinMaker.LABEL_SIZE, word.to_upper()]

# The attributes something adds, each in its colour, or a line saying it adds none.
static func gains(score: Attributes) -> String:
	var marks: PackedStringArray = []
	if score != null:
		for kind: Attributes.Kind in Attributes.NAMES:
			if score.value(kind) != 0:
				marks.append(Widgets.keyword_code("%+d %s" % [score.value(kind),
						TranslationServer.translate(Attributes.TAGS[kind])],
						Attributes.TINTS[kind]))
	return "  ".join(marks) if not marks.is_empty() \
			else "[i]%s[/i]" % TranslationServer.translate("No attributes")

# A Passive as a card writes it: marked as one, its name, and what it does.
static func passive(rule: Passive) -> String:
	return "%s  [b]%s[/b]\n%s" % [kind_mark(TranslationServer.translate("Passive")),
			TranslationServer.translate(rule.display_name),
			Glossary.marked(TranslationServer.translate(rule.blurb))]

# A skill of the tree as a card writes it: what kind of skill it is, its name, and what it
# does.
static func skill(given: Skill) -> String:
	return "%s  [b]%s[/b]\n%s" % [
			kind_mark(TranslationServer.translate(Skill.KINDS[given.kind])),
			TranslationServer.translate(given.display_name),
			Glossary.marked(TranslationServer.translate(given.blurb))]

# What an attribute raises.
static func of_attribute(kind: Attributes.Kind) -> String:
	return Glossary.marked(TranslationServer.translate(Attributes.BLURBS[kind]))
