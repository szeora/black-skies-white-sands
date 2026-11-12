class_name PhaseForm
extends SpellPhase

# How a spell that is a bolt comes to be: made at the hand, as fast, as large and as wide as
# the rule says, cutting wind-ups short or passing through what it strikes, alone or as
# several spread apart (`fan`, each landing this phase's share and carrying the steps that
# follow). It only makes the bolt; what sends it is the next phase's. Its share stays with
# the bolt for everything it does after.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var birth: float = 0.1
@export var speed: float = 1.0
@export var size: float = 1.0
@export var wide: float = 1.0
@export var breaks: bool = false
@export var pierces: bool = false
@export var fan: int = 1
@export var spread: float = 18.0

var _clock: float = 0.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Shapes the bolt, and makes the others of a fan beside it.
func begin(body: Node3D) -> void:
	var bolt: SpellBody = body as SpellBody
	_clock = 0.0
	bolt.speed = SpellBody.SPEED * speed
	bolt.box = Vector3(SpellBody.BOX.x * size * wide, SpellBody.BOX.y * size,
			SpellBody.BOX.z * size)
	bolt.shape.scale = Vector3(bolt.shape.scale.x * size * wide, bolt.shape.scale.y * size,
			bolt.shape.scale.z * size)
	bolt.breaks = breaks
	bolt.pierces = pierces
	bolt.lesser *= share
	for one: int in range(1, fan):
		var side: float = 1.0 if one % 2 == 1 else -1.0
		var made: SpellBody = bolt.twin(side * spread * ceilf(float(one) / 2.0), 1.0)
		made.shape.scale = bolt.shape.scale
	pass

# Over once the bolt has stood at the hand its moment.
func tick(_body: Node3D, delta: float) -> bool:
	_clock += delta
	return _clock >= birth
