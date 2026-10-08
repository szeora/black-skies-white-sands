class_name Widgets
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

const GREYSCALE: ShaderMaterial = preload("res://assets/shaders/grayscale.tres")
const SKY: Theme = preload("res://interface/skin.tres")
const SAND: Theme = preload("res://interface/sand.tres")
const DISC_MARK: String = "res://interface/marks/disc.svg"
const STAR_WAIST: float = 0.36
const MOON_BITE: float = 0.3
const MOON_HOLLOW: float = 0.9
const FIGURE_STROKE: Vector2 = Vector2(32.0, 3.0)
const EASE_TIME: float = 0.25
const STAGGER: float = 0.03

# -------------------------------------------------------------------------------------------------

static var still: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Removes and frees every child of a node, for a list that is about to be rebuilt.
static func clear(nest: Node) -> void:
	for old: Node in nest.get_children():
		nest.remove_child(old)
		old.queue_free()
	pass

# Puts keyboard focus on the first focusable, visible, enabled control under a node, depth first.
static func grab_first_focus(node: Node) -> bool:
	for child: Node in node.get_children():
		var part: Control = child as Control
		if part != null and part.focus_mode == Control.FOCUS_ALL and part.is_visible_in_tree() \
				and not (part is BaseButton and (part as BaseButton).disabled):
			part.grab_focus()
			return true
		if Widgets.grab_first_focus(child):
			return true
	return false

# A line of text in one of the theme's styles (SkinMaker), letting the pointer through.
static func text_in(words: String, style: StringName) -> Label:
	var made: Label = Label.new()
	made.text = words
	made.theme_type_variation = style
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made

# A pill with words of its own on it, for a key a screen names itself (a battle card's slot).
# Every key that stands for an action is a KeyCap instead (action_cap()), which names itself.
static func key_cap(prompt: String) -> Label:
	var made: Label = Widgets.text_in(prompt, &"KeyCap")
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return made

# A pill naming what presses an action on the device in hand, renamed by itself whenever the
# other device is picked up (KeyCap): `on_pad` names another action on a controller, and
# `keys_words` stands on a keyboard for what is no action (the scroll wheel).
static func action_cap(action: StringName, on_pad: StringName = &"",
		keys_words: String = "") -> KeyCap:
	return KeyCap.naming(String(action), String(on_pad), keys_words)

# Fills a row with keys and what they do: each key on its pill, then its words. A pair is an
# action's name and the words; a third names the action on a controller instead, a fourth what
# stands on a keyboard instead of a key. The keys rename themselves when the device changes.
static func prompt_row(row: HBoxContainer, pairs: Array[PackedStringArray]) -> void:
	Widgets.clear(row)
	for pair: PackedStringArray in pairs:
		row.add_child(KeyCap.naming(pair[0], pair[2] if pair.size() > 2 else "",
				pair[3] if pair.size() > 3 else ""))
		var words: Label = Widgets.text_in(pair[1], &"Note")
		words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		row.add_child(words)
	pass

# Puts a dot of a colour before a button's words, in that colour whatever state it is in, for a
# choice that stands for something coloured (an attribute, a class).
static func dot_icon(pip: Button, shade: Color) -> void:
	pip.icon = load(DISC_MARK) as Texture2D
	for state: StringName in [&"icon_normal_color", &"icon_hover_color", &"icon_pressed_color",
			&"icon_hover_pressed_color", &"icon_focus_color", &"icon_disabled_color"]:
		pip.add_theme_color_override(state, shade)
	pass

# Turns a button over onto the sand while it holds the focus, words and all, for a button whose
# words are its children (a row, a portrait) and so do not take the focus colours themselves.
static func sand_on_focus(pip: Button) -> void:
	pip.focus_entered.connect(Widgets.set_sand.bind(pip, true))
	pip.focus_exited.connect(Widgets.set_sand.bind(pip, false))
	pass

# An article's picture in a square frame of a side, or, until it has one, a stand-in with its
# initial.
static func item_picture(article: Article, side: float) -> PanelContainer:
	var frame: PanelContainer = PanelContainer.new()
	frame.theme_type_variation = &"Frame"
	frame.custom_minimum_size = Vector2.ONE * side
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if article != null and article.picture != null:
		var art: TextureRect = TextureRect.new()
		art.texture = article.picture
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(art)
		return frame
	var initial: Label = Widgets.text_in(TranslationServer.translate(article.display_name).left(1)
			if article != null else "", &"Heading")
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	initial.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	frame.add_child(initial)
	return frame

# Inks a switch's words for the focus plate while it holds the focus: a switch that is on draws
# as pressed, whose words Godot never gives the focus colour, so they would sit pale on the sand.
static func light_switch(pip: CheckButton) -> void:
	pip.focus_entered.connect(func() -> void: pip.theme_type_variation = &"SwitchLit")
	pip.focus_exited.connect(func() -> void: pip.theme_type_variation = &"")
	pass

# Lights every switch under a node (light_switch()).
static func light_switches(nest: Node) -> void:
	for found: Node in nest.find_children("*", "CheckButton", true, false):
		light_switch(found as CheckButton)
	pass

# Turns a part of the interface over onto the sand, the look of the one thing in focus, or back
# onto the sky; everything inside it follows.
static func set_sand(part: Control, on: bool) -> void:
	part.theme = SAND if on else null
	pass

# A word as BBCode marked the way a keyword is: in bold, behind a dot of its colour when it has
# one.
static func keyword_code(word: String, shade: Color) -> String:
	if shade.a <= 0.0:
		return "[b]%s[/b]" % word
	return "[img width=12 height=12 color=#%s]%s[/img] [b]%s[/b]" % [shade.to_html(false),
			DISC_MARK, word]

# The one greyscale material every portrait of someone left at the tower shares.
static func greyscale() -> ShaderMaterial:
	return GREYSCALE

# The head of a section of a page: its name, already in the player's language, and a hairline
# running on from it to the section's far side, in place of a box round what follows.
static func section_head(named: String) -> HBoxContainer:
	var head: HBoxContainer = HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override(&"separation", 16)
	var title: Label = Widgets.text_in(named, &"Heading")
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	head.add_child(title)
	var rule: Hairline = Hairline.new()
	rule.start = Hairline.End.RING
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(rule)
	return head

# One fact set as a figure: a small spaced word in capitals, already in the player's language,
# over the figure it names, and under the figure a stroke of a colour when the fact has one that
# means something (a pool's, the Sora's).
static func figure_column(named: String, figure: String,
		stroke: Color = Color.TRANSPARENT) -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 0)
	var word: Label = Widgets.text_in(named, &"Kicker")
	word.name = "Word"
	word.uppercase = true
	word.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	column.add_child(word)
	var number: Label = Widgets.text_in(figure, &"Count")
	number.name = "Figure"
	number.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	column.add_child(number)
	if stroke.a > 0.0:
		var mark: ColorRect = ColorRect.new()
		mark.name = "Stroke"
		mark.color = stroke
		mark.custom_minimum_size = FIGURE_STROKE
		mark.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(mark)
	return column

# How long a journey has been played, in hours and minutes, in the player's language.
static func time_played(seconds: float) -> String:
	var minutes: int = floori(seconds / 60.0)
	if minutes < 60:
		return TranslationServer.translate("%d min played") % minutes
	return TranslationServer.translate("%d h %02d min played") % [floori(minutes / 60.0),
			minutes % 60]

# The eight corners of a four-pointed star of a side about a point, its points on the axes: the
# shape of an Essence, of a star on the night's chart and of a mark on a rule.
static func star_points(centre: Vector2, side: float) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for step: int in range(8):
		var reach: float = side * 0.5 * (1.0 if step % 2 == 0 else STAR_WAIST)
		points.append(centre + Vector2.UP.rotated(TAU * step / 8.0) * reach)
	return points

# Where the upper tip of one of the twin moons stands from the middle of its disc, in radii of
# it: x how far out on the side away from its twin, y how far up. A moon is its disc less a
# smaller one (`MOON_HOLLOW` of its radius) set `MOON_BITE` of a radius away from its twin, as the
# sky draws them (`night_sky.gdshaderinc`), so its horns reach further round than half the disc,
# as a C's do; every measure of a crescent comes from where they end.
static func crescent_tip() -> Vector2:
	var out: float = (1.0 - MOON_HOLLOW * MOON_HOLLOW + MOON_BITE * MOON_BITE) / (2.0 * MOON_BITE)
	return Vector2(out, sqrt(1.0 - out * out))

# The outline of one of the twin moons as the sky shows them: the moon to the left of its twin
# (`way` -1) or to the right (1), the limb that faces the twin first, from tip to tip, then back
# along the smaller disc that hollows it.
static func crescent_points(centre: Vector2, around: float, way: float,
		steps: int) -> PackedVector2Array:
	var tip: Vector2 = Widgets.crescent_tip()
	var bite: Vector2 = centre + Vector2(way * around * MOON_BITE, 0.0)
	var outer: float = acos(tip.x)
	var inner: float = acos((MOON_BITE - tip.x) / MOON_HOLLOW)
	var points: PackedVector2Array = []
	for step: int in range(steps + 1):
		var angle: float = lerpf(-PI + outer, PI - outer, float(step) / float(steps))
		points.append(centre + Vector2(-way * cos(angle), sin(angle)) * around)
	for step: int in range(1, steps):
		var angle: float = lerpf(inner, -inner, float(step) / float(steps))
		points.append(bite + Vector2(-way * cos(angle), sin(angle)) * around * MOON_HOLLOW)
	return points

# Brings a list of parts in one after another, each fading in a moment behind the one before, so
# a page arrives in the order it is read; at once while the interface is held still (`still`).
# Nothing waits on it: every part takes the keys and the pointer from the first frame.
static func arrive(parts: Array[Control], after: float = 0.0) -> void:
	for index: int in range(parts.size()):
		var part: Control = parts[index]
		if Widgets.still or not part.is_inside_tree():
			part.modulate.a = 1.0
			continue
		part.modulate.a = 0.0
		var fade: Tween = part.create_tween()
		fade.tween_interval(after + STAGGER * float(index))
		fade.tween_property(part, "modulate:a", 1.0, EASE_TIME).set_trans(Tween.TRANS_SINE) \
				.set_ease(Tween.EASE_OUT)
	pass
