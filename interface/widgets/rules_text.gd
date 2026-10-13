class_name RulesText
extends RefCounted

# What a thing gives, written the way a card writes it, as BBCode in the player's language: the
# attributes it adds each behind a dot of its colour, a Passive, an Action or a Trait marked as
# what it is with its name in bold and what it does under it, every keyword marked (Glossary).
# The Party page, the web of principia and the new-game page's account of a choice are written
# by it, so they never say one thing in two ways.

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

# An Action as a card writes it: its Power and its form, its name, and what it does.
static func action(deed: Action) -> String:
	var mark: String = TranslationServer.translate("%d Power") % deed.cost
	if deed is Ability:
		mark += " · " + TranslationServer.translate(Action.FORMS[deed.form])
	return "%s  [b]%s[/b]\n%s" % [kind_mark(mark), TranslationServer.translate(deed.display_name),
			Glossary.marked(deed.summary())]

# A Trait of the web as a card writes it: what kind of node it is, its name, and what it does.
static func web_trait(given: WebTrait, kind: String) -> String:
	return "%s  [b]%s[/b]\n%s" % [kind_mark(TranslationServer.translate(kind)),
			TranslationServer.translate(given.display_name),
			Glossary.marked(TranslationServer.translate(given.blurb))]

# Everything an Identity is: its affinities, its Passive and its Actions.
static func of_identity(one: Character) -> String:
	var parts: PackedStringArray = [RulesText.affinities(one)]
	if one.identity_passive != null:
		parts.append(RulesText.passive(one.identity_passive))
	for deed: Action in one.identity_actions:
		parts.append(RulesText.action(deed))
	return "\n\n".join(parts)

# A Character's two affinities, each in its element's colour.
static func affinities(one: Character) -> String:
	var marks: PackedStringArray = []
	for key: StringName in one.affinities:
		var kind: Element = Element.of(key)
		if kind != null:
			marks.append(Widgets.keyword_code(TranslationServer.translate(kind.display_name),
					kind.tint))
	return "%s  %s" % [kind_mark(TranslationServer.translate("Affinities")),
			"  ".join(marks)]

# What an attribute raises, as SOURCE.md says it.
static func of_attribute(kind: Attributes.Kind) -> String:
	return Glossary.marked(TranslationServer.translate(Attributes.BLURBS[kind]))
