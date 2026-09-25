class_name BranchPattern
extends RefCounted

# The shape lightning leaves where it strikes (a Lichtenberg figure): a channel that wanders as it
# goes, forking into thinner channels that fork in turn, each narrowing toward its tip, and all of
# them curling steadily one way if `curl` says so, so a figure grown out from a point swirls round
# it. It is laid out once from a seed, as straight pieces, and then painted into a field of the
# map as life: full down the middle of every channel, fading along it toward its tip, with a thin
# halo of a little life round it. BranchingGrowth grows the grass spreading from the Tower with it.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var step: float = 1.5
var wander: float = 0.35
var pull: float = 0.2
var fork_chance: float = 0.16
var fork_turn: Vector2 = Vector2(0.35, 0.95)
var forks_deep: int = 4
var fork_length: Vector2 = Vector2(0.3, 0.7)
var fork_width: float = 0.6
var curl: float = 0.0

# -------------------------------------------------------------------------------------------------

var ends: PackedVector4Array = PackedVector4Array()
var widths: PackedVector2Array = PackedVector2Array()
var lives: PackedVector2Array = PackedVector2Array()

# =================================================================================================
# METHODS
# =================================================================================================

# Grows one channel from a spot the way it heads, with all its forks: `width` metres across at
# its root, narrowing to a third of that at its tip, and its life running from `life.x` at the
# root to `life.y` at the tip.
func grow(start: Vector2, heading: Vector2, length: float, width: float, life: Vector2,
		rolls: RandomNumberGenerator) -> void:
	var waiting: Array[Dictionary] = [{"from": start, "way": heading.normalized(),
			"length": length, "width": width, "life": life, "depth": 0}]
	while not waiting.is_empty():
		var channel: Dictionary = waiting.pop_back()
		_grow_channel(channel, waiting, rolls)
	pass

# Paints the pattern into a field of the map, one number a pixel, `size` pixels across with the
# first pixel's middle at `corner` and `pixel` metres between them, keeping the greater of what is
# there and the pattern's life; the `halo` metres round every channel get `halo_share` of its life.
func paint(field: PackedFloat32Array, size: Vector2i, corner: Vector2, pixel: float, halo: float,
		halo_share: float) -> void:
	for index: int in range(ends.size()):
		var piece: Vector4 = ends[index]
		var from: Vector2 = Vector2(piece.x, piece.y)
		var to: Vector2 = Vector2(piece.z, piece.w)
		var width: Vector2 = widths[index]
		var life: Vector2 = lives[index]
		var reach: float = maxf(width.x, width.y) * 0.5 + halo
		var margin: Vector2 = Vector2.ONE * reach
		var low: Vector2i = Vector2i(((from.min(to) - margin - corner) / pixel).floor())
		var high: Vector2i = Vector2i(((from.max(to) + margin - corner) / pixel).ceil())
		low = low.clamp(Vector2i.ZERO, size - Vector2i.ONE)
		high = high.clamp(Vector2i.ZERO, size - Vector2i.ONE)
		var along: Vector2 = to - from
		var span: float = maxf(along.length_squared(), 0.0001)
		for row: int in range(low.y, high.y + 1):
			for column: int in range(low.x, high.x + 1):
				var spot: Vector2 = corner + Vector2(float(column), float(row)) * pixel
				var share: float = clampf((spot - from).dot(along) / span, 0.0, 1.0)
				var gap: float = spot.distance_to(from + along * share)
				var half: float = lerpf(width.x, width.y, share) * 0.5
				var alive: float = lerpf(life.x, life.y, share)
				var value: float = maxf(alive * (1.0 - smoothstep(half * 0.5, half, gap)),
						alive * halo_share * (1.0 - smoothstep(half, half + halo, gap)))
				var at: int = row * size.x + column
				if value > field[at]:
					field[at] = value
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Walks one channel out step by step, wandering about its heading and pulled back toward it (the
# heading itself turning by `curl` a metre), and queues a fork now and then, turned off to one side
# and shorter, thinner and a little less alive.
func _grow_channel(channel: Dictionary, waiting: Array[Dictionary],
		rolls: RandomNumberGenerator) -> void:
	var at: Vector2 = channel["from"]
	var heading: Vector2 = channel["way"]
	var way: Vector2 = heading
	var length: float = channel["length"]
	var width: float = channel["width"]
	var life: Vector2 = channel["life"]
	var depth: int = channel["depth"]
	var travelled: float = 0.0
	while travelled < length:
		var stride: float = minf(step * rolls.randf_range(0.6, 1.4), length - travelled)
		heading = heading.rotated(curl * stride)
		var turn: float = rolls.randfn(0.0, wander) + way.angle_to(heading) * pull
		way = way.rotated(turn).normalized()
		var next: Vector2 = at + way * stride
		var share_from: float = travelled / length
		var share_to: float = (travelled + stride) / length
		ends.append(Vector4(at.x, at.y, next.x, next.y))
		widths.append(Vector2(width * (1.0 - 0.66 * share_from), width * (1.0 - 0.66 * share_to)))
		lives.append(Vector2(lerpf(life.x, life.y, share_from), lerpf(life.x, life.y, share_to)))
		if depth < forks_deep and rolls.randf() < fork_chance and share_to < 0.9:
			var side: float = 1.0 if rolls.randf() < 0.5 else -1.0
			var alive: float = lerpf(life.x, life.y, share_to)
			waiting.append({"from": next,
					"way": way.rotated(side * rolls.randf_range(fork_turn.x, fork_turn.y)),
					"length": (length - travelled) * rolls.randf_range(fork_length.x,
							fork_length.y),
					"width": width * (1.0 - 0.66 * share_to) * fork_width,
					"life": Vector2(alive * 0.95, life.y * 0.9), "depth": depth + 1})
		at = next
		travelled += stride
	pass
