class_name ElementBurst
extends RefCounted

# One burst an Action sets off on one target: which element, how many stacks it burst, what it
# deals or heals before Guard, and which burst of that Action on that target it was (0 the first).

# =================================================================================================
# ELEMENTS
# =================================================================================================

var key: StringName = &""
var stacks: int = 0
var amount: int = 0
var chained: int = 0
