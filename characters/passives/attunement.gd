class_name Attunement
extends Passive

# =================================================================================================
# HOOKS
# =================================================================================================

# Offers every element on any spell, so the caster picks one.
func options(_bearer: Entity, deed: Action) -> Array[StringName]:
	return Element.KEYS.duplicate() if deed != null and deed.spell else []

# Imbues the spell with the chosen element, unless the spell already offers elements itself.
func apply_rider(bearer: Entity, made: Outcome, battle: Battle) -> void:
	var element: Element = Element.of(made.order.option)
	if element == null or not made.order.action.spell:
		return
	elif made.order.action.choices(bearer).has(made.order.option):
		return
	element.add_element(bearer, made, battle)
	pass
