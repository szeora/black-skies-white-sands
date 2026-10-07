class_name Item
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var article: Article = null
@export var tier: int = 1
@export var count: int = 1

# =================================================================================================
# METHODS
# =================================================================================================

# One stack of an article at a tier and a count.
static func of(what: Article, at: int = 1, many: int = 1) -> Item:
	var made: Item = Item.new()
	made.article = what
	made.tier = at
	made.count = many
	return made

# The stack as a save keeps it: its article's key (SaveKeys), its tier and its count.
func packed() -> Dictionary:
	return {"article": SaveKeys.key_of(article), "tier": tier, "count": count}

# A stack from what a save kept of it, or null when it is not one or its article is gone.
static func unpacked(raw: Variant) -> Item:
	if not raw is Dictionary:
		return null
	var entry: Dictionary = raw as Dictionary
	var what: Article = SaveKeys.find(SaveKeys.Kind.ARTICLE, str(entry.get("article", ""))) \
			as Article
	if what == null:
		return null
	return Item.of(what, int(entry.get("tier", 1)), int(entry.get("count", 1)))

# -------------------------------------------------------------------------------------------------

# Which equipment slot this fills, from the article under it.
func slot() -> Article.Slot:
	return article.slot() if article != null else Article.Slot.NONE

# What the item reads as: its name, its tier as a plus, and its count.
func title() -> String:
	var called: String = tr(article.display_name) if article != null else tr("Nothing")
	if tier > 1:
		called += " +%d" % (tier - 1)
	if count > 1:
		called += " ×%d" % count
	return called

# Whether two items are the same article at the same tier, so they may stack.
func same(other: Item) -> bool:
	return other != null and other.article == article and other.tier == tier
