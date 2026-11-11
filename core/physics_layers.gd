class_name PhysicsLayers
extends RefCounted

# The physics layers named in project.godot, as bits for collision layers, masks and queries, so
# every script that asks the physics world a question uses the same names.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const WORLD: int = 1
const COMMANDER: int = 2
const ROAMERS: int = 4
const FOLLOWERS: int = 8
const BARRIERS: int = 16
const GROUND: int = 32
const PARTY_HURT: int = 64
const FOE_HURT: int = 128
