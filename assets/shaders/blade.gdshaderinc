// One blade of a plant, shared by the plants scattered in patches (grass.gdshader: the river's
// weed and the sea's seagrass) and the grass field laid over the land round the camera
// (meadow.gdshader). A blade is a thin strip bent along a curve (a quadratic Bézier from its root,
// through a middle point, to its tip), rounded across its width near its root and turning to face
// the sky toward its tip, so a meadow is lit as the ground under it is and its tips catch the
// light; its root sits in its own shade (ambient occlusion that dims the moonlight too, as
// hexaquo's Godot grass does), and it lets a little light through from behind. What moves a blade
// moves its curve's points: on land the wind pushes the tip downwind in gusts that roll across the
// meadow as waves, and brightens the blades it bows (`wind_sheen`), so the waves show as a sheen
// running over the grass; whatever walks through the grass pushes it aside, brightening it the
// same way, and it springs back (GrassBend, `bend_map`). Under water a river's current lays a weed
// downstream and wavers it, and the sea's swell sways seagrass back and forth with every wave
// (`tide_clock`). A blade fades in and out with its distance from the eye by dithering
// (`shown_between`), never by blending: a blended plant is drawn after the water and never shows
// through it. The far kind dithers on the opposite pattern (`dither_flipped`), so where the two
// hand over they share the pixels out. Needs noise.gdshaderinc and wind.gdshaderinc.

uniform vec4 root_tint : source_color = vec4(0.13, 0.16, 0.12, 1.0);
uniform vec4 tip_tint : source_color = vec4(0.52, 0.58, 0.44, 1.0);
uniform vec4 dry_tint : source_color = vec4(0.62, 0.58, 0.46, 1.0);
uniform float blade_height = 0.45;
uniform float blade_width = 0.035;
uniform float sway = 0.35;
uniform float flutter = 0.04;
uniform int motion = 0;
uniform float wave_period = 7.0;
uniform float push_share = 0.9;
uniform float glow_through : hint_range(0.0, 1.0) = 0.35;
uniform float wind_sheen : hint_range(0.0, 1.0) = 0.35;
uniform float root_shade : hint_range(0.0, 1.0) = 0.4;
uniform vec4 shown_between = vec4(-1.0, 0.0, 1000.0, 1001.0);
uniform bool dither_flipped = false;

global uniform sampler2D bend_map;
global uniform vec4 bend_area;
global uniform float tide_clock;

// How far whatever walked through has pushed the grass over a spot, and which way: at most 1
// long; nothing outside the square GrassBend follows.
vec2 pushed_at(vec2 at) {
	if (bend_area.z <= 0.0) {
		return vec2(0.0);
	}
	vec2 uv = (at - bend_area.xy) / bend_area.zw;
	if (uv.x <= 0.0 || uv.y <= 0.0 || uv.x >= 1.0 || uv.y >= 1.0) {
		return vec2(0.0);
	}
	return textureLod(bend_map, uv, 0.0).rg;
}

// How much of its own lean a blade keeps under its motion: all of it in the wind, little of it
// where the water carries it.
float lean_kept() {
	return motion == 0 ? 1.0 : (motion == 1 ? 0.3 : 0.4);
}

// How the plant's motion moves a blade's tip, in the world (xyz), and how far a gust bows it (w,
// 0 to about 1, for the sheen): the wind and whatever walks through on land, the current in a
// river (`carried`, the way the water runs), the swell at sea (`carried`, the way out to sea).
vec4 blade_push(vec3 root, vec3 side, vec3 carried, float tall, float luck) {
	vec3 push = vec3(0.0);
	float bow = 0.0;
	if (motion == 0) {
		vec2 way = wind_way();
		float gust = wind_gust(root.xz, TIME);
		float rolling = noise_slope(root.xz / 7.0 - way * TIME * wind_speed * 0.6).x;
		bow = (0.2 + 0.8 * rolling) * gust;
		push = vec3(way.x, 0.0, way.y) * bow * sway * tall
				+ side * sin(TIME * 7.0 + luck * 40.0) * flutter * tall * gust;
		vec2 away = pushed_at(root.xz);
		push += vec3(away.x, 0.0, away.y) * tall * push_share;
		push.y -= length(away) * tall * 0.55;
		bow = max(bow, length(away));
	} else if (motion == 1) {
		vec3 down = carried / max(length(carried), 0.001);
		float waver = sin(TIME * 2.3 + luck * 20.0 + dot(root.xz, vec2(0.5, 0.3)));
		push = down * tall * sway + side * waver * tall * flutter * 3.0;
		push.y -= tall * sway * 0.35;
	} else {
		vec3 seaward = carried / max(length(carried), 0.001);
		float swell = sin(TAU * tide_clock / wave_period - dot(root.xz, seaward.xz) * 0.25);
		push = seaward * swell * tall * sway + side * sin(TIME * 1.7 + luck * 30.0) * tall
				* flutter;
	}
	return vec4(push, bow);
}

// Where a point of a blade lies in the world, `t` of the way up it and `across` it (-0.5 to 0.5),
// given its root, the way its width runs, its lean and push, its height and width; its facing
// comes out through `facing`. `straight` (0 to 1) eases it from its curve to the straight,
// evenly tapering triangle a blade of one segment draws, so the two can hand over unseen.
vec3 blade_point(vec3 root, vec3 side, vec3 lean, vec3 push, float tall, float wide, float t,
		float across, float straight, out vec3 facing) {
	vec3 middle = root + vec3(0.0, tall * 0.62, 0.0) + lean * 0.35 + push * 0.4;
	vec3 tip = root + vec3(0.0, tall, 0.0) + lean + push;
	vec3 stem = tip - root;
	tip = root + normalize(stem) * tall * mix(1.0, length(stem) / tall, 0.35);
	vec3 point = mix(mix(mix(root, middle, t), mix(middle, tip, t), t), mix(root, tip, t),
			straight);
	vec3 slope = mix(2.0 * (1.0 - t) * (middle - root) + 2.0 * t * (tip - middle), tip - root,
			straight);
	float taper = wide * mix(pow(max(1.0 - t, 0.0), 0.7), max(1.0 - t, 0.0), straight);
	vec3 flat_facing = normalize(cross(side, normalize(slope)));
	vec3 rounded = normalize(flat_facing + side * across * 1.2);
	facing = normalize(mix(rounded, vec3(0.0, 1.0, 0.0), 0.55 + 0.4 * t));
	return point + side * across * taper;
}

// Whether a pixel of a blade is dithered away at its distance from the eye.
bool blade_hidden(float away, vec2 pixel) {
	float shown = smoothstep(shown_between.x, shown_between.y, away)
			* (1.0 - smoothstep(shown_between.z, shown_between.w, away));
	float threshold = bayer4(pixel);
	return shown < 1.0 && shown <= (dither_flipped ? 0.9375 - threshold : threshold);
}

// A blade's colour from given tints: its root's, its tip's and a dry tip's.
vec3 blade_colour_of(float along, float tint_shift, float dryness, float bow, vec3 root,
		vec3 tip, vec3 dry) {
	vec3 colour = mix(root, tip, smoothstep(0.0, 1.0, along));
	colour = mix(colour, dry, dryness * along);
	colour *= 1.0 + tint_shift * 0.35;
	return colour * (1.0 + clamp(bow, 0.0, 1.5) * wind_sheen * along);
}

// A blade's colour `along` the way up it: from its root's tint to its tip's, drying toward the tip
// on the unluckiest, shifted by its clump's tint and brighter where a gust bows it.
vec3 blade_colour(float along, float tint_shift, float dryness, float bow) {
	return blade_colour_of(along, tint_shift, dryness, bow, root_tint.rgb, tip_tint.rgb,
			dry_tint.rgb);
}

// How much of the light reaches a blade `along` the way up it: little at its root, down among the
// other blades, all of it from halfway up.
float blade_occlusion(float along) {
	return mix(root_shade, 1.0, smoothstep(0.0, 0.5, along));
}
