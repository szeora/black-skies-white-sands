class_name ElementBrew
extends RefCounted

# What one dose of an element comes to on one unit, as ElementReactions.brew() works it out: the
# stacks each element gains or loses, the burst of damage a reaction sets off, and the names of
# the reactions that fired.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var changes: Dictionary[StringName, int] = {}
var burst: int = 0
var notes: PackedStringArray = []
