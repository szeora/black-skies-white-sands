class_name WebNode
extends RefCounted

# One node of the web of principia as it is laid out (TraitWeb): its key (stable, what a save
# keeps), its kind, the principium whose wedge it stands in (none for the Dream, two for a
# bridge's borders), where it stands on the web (`at`, inside the unit circle, the top at -y),
# the nodes it touches, and what taking it gives: a Trait, or, for an entry or a minor, an
# attribute or a pool (`boost`, `pool_gift`). `Kind` is never stored, so it may change freely.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Kind { START, ENTRY, MINOR, NOTABLE, GIFT, KEYSTONE, BRIDGE, DREAM }

# -------------------------------------------------------------------------------------------------

var key: StringName = &""
var kind: Kind = Kind.MINOR
var principium: Principium = null
var at: Vector2 = Vector2.ZERO
var links: Array[StringName] = []
var trait_given: WebTrait = null
var boost: Attributes = null
var pool_gift: Passive = null

# =================================================================================================
# METHODS
# =================================================================================================

# The node's name as the web reads it: its Trait's, or what a minor gives.
func title() -> String:
	if trait_given != null:
		return TranslationServer.translate(trait_given.display_name)
	match kind:
		Kind.START:
			return TranslationServer.translate("The Dream")
		Kind.ENTRY:
			return TranslationServer.translate("%s Entry") \
					% TranslationServer.translate(principium.display_name)
	return gift_text()

# What taking this node gives, in a few words: its Trait's rules, or the attribute or pool.
func gift_text() -> String:
	if trait_given != null:
		return TranslationServer.translate(trait_given.blurb)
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
		if pool_gift.guard_bonus > 0:
			parts.append(TranslationServer.translate("+%d Guard") % pool_gift.guard_bonus)
		if pool_gift.power_bonus > 0:
			parts.append(TranslationServer.translate("+%d Power") % pool_gift.power_bonus)
		if pool_gift.essence_bonus > 0:
			parts.append(TranslationServer.translate("+%d Essence") % pool_gift.essence_bonus)
	return ", ".join(parts)

# Whether this node costs a point to take: every one but a start.
func priced() -> bool:
	return kind != Kind.START
