class_name SpellPart
extends RefCounted

# One stage of a spell, worked out and not yet cast: what is made (its shape), how many of it,
# how large, how far and how fast it goes, what a blow of it lands, what it does besides
# (passes through, seeks, draws foes in, comes back, stays), and what follows it: what is made
# again a beat later (`echoes`) and what is made where it ends (`after`). A spell's plan is
# its first part (SpellPlan.root), and the rest hang off it.
#
# This is what a Principium changes (StepRule.apply()): a step is handed the part the spell
# has come to and changes it as it stands, so Divergence after a circle is three circles and
# after a bolt three bolts, and never a thing of its own beside what was there. Its numbers
# are shares of its shape's own (`size` of its radius, `reach` of its reach, `speed` of its
# speed), so the same step means the same to every shape. A body out in the world is given a
# part and never changes it.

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

# -------------------------------------------------------------------------------------------------

var pierces: bool = false
var breaks: bool = false
var even: bool = false
var returns: bool = false
var gathers: bool = false
var seeks: float = 0.0
var drain: float = 0.0
var draw: float = 0.0
var draw_reach: float = 0.0
var linger: float = 0.0
var linger_share: float = 0.0
var linger_beat: float = 0.8

# -------------------------------------------------------------------------------------------------

var echoes: Array[SpellPart] = []
var after: Array[SpellPart] = []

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
	made.pierces = pierces
	made.breaks = breaks
	made.even = even
	made.returns = returns
	made.gathers = gathers
	made.seeks = seeks
	made.drain = drain
	made.draw = draw
	made.draw_reach = draw_reach
	made.linger = linger
	made.linger_share = linger_share
	made.linger_beat = linger_beat
	for echo: SpellPart in echoes:
		made.echoes.append(echo.copied())
	for next: SpellPart in after:
		made.after.append(next.copied())
	return made

# The part and every part that follows it, itself first.
func every() -> Array[SpellPart]:
	var found: Array[SpellPart] = [self]
	for echo: SpellPart in echoes:
		found.append_array(echo.every())
	for next: SpellPart in after:
		found.append_array(next.every())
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

# What sets one such part apart from another: everything about it and what follows it, as
# text. Two plans of the same parts read the same.
func signature() -> String:
	var parts: PackedStringArray = PackedStringArray([String(shape.key), str(count),
			"%.2f" % size, "%.2f" % reach, "%.2f" % speed, "%.2f" % share, "%.2f" % delay,
			str(pierces), str(breaks), str(even), str(returns), str(gathers), "%.2f" % seeks,
			"%.2f" % drain, "%.2f" % draw, "%.2f" % linger])
	var text: String = ",".join(parts)
	for echo: SpellPart in echoes:
		text += " ~(%s)" % echo.signature()
	for next: SpellPart in after:
		text += " >(%s)" % next.signature()
	return text
