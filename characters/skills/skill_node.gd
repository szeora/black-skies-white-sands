class_name SkillNode
extends RefCounted

# One node of the tree of skills as it is laid out (SkillTree): its key (stable, what a save
# keeps), its kind, the principium whose wedge it stands in (none for the Dream, the left one
# of a bridge's two), where it stands on the tree (`at`, inside the unit circle, the top at
# -y), the nodes it touches, and what taking it gives: a Skill, or, for an entry or a node
# between skills, an attribute or what one raises (`boost`, `pool_gift`). `Kind` is never
# stored, so it may change freely.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Kind { START, ENTRY, MINOR, SKILL, BRIDGE, DREAM }

# -------------------------------------------------------------------------------------------------

var key: StringName = &""
var kind: Kind = Kind.MINOR
var principium: Principium = null
var at: Vector2 = Vector2.ZERO
var links: Array[StringName] = []
var skill: Skill = null
var boost: Attributes = null
var pool_gift: Passive = null

# =================================================================================================
# METHODS
# =================================================================================================

# The node's name as the tree reads it: its skill's, or what an attribute node gives.
func title() -> String:
	if skill != null:
		return TranslationServer.translate(skill.display_name)
	match kind:
		Kind.START:
			return TranslationServer.translate("The Dream")
		Kind.ENTRY:
			return TranslationServer.translate("%s Entry") \
					% TranslationServer.translate(principium.display_name)
	return gift_text()

# What taking this node gives, in a few words: its skill's words, or the attribute, Life or
# Energy.
func gift_text() -> String:
	if skill != null:
		return TranslationServer.translate(skill.blurb)
	var parts: PackedStringArray = []
	if boost != null:
		for kind_of: Attributes.Kind in Attributes.NAMES:
			if boost.value(kind_of) > 0:
				parts.append("+%d %s" % [boost.value(kind_of),
						TranslationServer.translate(Attributes.NAMES[kind_of])])
	if pool_gift != null:
		if pool_gift.life_share > 0.0:
			parts.append(TranslationServer.translate("+%d%% Life") \
					% roundi(pool_gift.life_share * 100.0))
		if pool_gift.energy_bonus > 0:
			parts.append(TranslationServer.translate("+%d Energy") % pool_gift.energy_bonus)
	return ", ".join(parts)

# What kind of thing the node gives, as a word: its skill's kind, or an attribute.
func kind_name() -> String:
	if skill != null:
		return Skill.KINDS[skill.kind]
	return "Start" if kind == Kind.START else "Attribute"

# Whether this node costs anything to take: every one but a start.
func priced() -> bool:
	return kind != Kind.START
