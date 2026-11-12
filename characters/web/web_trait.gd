class_name WebTrait
extends Resource

# One Trait of the web of principia (SOURCE.md, The ten principia): its name and its words, and
# what it gives — a passive (its numbers, or a rule of its own), a new Action (a gift), or both;
# and, for a mage, what it changes about their spells (`spell_modifier`).
# A gift may bring a feature (`brings`: a Body or a Stance); a Trait that needs a feature names
# it (`needs`), and does nothing without that feature's gift; one that is a form of a feature
# (`form_of`) excludes the other forms of it. The web lays the Traits out (TraitWeb); a Trait
# knows nothing of where it stands.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var key: StringName = &""
@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var passive: Passive = null
@export var grants: Action = null
@export var spell_modifier: SpellModifier = null
@export var brings: StringName = &""
@export var needs: Array[StringName] = []
@export var form_of: StringName = &""
