class_name Inventory
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var currency: int = 0
@export var items: Array[Item] = []

# =================================================================================================
# METHODS
# =================================================================================================

# Puts new articles in the bag, stacking what stacks and making one entry each for the rest.
func add(what: Article, tier: int = 1, many: int = 1) -> void:
	if what == null or many <= 0:
		return
	if what.stacks():
		stow(Item.of(what, tier, many))
		return
	for index: int in range(many):
		items.append(Item.of(what, tier))
	pass

# Puts an existing item back, merging it into a matching stack when it stacks.
func stow(item: Item) -> void:
	if item == null:
		return
	if item.article.stacks():
		for one: Item in items:
			if one.same(item):
				one.count += item.count
				return
	items.append(item)
	pass

# Takes some of an item out and hands back what left the bag, or null if it was not there.
func remove(item: Item, many: int = 1) -> Item:
	if not items.has(item) or many <= 0:
		return null
	if item.count <= many:
		items.erase(item)
		return item
	item.count -= many
	return Item.of(item.article, item.tier, many)

# How many of an article the bag holds, counting stacks.
func holds(what: Article) -> int:
	var total: int = 0
	for one: Item in items:
		if one.article == what:
			total += one.count
	return total

# Every item in the bag that fills one slot.
func fitting(slot: Article.Slot) -> Array[Item]:
	var found: Array[Item] = []
	for one: Item in items:
		if one.slot() == slot:
			found.append(one)
	return found

# Every item in the bag of one category, as Article.category() names them.
func of_category(called: String) -> Array[Item]:
	var found: Array[Item] = []
	for one: Item in items:
		if one.article.category() == called:
			found.append(one)
	return found

# -------------------------------------------------------------------------------------------------

# Adds Sora to the purse, ignoring a negative amount.
func earn(amount: int) -> void:
	currency += maxi(amount, 0)
	pass

# Spends Sora if the purse covers it, and refuses otherwise.
func pay(amount: int) -> bool:
	if amount > currency:
		return false
	currency -= amount
	return true
