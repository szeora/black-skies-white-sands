class_name SpellPart
extends RefCounted

# One stage of a spell, worked out and not yet cast: what is made (its shape), how many of it,
# how large, how far and how fast it goes, what a blow of it lands, what it does besides
# (passes through, seeks, draws foes in, comes back, stays), and what follows it: how many
# times it is made again a beat later (`again`), what is made where it ends (`after`), and the
# one, larger, that the several of it become where they meet (`joins`). A spell's plan is its
# first part (SpellPlan.root), and the rest hang off it.
#
# This is what a Principium changes (StepRule.apply()): a step is handed the part the spell
# has come to and changes it as it stands, so Divergence after a circle is three circles and
# after a bolt three bolts, and never a thing of its own beside what was there. **Everything a
# later step does, it does to all of what is there** (Roberto, November 2026: "everything should
# build on top of what's already there"): a part made again is made again as it ends up, every
# step after Creation changing both, and the several Convergence joins hand every later step
# to the one they become. Its numbers are shares of its shape's own (`size` of its radius,
# `reach` of its reach, `speed` of its speed), so the same step means the same to every shape.
# A body out in the world is given a part and never changes it.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LINGER_LEAST: float = 2.0

# -------------------------------------------------------------------------------------------------

var shape: SpellShape = null
var count: int = 1
var size: float = 1.0
var reach: float = 1.0
var speed: float = 1.0
var share: float = 1.0
var delay: float = 0.0
var ahead: float = 0.0

# -------------------------------------------------------------------------------------------------

var pierces: bool = false
var breaks: bool = false
var even: bool = false
var returns: bool = false
var seeks: float = 0.0
var drain: float = 0.0
var draw: float = 0.0
var draw_reach: float = 0.0
var linger: float = 0.0
var linger_share: float = 0.0
var linger_beat: float = 0.8

# -------------------------------------------------------------------------------------------------

var again: int = 0
var again_delay: float = 0.0
var again_share: float = 1.0
var after: Array[SpellPart] = []
var joins: SpellPart = null

# =================================================================================================
# METHODS
# =================================================================================================

# A part of one shape, as that shape is by itself.
static func of(made_as: SpellShape) -> SpellPart:
	var made: SpellPart = SpellPart.new()
	made.shape = made_as
	made.share = made_as.share if made_as != null else 1.0
	return made

# A copy of the part and of everything that follows it, to be changed apart from it.
func copied() -> SpellPart:
	var made: SpellPart = SpellPart.new()
	made.shape = shape
	made.count = count
	made.size = size
	made.reach = reach
	made.speed = speed
	made.share = share
	made.delay = delay
	made.ahead = ahead
	made.pierces = pierces
	made.breaks = breaks
	made.even = even
	made.returns = returns
	made.seeks = seeks
	made.drain = drain
	made.draw = draw
	made.draw_reach = draw_reach
	made.linger = linger
	made.linger_share = linger_share
	made.linger_beat = linger_beat
	made.again = again
	made.again_delay = again_delay
	made.again_share = again_share
	for next: SpellPart in after:
		made.after.append(next.copied())
	made.joins = joins.copied() if joins != null else null
	return made

# The part and every part that follows it, itself first.
func every() -> Array[SpellPart]:
	var found: Array[SpellPart] = [self]
	for next: SpellPart in after:
		found.append_array(next.every())
	if joins != null:
		found.append_array(joins.every())
	return found

# How far round itself one of it strikes, in metres.
func radius() -> float:
	return shape.radius * size

# How far one of it goes, or is set from its caster, in metres.
func span() -> float:
	return shape.reach * reach

# How fast one of it goes, in metres a second.
func pace() -> float:
	return shape.speed * speed

# How long one of it lasts by itself, in seconds: a quicker one for less.
func lasts() -> float:
	return shape.time / maxf(speed, 0.01)

# How far round itself it strikes while it stays: as far as it reaches, never less than a
# small field.
func linger_radius() -> float:
	return maxf(radius(), LINGER_LEAST)

# How long after a casting of it begins the nth making of it again begins: a beat after one
# that is soon over, and a beat after a held one has gone out (a beam made again is held
# again once the first is out).
func again_after(making: int) -> float:
	var gap: float = again_delay + (lasts() if shape.held else 0.0)
	return gap * float(making)

# What share of its blow the nth making of it again lands: less each time.
func again_strength(making: int) -> float:
	return pow(again_share, float(making))

# What sets one such part apart from another: everything about it and what follows it, as
# text. Two plans of the same parts read the same.
func signature() -> String:
	var parts: PackedStringArray = PackedStringArray([String(shape.key), str(count),
			"%.2f" % size, "%.2f" % reach, "%.2f" % speed, "%.2f" % share, "%.2f" % delay,
			"%.2f" % ahead, str(pierces), str(breaks), str(even), str(returns), "%.2f" % seeks,
			"%.2f" % drain, "%.2f" % draw, "%.2f" % linger, str(again)])
	var text: String = ",".join(parts)
	for next: SpellPart in after:
		text += " >(%s)" % next.signature()
	if joins != null:
		text += " =(%s)" % joins.signature()
	return text
