class_name RulesText
extends RefCounted

# What a thing gives, written the way a card writes it, as BBCode in the player's language: the
# attributes it adds each behind a dot of its colour, a Passive or a Skill marked as what it is
# with its name in bold and what it does under it, every keyword marked (Glossary). The Party
# page's deck and cards and the new-game page's account of a choice are written by it, so the
# two never say one thing in two ways.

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

# An Action or a Skill as a card writes it: its Power, its name, and what it does.
static func action(deed: Action) -> String:
	return "%s  [b]%s[/b]\n%s" % [
			kind_mark(TranslationServer.translate("%d Power") % deed.cost),
			TranslationServer.translate(deed.display_name), Glossary.marked(deed.summary())]

# Everything a race gives: its Passives.
static func of_race(race: Race) -> String:
	var parts: PackedStringArray = []
	for rule: Passive in race.passives:
		parts.append(RulesText.passive(rule))
	return "\n\n".join(parts)

# Everything a class gives: the attributes it adds and its Skills.
static func of_class(kind: Vocation) -> String:
	var parts: PackedStringArray = [RulesText.gains(kind.modifiers)]
	for skill: Action in kind.skills:
		parts.append(RulesText.action(skill))
	return "\n\n".join(parts)

# Everything an archetype gives: the attributes it adds, its Passive when it has one, and its
# Skill.
static func of_archetype(path: Archetype) -> String:
	var parts: PackedStringArray = [RulesText.gains(path.bonus)]
	if path.passive != null:
		parts.append(RulesText.passive(path.passive))
	if path.skill != null:
		parts.append(RulesText.action(path.skill))
	return "\n\n".join(parts)
