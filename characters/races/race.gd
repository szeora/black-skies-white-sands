class_name Race
extends Resource

# Where a Character comes from (GAME.md, Races): one Action, one Spell and one Defiance of its
# own, each costing 1 of its pool.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var immortal: bool = false

# -------------------------------------------------------------------------------------------------

@export var action: Action = null
@export var spell: Action = null
@export var defiance: Action = null
