class_name MenuEntry
extends RefCounted

# One thing a page of the battle menu offers: an action, or the Item with the article it would use
# (`option`), and the words its card is written with.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var action: Action = null
var option: StringName = &""
var title: String = ""
var aim: String = ""
var does: String = ""
var flavour: String = ""

# =================================================================================================
# METHODS
# =================================================================================================

# The entry for an Action or a Skill.
static func of_action(what: Action) -> MenuEntry:
	var made: MenuEntry = MenuEntry.new()
	made.action = what
	made.title = what.display_name
	made.aim = what.aim_text()
	made.does = what.summary()
	made.flavour = what.blurb
	return made

# The entry for using one article from the bag: aimed and worded as the article's own effect is,
# or as a drink for an ally.
static func of_item(use: Action, item: Item) -> MenuEntry:
	var made: MenuEntry = MenuEntry.new()
	var effect: Ability = Use.effect_of(item)
	made.action = use
	made.option = StringName(item.article.resource_path)
	made.title = item.title()
	made.aim = effect.aim_text() if effect != null else use.aim_text()
	made.does = effect.summary() if effect != null else use.blurb
	made.flavour = item.article.blurb
	return made
