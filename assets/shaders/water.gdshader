shader_type spatial;
render_mode cull_back, depth_draw_always, shadows_disabled;

// Every water in the world (`WaterBody`): the sea round the continent, the pools inland and the
// rivers. It is clear: what lies under it is the image already drawn, read through the surface,
// bent by its waves and wavering with a slow moving wobble (`refraction_wobble`), dimmed by the
// water the moonlight came down through and the water the eye looks back up through, green first,
// so the bed sinks gradually into a deep violet glow of scattered moonlight, the night sky's
// colour, rather than into black, with the moon's caustics playing faintly over the shallow bed.
// It gives back what stands over it by tracing each reflected ray through the image already drawn
// (whoever wades in it, the banks, the rocks), only ever what stands above the surface, and the
// sky where the ray finds nothing, the twin moons in it (`moon_way`, the way the moonlight comes
// from), drawn from their shape rather than read off the screen so they stay sharp and break on
// the ripples into a glittering path. The wind ripples it lightly in gusts, leaving lulls that lie
// like mirrors; a river's current carries its ripples downstream; whoever moves in it leaves
// rings and foam (WaterRipples).
//
// Foam is drawn as foam (foam_mat()): ragged, grainy patches that close over into a creamy sheet
// where it is thick and break up into scattered blotches as it thins, with a speckle of bubbles
// over it, slowly reshaping as the bubbles burst. It gathers where waves break, along the edge of
// every run up the beach, where the water meets anything standing in it (a leg, a rock), surging
// as each wave reaches it, and wherever the ripple simulation has been churned.
//
// At the sea's edge the waves come in from the deep, their crests parallel to the shore (the shore
// field, `Terrain.distance_field()`). They slow and bunch up as the water shallows and grow taller
// as they slow, until each one grows too tall for the depth under it and breaks. A second, weaker
// train comes in at an angle to the first and a little faster (`CROSS_WAY`), so crests cross, heap
// up where they meet and break there first, and a crest breaks in pieces along its length rather
// than as one white line: a roller riding just on the crest, torn ragged, and a wash of foam
// fading behind it. The big waves of a set break out at the drop-off, the small ones only near the
// beach, and each runs up the beach and drains back the moment it arrives (swash.gdshaderinc).
// Where a river runs into the sea, the sea lies calm (`river_calm`): no waves, swash or edge foam
// over the river's bed or just out past its mouth, so the two merge. The sky's stars are the next
// pass (water_stars.gdshader). The heights of the terrain still say where the water has depth at
// all, which draws its waterline. The look is authored in world/terrain/water.tres; `WaterBody`
// sets the tide group and the shore field, and copies the sky group from the sky.

#include "res://assets/shaders/noise.gdshaderinc"
#include "res://assets/shaders/wind.gdshaderinc"
#include "res://assets/shaders/water.gdshaderinc"
#include "res://assets/shaders/swash.gdshaderinc"
#include "res://assets/shaders/night_sky.gdshaderinc"

group_uniforms tide;
uniform float swash = 0.0;
uniform float swash_period = 7.0;
uniform float swash_spread = 0.02;
uniform float surf = 0.0;
uniform sampler2D shore_field : filter_linear, repeat_disable;
uniform vec3 shore_grid = vec3(0.0);
uniform sampler2D river_calm : hint_default_black, filter_linear, repeat_disable;

group_uniforms look;
uniform vec4 deep_tint : source_color = vec4(0.024, 0.036, 0.07, 1.0);
uniform vec3 deep_glow : source_color = vec3(0.016, 0.036, 0.062);
uniform vec3 murk = vec3(0.3, 0.14, 0.09);
uniform float light_path : hint_range(0.0, 1.0) = 0.6;
uniform float murk_blur = 0.25;
uniform float refraction : hint_range(0.0, 0.2) = 0.02;
uniform float refraction_wobble = 0.08;
uniform float mirror : hint_range(0.0, 1.0) = 0.6;
uniform float mirror_bend : hint_range(0.0, 1.0) = 0.15;
uniform int trace_steps = 12;
uniform float trace_first = 0.25;
uniform float trace_growth = 1.3;
uniform float trace_thickness = 0.8;
uniform float caustic_strength : hint_range(0.0, 2.0) = 0.12;
uniform float caustic_size = 0.6;
uniform float caustic_depth = 1.5;
uniform vec4 foam_tint : source_color = vec4(0.88, 0.9, 0.95, 1.0);
uniform float foam_reach = 0.12;
uniform float still_foam : hint_range(0.0, 1.0) = 0.15;
uniform float drag = 1.6;
uniform float whitewater : hint_range(0.0, 1.0) = 0.9;
uniform float foam_linger = 2.5;
uniform float bubble_size = 0.12;
uniform float bubble_burst = 0.25;
uniform float contact_reach = 0.18;
uniform float contact_foam : hint_range(0.0, 1.0) = 0.35;
uniform float contact_surge : hint_range(0.0, 1.0) = 0.6;
uniform float churned_foam = 1.0;
uniform float gloss : hint_range(0.0, 1.0) = 0.12;
uniform float glitter = 1.0;
uniform float glitter_power = 420.0;
uniform float sheen : hint_range(0.0, 2.0) = 0.12;
uniform float sheen_power = 8.0;
uniform float sky_share : hint_range(0.0, 2.0) = 0.6;

group_uniforms sky;
uniform vec3 sky_deep : source_color = vec3(0.022, 0.010, 0.040);
uniform vec3 sky_rim : source_color = vec3(0.105, 0.055, 0.150);
uniform float rim_fall = 0.55;
uniform vec3 band_normal = vec3(0.35, 0.3, 0.88);
uniform vec3 band_tint : source_color = vec3(0.52, 0.36, 0.70);
uniform float band_width = 0.22;
uniform float band_strength = 0.55;
uniform float wash_strength = 1.0;
uniform float wash_scale = 1.4;
uniform float wash_cover = 0.4;
uniform vec3 wash_deep : source_color = vec3(0.10, 0.10, 0.34);
uniform vec3 wash_violet : source_color = vec3(0.30, 0.16, 0.52);
uniform vec3 wash_rose : source_color = vec3(0.50, 0.17, 0.42);
uniform vec3 wash_pale : source_color = vec3(0.42, 0.72, 0.86);
uniform float wash_dust = 0.6;
uniform float wash_drift = 1.0;
uniform float moon_size = 0.03;
uniform float moon_apart = 0.085;
uniform float moon_crescent = 0.3;
uniform float moon_hollow = 0.9;
uniform vec3 moon_tint : source_color = vec3(0.92, 0.94, 1.0);
group_uniforms;
uniform float moon_mirror = 4.0;
global uniform vec3 moon_way;
global uniform float sky_clock;

uniform sampler2D scene_colour : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;

const int TRACE_REFINE = 7;
const float WAVE_SPEED_SHALLOW = 2.0;
const float WAVE_SPEEDING = 20.0;
const float WAVE_REACH = 160.0;
const float SHOAL_DEPTH = 3.0;
const float SHOAL_MOST = 1.8;
const float BREAK_RATIO = 0.78;
const float CREST_BACK = 0.16;
const float CREST_FRONT = 0.07;
const vec2 CROSS_WAY = vec2(0.8, 0.6);
const float CROSS_TURN = 0.45;
const float CROSS_RATE = 1.31;
const float CROSS_SHARE = 0.5;

varying vec3 world_spot;
varying vec2 flow;

// How far a spot lies seaward of the shore, in metres (below zero inland), and which way is
// seaward there, from the shore field.
vec3 shore_reach(vec2 at) {
	vec2 size = vec2(textureSize(shore_field, 0));
	vec2 uv = ((at - shore_grid.xy) / shore_grid.z + 0.5) / size;
	vec2 step = 1.0 / size;
	float here = textureLod(shore_field, uv, 0.0).r;
	vec2 rise = vec2(textureLod(shore_field, uv + vec2(step.x, 0.0), 0.0).r
			- textureLod(shore_field, uv - vec2(step.x, 0.0), 0.0).r,
			textureLod(shore_field, uv + vec2(0.0, step.y), 0.0).r
			- textureLod(shore_field, uv - vec2(0.0, step.y), 0.0).r);
	float steep = length(rise);
	return vec3(here, steep > 0.0001 ? rise / steep : vec2(0.0, 1.0));
}

// How calm the sea lies at a spot because a river runs into it there, 0 to 1
// (WaterBody.calm_at()): over a river's bed and out past its mouth it breaks no waves, runs up no
// swash and foams at no edge, so the river's water merges into it.
float river_calm_at(vec2 at) {
	if (shore_grid.z <= 0.0) {
		return 0.0;
	}
	vec2 uv = ((at - shore_grid.xy) / shore_grid.z + 0.5) / vec2(textureSize(river_calm, 0));
	return textureLod(river_calm, uv, 0.0).r;
}

// How tall a wave of a set stands over a depth once the shallows have slowed it, its height
// before it broke, in metres.
float shoaled(vec2 at, float wave, float depth) {
	return surf * swash_strength(at, wave)
			* clamp(pow(SHOAL_DEPTH / max(depth, 0.05), 0.25), 1.0, SHOAL_MOST);
}

// Where a spot stands on one train of waves that are `since` of the way through their cycle,
// between the crest that has passed (`passed` tall) and the one coming (`coming` tall): x how fast
// the surface rises there (its tilt, before the train's length divides it), y how tall the water
// stands there above rest, z how tall it is about to stand as the next crest arrives.
vec3 crest_of(float since, float passed, float coming) {
	float back = since / CREST_BACK;
	float front = (1.0 - since) / CREST_FRONT;
	float rate = since < 0.5 ? -2.0 * back / CREST_BACK * exp(-back * back) * passed
			: 2.0 * front / CREST_FRONT * exp(-front * front) * coming;
	return vec3(rate, passed * exp(-back * back) + coming * exp(-front * front),
			coming * smoothstep(0.7, 0.98, since));
}

// How far a wave of that height has broken over a depth, from 0 whole to 1 broken.
float broken(float height, float depth) {
	return smoothstep(0.85, 1.1, height / (BREAK_RATIO * max(depth, 0.01)));
}

// Foam at a spot, from 0 to 1, for an amount from 0 (none) to 1 (a thick white mat). Thick foam
// is a soft, grainy white, never flat and never cracked: fine grain over it, and small bubbles
// showing as darker specks here and there. As the amount falls it breaks into blotches with
// ragged, grainy edges (a warped fractal noise cut at a level the amount sets), which shrink and
// scatter as the foam dies, patch by patch. Where the grain would be finer than a pixel it gives
// way to a soft even tone.
float foam_mat(vec2 at, float amount, float footprint) {
	if (amount <= 0.03) {
		return 0.0;
	}
	float clock = TIME * bubble_burst;
	vec2 spot = at / (bubble_size * 2.5);
	vec3 warp = noise_slope(spot * 0.3 + 4.1 + clock * 0.05);
	vec2 bent = spot + warp.yz * 0.5;
	float blotch = noise_slope(bent).x * 0.35 + noise_slope(bent * 2.1 + 3.3).x * 0.3
			+ noise_slope(bent * 4.3 + 7.7).x * 0.2 + noise_slope(bent * 0.45 + 1.9).x * 0.15;
	float patchy = noise_slope(at / (bubble_size * 30.0) + 8.3).x;
	float reach = clamp(amount * (0.55 + 0.9 * patchy), 0.0, 1.2);
	float cover = smoothstep(1.0 - reach * 0.8, 1.0 - reach * 0.8 + 0.07, blotch + 0.18);
	cover = max(cover, smoothstep(0.55, 0.85, amount));
	cover *= smoothstep(0.03, 0.15, amount);
	float fine = 1.0 - smoothstep(bubble_size * 0.2, bubble_size * 0.7, footprint);
	float grain = noise_slope(at / (bubble_size * 0.35) + clock).x * 0.5
			+ noise_slope(at / (bubble_size * 0.9) + 2.2).x * 0.5;
	vec2 bubble = at / (bubble_size * 0.5);
	vec2 bubble_cell = floor(bubble);
	float bubble_gap = length(fract(bubble) - hash22(bubble_cell));
	float specks = step(hash21(bubble_cell + 1.7), 0.35)
			* (1.0 - smoothstep(0.1, 0.22, bubble_gap));
	float tone = 0.78 + 0.22 * grain - specks * 0.2;
	return cover * mix(0.88, tone, fine);
}

// How far from the eye the image already drawn lies at a point of the screen, in metres along
// the view.
float scene_distance(vec2 uv, mat4 inverse_projection) {
	float raw = textureLod(scene_depth, uv, 0.0).r;
	vec4 at = inverse_projection * vec4(uv * 2.0 - 1.0, raw, 1.0);
	return -at.z / at.w;
}

// Where a point in view space falls on the screen.
vec2 screen_of(vec3 at, mat4 projection) {
	vec4 clip = projection * vec4(at, 1.0);
	return clip.xy / clip.w * 0.5 + 0.5;
}

// What the surface gives back along a reflected ray, found in the image already drawn: the ray is
// marched out in growing steps until it first passes behind something on screen, the crossing is
// narrowed down, and the colour there comes back with how sure it is, fading toward the screen's
// edges and with the length of the ray. Nothing comes back where the ray leaves the screen. Only
// what stands above the water can be given back: whatever the image shows under the surface (a
// wader's legs, the bed, seen through the clear water) is passed by, since the reflected ray runs
// above the water and could never meet it.
vec4 traced(vec3 from, vec3 ray, mat4 projection, mat4 inverse_projection, mat4 inverse_view,
		float surface) {
	vec3 at = from;
	float step = trace_first;
	for (int index = 0; index < trace_steps; index++) {
		vec3 next = at + ray * step;
		vec2 uv = screen_of(next, projection);
		if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
			return vec4(0.0);
		}
		float gap = -next.z - scene_distance(uv, inverse_projection);
		vec4 seen = inverse_projection * vec4(uv * 2.0 - 1.0, textureLod(scene_depth, uv, 0.0).r,
				1.0);
		float seen_height = (inverse_view * vec4(seen.xyz / seen.w, 1.0)).y;
		if (gap > 0.0 && gap < trace_thickness + step && seen_height > surface + 0.04) {
			vec3 near = at;
			vec3 far = next;
			for (int narrow = 0; narrow < TRACE_REFINE; narrow++) {
				vec3 middle = (near + far) * 0.5;
				vec2 there = screen_of(middle, projection);
				if (-middle.z > scene_distance(there, inverse_projection)) {
					far = middle;
				} else {
					near = middle;
				}
			}
			uv = screen_of(far, projection);
			float edge = smoothstep(0.0, 0.1, min(min(uv.x, uv.y), min(1.0 - uv.x, 1.0 - uv.y)));
			return vec4(textureLod(scene_colour, uv, 0.0).rgb,
					edge * (1.0 - float(index) / float(trace_steps)));
		}
		at = next;
		step *= trace_growth;
	}
	return vec4(0.0);
}

// The moonlight a rippled surface gathers onto the bed under it, 0 to about 1: a web of bright
// lines drifting with the water (the well-known warped-sine caustic).
float caustic_at(vec2 at) {
	vec2 spot = at / caustic_size;
	vec2 bent = spot;
	float gathered = 1.0;
	for (int turn = 0; turn < 3; turn++) {
		float clock = TIME * 0.35 * (1.0 - 3.5 / float(turn + 1));
		bent = spot + vec2(cos(clock - bent.x) + sin(clock + bent.y),
				sin(clock - bent.y) + cos(clock + bent.x));
		gathered += 1.0 / length(vec2(spot.x / (sin(bent.x + clock) / 0.005),
				spot.y / (cos(bent.y + clock) / 0.005)));
	}
	gathered = 1.17 - pow(gathered / 3.0, 1.4);
	return pow(abs(gathered), 8.0);
}

void vertex() {
	world_spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	flow = UV2;
}

void fragment() {
	vec2 at = world_spot.xz;
	if (beyond(at)) {
		discard;
	}
	float rest = rest_at(world_spot.y);
	if (given_way(rest)) {
		discard;
	}
	float ground = bed(at);
	float calm = swash > 0.0 ? river_calm_at(at) : 0.0;
	float phase = swash_phase(at, tide_clock, swash_period, swash_spread);
	float surface = swash > 0.0 ? mix(swash_surface(at, rest, swash, phase), rest, calm) : rest;
	float depth = surface - ground;
	if (depth <= 0.0) {
		discard;
	}
	float footprint = max(length(dFdx(at)), length(dFdy(at)));
	float gust = wind_gust(at, TIME);
	vec3 view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);

	vec2 seaward = vec2(0.0, 1.0);
	vec2 wave_tilt = vec2(0.0);
	float roller = 0.0;
	float fresh = 0.0;
	float churn = 0.0;
	if (surf > 0.0 && shore_grid.z > 0.0) {
		vec3 reach = shore_reach(at);
		seaward = reach.yz;
		float ahead = max(reach.x, 0.0);
		if (ahead < WAVE_REACH) {
			float travel = WAVE_SPEEDING / WAVE_SPEED_SHALLOW * log(1.0 + ahead / WAVE_SPEEDING);
			float speed = WAVE_SPEED_SHALLOW * (1.0 + ahead / WAVE_SPEEDING);
			float fade = 1.0 - smoothstep(WAVE_REACH * 0.5, WAVE_REACH, ahead);
			vec2 along = vec2(-seaward.y, seaward.x);
			float rise = (bed(at - seaward) - bed(at + seaward)) * 0.5;
			float plunge = smoothstep(0.01, 0.2, rise);

			float wave = phase + travel / swash_period;
			vec3 main = crest_of(fract(wave), shoaled(at, wave, depth),
					shoaled(at, wave + 1.0, depth));

			float cross_period = swash_period / CROSS_RATE;
			float cross_wave = phase * CROSS_RATE + 0.37 + travel / cross_period
					+ dot(at, CROSS_WAY) * tan(CROSS_TURN) / (speed * cross_period);
			vec3 cross = crest_of(fract(cross_wave),
					shoaled(at, cross_wave, depth) * CROSS_SHARE,
					shoaled(at, cross_wave + 1.0, depth) * CROSS_SHARE);

			vec2 cross_way = normalize(seaward + CROSS_WAY * tan(CROSS_TURN));
			wave_tilt = (seaward * main.x / (swash_period * speed)
					+ cross_way * cross.x / (cross_period * speed)) * fade
					* (1.0 - smoothstep(0.04, 0.3, footprint));
			float since = fract(wave);
			float near_crest = max(exp(-pow(since / 0.05, 2.0)),
					exp(-pow((1.0 - since) / 0.035, 2.0)));
			float peak = shoaled(at, wave, depth) + (cross.y + cross.z) * 0.8;
			float peaked = broken(peak, depth);
			float along_crest = noise_slope(vec2(dot(at, along) / 4.0, floor(wave) * 3.7)).x;
			float ragged = noise_slope(at / 0.35 + 9.1).x * 0.5
					+ noise_slope(at / 0.14 + 2.7).x * 0.5;
			roller = peaked * near_crest * (0.35 + 0.65 * plunge)
					* smoothstep(0.2, 0.55, along_crest * 0.7 + ragged * 0.5
					+ cross.y / max(depth, 0.1));
			fresh = peaked * (0.2 + 0.8 * plunge) * exp(-since * swash_period / foam_linger)
					* (0.5 + 0.5 * along_crest);
			churn = broken(main.z + cross.z, depth) * plunge * 0.4;
		}
	}
	wave_tilt *= 1.0 - calm;
	roller *= 1.0 - calm;
	fresh *= 1.0 - calm;
	churn *= 1.0 - calm;
	vec3 facing = surface_facing(at, flow, gust, footprint, wave_tilt);
	NORMAL = normalize((VIEW_MATRIX * vec4(facing, 0.0)).xyz);

	float water_distance = -VERTEX.z;
	float behind = scene_distance(SCREEN_UV, INV_PROJECTION_MATRIX);
	float under = max(behind - water_distance, 0.0) * max(view.y, 0.05);
	vec3 flat_view = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vec2 wobble = noise_slope(at * 1.6 + vec2(TIME * 0.35, -TIME * 0.27)).yz
			+ noise_slope(at * 3.1 + vec2(-TIME * 0.5, TIME * 0.41) + 7.3).yz * 0.5;
	vec2 bent_uv = clamp(SCREEN_UV + ((NORMAL - flat_view).xy * refraction
			+ wobble * refraction_wobble / max(water_distance, 1.0))
			* clamp((behind - water_distance) * 0.5, 0.0, 1.0), vec2(0.002), vec2(0.998));
	float bent_behind = scene_distance(bent_uv, INV_PROJECTION_MATRIX);
	if (bent_behind < water_distance) {
		bent_uv = SCREEN_UV;
		bent_behind = behind;
	}
	float thickness = max(bent_behind - water_distance, 0.0);
	vec3 through = exp(-murk * (thickness + depth * light_path));
	vec3 below = textureLod(scene_colour, bent_uv, clamp(thickness * murk_blur, 0.0, 4.0)).rgb;
	if (caustic_strength > 0.0 && depth < caustic_depth) {
		vec4 bed_view = INV_PROJECTION_MATRIX * vec4(bent_uv * 2.0 - 1.0,
				textureLod(scene_depth, bent_uv, 0.0).r, 1.0);
		vec3 bed_spot = (INV_VIEW_MATRIX * vec4(bed_view.xyz / bed_view.w, 1.0)).xyz;
		below *= 1.0 + caustic_at(bed_spot.xz) * caustic_strength
				* (1.0 - smoothstep(0.0, caustic_depth, depth)) * through.g;
	}
	vec3 transmitted = below * through + deep_glow * (1.0 - through);

	vec2 uphill = -seaward;
	float run = swash > 0.0 ? swash_run(phase) : 0.0;
	vec2 carried = at - uphill * run * drag - flow * TIME;
	float edge = (1.0 - smoothstep(foam_reach * 0.3, foam_reach, depth)) * (1.0 - calm);
	float amount = edge * (swash > 0.0 ? 0.55 + 0.35 * run : still_foam);
	if (swash > 0.0) {
		float wash = smoothstep(rest - swash * 1.5, rest, ground);
		amount = max(amount, wash * 0.3 * (1.0 - run) * step(SWASH_RISE, fract(phase))
				* (1.0 - calm));
	}
	amount = max(amount, roller * whitewater);
	amount = max(amount, fresh * whitewater * 0.4);
	amount = max(amount, churn * whitewater * 0.35);
	float surge = clamp(length(wave_tilt) * 6.0 + roller + fresh * 0.5 + ring_churn(at) * 4.0,
			0.0, 1.0);
	float touching = (1.0 - smoothstep(0.0, contact_reach, under))
			* smoothstep(0.06, 0.25, world_spot.y - ground - under);
	amount = max(amount, touching * mix(contact_foam, 1.0, surge * contact_surge));
	amount += ripple_foam(at) * churned_foam;
	float foam = clamp(foam_mat(carried, amount, footprint) * 1.15, 0.0, 1.0);
	float fresnel = water_fresnel(facing, view);
	float reflectance = fresnel + mirror * (1.0 - fresnel)
			* mix(0.55, 1.0, mirror_share(gust, flow));
	vec3 bounce = reflect(-view, facing);
	bounce.y = abs(bounce.y);
	vec3 reflected = sky_glow(bounce, sky_deep, sky_rim, rim_fall, sky_clock * wash_drift, 1,
			0.01, wash_scale, wash_cover, band_normal, band_width, band_strength, wash_deep,
			wash_violet, wash_rose, wash_pale, band_tint, 2.0, wash_dust, wash_strength)
			* sky_share;
	float moons = sky_moons(bounce, normalize(moon_way), moon_size, moon_apart, moon_crescent,
			moon_hollow);
	reflected = reflected * (1.0 - moons) + moon_tint * moons * moon_mirror;
	if (foam < 0.9 && trace_steps > 0) {
		vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
		vec3 calm = normalize(mix(up, NORMAL, mirror_bend));
		vec4 found = traced(VERTEX, reflect(normalize(VERTEX), calm), PROJECTION_MATRIX,
				INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, world_spot.y);
		reflected = mix(reflected, found.rgb, found.a);
	}
	ALBEDO = mix(deep_tint.rgb * (1.0 - through) * (1.0 - reflectance), foam_tint.rgb, foam);
	ROUGHNESS = mix(gloss, 0.9, foam);
	EMISSION = (transmitted * (1.0 - reflectance) + reflected * reflectance) * (1.0 - foam);
}
void light() {
	float facing = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += facing * ATTENUATION * LIGHT_COLOR / PI;
	vec3 halfway = normalize(LIGHT + VIEW);
	float towards = clamp(dot(NORMAL, halfway), 0.0, 1.0);
	float glint = pow(towards, glitter_power) * glitter + pow(towards, sheen_power) * sheen;
	SPECULAR_LIGHT += glint * facing * ATTENUATION * LIGHT_COLOR * (1.0 - ROUGHNESS);
}
