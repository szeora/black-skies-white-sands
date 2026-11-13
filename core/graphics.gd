class_name Graphics
extends RefCounted

# The graphics page as data: every option the player may set, the choices each offers in order
# from cheapest to dearest, a line saying what it does, and what each of the four tiers sets it
# to. `Settings` keeps the index chosen for each and applies it (the viewport's in
# `fit_render_scale()`, the frame's pacing in `apply_pacing()`, the world's in
# `GameEnvironment.apply_settings()`); the Graphics page builds one row an option from here. A
# tier is nothing but its column of `PRESETS`: change one of those options by hand and the tier
# reads Custom. An option absent from `PRESETS` is a matter of taste, which no tier touches and
# which starts at its `TASTES`.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Tier { LOW, MEDIUM, HIGH, ULTRA, CUSTOM }
enum Smoothing { OFF, FXAA, SMAA, MSAA_2, MSAA_4, SMAA_MSAA }
enum Upscaling { BILINEAR, FSR, METALFX }
enum Haze { OFF, DISTANCE, VOLUMETRIC }

# -------------------------------------------------------------------------------------------------

const TIERS: Array[String] = ["Low", "Medium", "High", "Ultra", "Custom"]
const OPTIONS: Array[StringName] = [&"resolution", &"upscaling", &"smoothing", &"filtering",
		&"shadows", &"shadow_filter", &"contact_shadows", &"ambient_occlusion", &"global_light",
		&"indirect_light", &"reflections", &"haze", &"detail", &"bloom", &"brushwork", &"vsync",
		&"frame_cap"]
const NAMES: Dictionary[StringName, String] = {
	&"resolution": "Render Resolution",
	&"upscaling": "Upscaling",
	&"smoothing": "Antialiasing",
	&"filtering": "Texture Filtering",
	&"shadows": "Shadows",
	&"shadow_filter": "Shadow Filtering",
	&"contact_shadows": "Contact Shadows",
	&"ambient_occlusion": "Ambient Occlusion",
	&"global_light": "Global Illumination",
	&"indirect_light": "Indirect Light",
	&"reflections": "Reflections",
	&"haze": "Fog",
	&"detail": "Draw Distance",
	&"bloom": "Bloom",
	&"brushwork": "Brushwork",
	&"vsync": "Vertical Sync",
	&"frame_cap": "Frame Rate Limit",
}
const CHOICES: Dictionary[StringName, Array] = {
	&"resolution": ["648 lines", "864 lines", "1080 lines", "1296 lines", "1440 lines",
			"1620 lines", "Native"],
	&"upscaling": ["Bilinear", "FSR 1", "MetalFX"],
	&"smoothing": ["Off", "FXAA", "SMAA", "MSAA 2x", "MSAA 4x", "SMAA and MSAA 2x"],
	&"filtering": ["Trilinear", "Anisotropic 2x", "Anisotropic 4x", "Anisotropic 8x",
			"Anisotropic 16x"],
	&"shadows": ["Off", "Low", "Medium", "High", "Ultra"],
	&"shadow_filter": ["Hard", "Soft", "Softer", "Softest"],
	&"contact_shadows": ["Off", "Short", "Medium", "Long"],
	&"ambient_occlusion": ["Off", "Low", "Medium", "High"],
	&"global_light": ["Off", "Low", "High"],
	&"indirect_light": ["Off", "Low", "Medium", "High"],
	&"reflections": ["Off", "Low", "High"],
	&"haze": ["Off", "Distance", "Volumetric"],
	&"detail": ["Low", "Medium", "High"],
	&"bloom": ["Off", "On"],
	&"brushwork": ["Off", "On"],
	&"vsync": ["Off", "On"],
	&"frame_cap": ["Unlimited", "30", "60", "120", "144", "165", "240"],
}
const NOTES: Dictionary[StringName, String] = {
	&"resolution": "How many lines the world is drawn at before it is scaled up to the screen; "
			+ "the dearest option here. The interface always keeps the screen's own.",
	&"upscaling": "How the drawn picture is scaled up to the screen.",
	&"smoothing": "How jagged edges are smoothed: in the picture (FXAA, SMAA), in the "
			+ "geometry (MSAA), or both.",
	&"filtering": "How sharp rock and leaves stay where they are seen at a slant.",
	&"shadows": "How far the moon's shadows reach and how fine they are.",
	&"shadow_filter": "How soft the edge of a shadow is.",
	&"contact_shadows": "Fine shadows where feet meet the sand and things touch, drawn from "
			+ "what is on screen; how far each may fall. Needs the moon's shadows on.",
	&"ambient_occlusion": "Darkens creases and the places where things meet.",
	&"global_light": "Light bounced off the world: the moon off the sand into what stands "
			+ "on it.",
	&"indirect_light": "Light bounced between things near each other.",
	&"reflections": "The world mirrored in what is glossy.",
	&"haze": "The haze of distance and, at Volumetric, the moonlight caught in the air.",
	&"detail": "How far grass, plants and creatures are drawn. Takes hold on the next load.",
	&"bloom": "The glow around what is bright.",
	&"brushwork": "A painted look over the picture.",
	&"vsync": "Waits for the screen before showing a frame, so none is torn.",
	&"frame_cap": "The most frames drawn a second.",
}
const PRESETS: Dictionary[StringName, Array] = {
	&"resolution": [0, 1, 2, 3],
	&"upscaling": [1, 1, 1, 2],
	&"smoothing": [1, 2, 2, 2],
	&"filtering": [2, 2, 3, 4],
	&"shadows": [1, 3, 3, 3],
	&"shadow_filter": [2, 2, 2, 2],
	&"contact_shadows": [0, 0, 1, 2],
	&"ambient_occlusion": [0, 0, 0, 2],
	&"global_light": [0, 0, 0, 1],
	&"indirect_light": [0, 0, 0, 2],
	&"reflections": [0, 0, 0, 1],
	&"haze": [1, 1, 2, 2],
	&"detail": [0, 1, 2, 2],
}
const TASTES: Dictionary[StringName, int] = {
	&"bloom": 1,
	&"brushwork": 0,
	&"vsync": 1,
	&"frame_cap": 0,
}
const LINES: Array[int] = [648, 864, 1080, 1296, 1440, 1620, 0]
const REACH: Array[float] = [0.6, 0.8, 1.0]
const CAPS: Array[int] = [0, 30, 60, 120, 144, 165, 240]
const METAL: String = "metal"

# =================================================================================================
# METHODS
# =================================================================================================

# What a tier sets each of its options to, held to what this machine offers.
static func preset(tier: int) -> Dictionary[StringName, int]:
	var made: Dictionary[StringName, int] = {}
	var column: int = clampi(tier, Tier.LOW, Tier.ULTRA)
	for key: StringName in PRESETS:
		made[key] = Graphics.fitted(key, PRESETS[key][column])
	return made

# Every option at where it starts: a tier's own, and the options of taste at theirs.
static func defaults(tier: int) -> Dictionary[StringName, int]:
	var made: Dictionary[StringName, int] = Graphics.preset(tier)
	made.merge(TASTES)
	return made

# The tier a set of choices is: the one whose preset they all match, or Custom.
static func tier_of(chosen: Dictionary[StringName, int]) -> int:
	for tier: int in range(Tier.CUSTOM):
		var same: bool = true
		for key: StringName in PRESETS:
			same = same and chosen.get(key, -1) == Graphics.fitted(key, PRESETS[key][tier])
		if same:
			return tier
	return Tier.CUSTOM

# The choices an option offers on this machine, in order: all of them, less what the renderer
# cannot do (MetalFX anywhere but on Apple's driver).
static func offered(key: StringName) -> Array[String]:
	var found: Array[String] = []
	found.assign(CHOICES.get(key, []))
	if key == &"upscaling" and not Graphics.metal():
		found.resize(Upscaling.METALFX)
	return found

# An index held to what its option offers here, so a tier or a saved file asking for what this
# machine lacks gets the nearest it has.
static func fitted(key: StringName, index: int) -> int:
	return clampi(index, 0, maxi(Graphics.offered(key).size() - 1, 0))

# Whether the game is drawn through Apple's Metal, which is what MetalFX needs.
static func metal() -> bool:
	return RenderingServer.get_current_rendering_driver_name() == METAL
