shader_type spatial;
render_mode cull_back, world_vertex_coords;

// Every ground in the game: the heightmap terrain of the world, and the flat sand a battle stands
// on when it runs alone. `Terrain` owns a copy of this material and sets the relief and detail
// groups itself; the sea sets the shore; the tone, ripple, wind, marks, rock and glint
// groups are the look, authored in world/terrain/sand.tres. The wind that laid the ripples keeps
// creeping them downwind (wind.gdshaderinc); the prints feet press come from the map of them that
// follows the party (SandMarks), through two global uniforms: the sand caves into a print, its
// grain and ripples sliding down into it, and it fills back in; a wet foot's print and the drips
// off a wet body darken it until they dry. The ground map beside the heightmap says where rock
// lies whatever the slope (red), where the sand is damp (green) and how alive the ground is
// (blue); without one, rock comes from the slope alone. Where it is most alive, round the river
// and the pools, the ground is dark, clumpy soil the violet of the rock (where GrassField grows
// its grass thickest); less alive, it is dry dirt strewn with gravel, its edge broken up where the
// sand swallows it; the beds are silt; and read at a coarse mip the red says rock is near, and
// stones lie strewn round it, thinning with the distance. The ground map's alpha is the region:
// the white desert (1) as all of the above, where a dry lake's faint damp shows as a crust of salt
// in plates; and outside it the ground is kept plain, after the Amalfi Coast's hills: bare earth
// (a grey-brown, the terra rossa of the forest warmer) where little grows, the dark olive ground
// of the maquis where the scrub grows (`scrub_from` up, in clumps with bare ground between), a
// green floor wherever the life is thick enough for grass (`floor_from` up, so the grass grows out
// of ground its own colour, never out of soil), and a packed-dirt path at the top of the life
// scale (`path_from` up), above any grass, so grass fading into a path passes through nothing but
// grass. Outside the desert the rock is the Amalfi coast's grey limestone (rock.gdshaderinc), and
// where the land comes down to the sea its beach is of pale pebbles, small, close and low in
// contrast.
// A registered colour_map supplies imported albedo when present. The ground map remains data;
// the imported colour keeps its own alignment while normal detail and lighting still apply.
//
// The ground is drawn as patches of one grid, fine near the eye and twice as coarse at every
// doubling of distance (Terrain._select). Near the far end of its level's reach, every other
// vertex folds onto the next coarser grid and reads the next coarser mip of the heights, so two
// levels always meet without a crack. The shading never waits for the geometry: the normal is
// taken from the heights at every pixel, at the finest level the pixel can resolve, so ridges,
// crests and cliffs stay sharp on the coarsest patch; the vertex keeps its true facing all the
// same, for the shadows' bias, or a cliff shadows itself in blotches. The slow noise fields are
// worked out once a vertex, which is most of what keeps the sand cheap, and ground that is surely
// all rock (all red on the map, or steeper than rock ever gives way to sand) skips the sand's
// detail altogether, which is most of the mountains' cost. The light stage is written
// out for one reason: glints must go dark in shadow, and only light() knows (ATTENUATION).

group_uniforms relief;
uniform sampler2D heights : filter_linear_mipmap, repeat_disable;
uniform bool relief = false;
uniform ivec2 grid = ivec2(1, 1);
uniform vec2 corner = vec2(0.0);
uniform float pixel = 1.0;
uniform sampler2D ground_map : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform bool ground_on = false;
uniform sampler2D colour_map : source_color, filter_linear_mipmap, repeat_disable;
uniform bool colour_on = false;

group_uniforms detail;
uniform vec3 lod_eye = vec3(0.0);

group_uniforms shore;
uniform bool shore_on = false;
uniform float shore_level = -11.0;
uniform float wet_reach = 0.6;
uniform float wet_gloss : hint_range(0.0, 1.0) = 0.45;
uniform float shore_swash = 0.0;
uniform float swash_period = 7.0;
uniform float swash_spread = 0.02;
uniform float film_fade = 1.5;
uniform float film_gloss : hint_range(0.0, 1.0) = 0.85;
uniform float soak_fade = 9.0;
uniform float soak_share : hint_range(0.0, 1.0) = 0.8;
uniform float residue_fade = 3.5;
uniform float residue_size = 0.05;
uniform vec4 wet_tint : source_color = vec4(0.6, 0.6, 0.66, 1.0);
uniform float damp_share : hint_range(0.0, 1.0) = 0.55;

group_uniforms tone;
uniform vec4 sand_tint : source_color = vec4(0.92, 0.91, 0.92, 1.0);
uniform vec4 shade_tint : source_color = vec4(0.84, 0.83, 0.85, 1.0);
uniform float tone_length = 40.0;
uniform float tone_swing : hint_range(0.0, 1.0) = 0.6;
uniform float crest_light : hint_range(0.0, 0.2) = 0.04;
uniform float sand_roughness : hint_range(0.0, 1.0) = 0.9;
uniform float soft_wrap : hint_range(0.0, 1.0) = 0.12;
uniform float sheen : hint_range(0.0, 1.0) = 0.08;
uniform float sheen_power = 24.0;

group_uniforms ripples;
uniform vec2 wind = vec2(0.94, 0.34);
uniform float wind_wander : hint_range(0.0, 1.5) = 0.5;
uniform float ripple_length = 0.36;
uniform float ripple_depth : hint_range(0.0, 1.0) = 0.055;
uniform float ripple_bend : hint_range(0.0, 4.0) = 2.2;
uniform float ripple_skew : hint_range(0.0, 0.9) = 0.55;
uniform float ripple_patch : hint_range(0.0, 1.0) = 0.9;
uniform float swell_length = 2.8;
uniform float swell_depth : hint_range(0.0, 1.0) = 0.06;
uniform float grain_length = 0.05;
uniform float grain_depth : hint_range(0.0, 1.0) = 0.24;
uniform float speck_length = 0.025;
uniform float speck_swing : hint_range(0.0, 0.5) = 0.16;
uniform float steep_calm : hint_range(0.0, 1.0) = 0.3;

group_uniforms wind;
uniform float ripple_crawl = 0.04;

group_uniforms marks;
uniform float mark_depth = 0.07;
uniform float mark_darken : hint_range(0.0, 1.0) = 0.04;
uniform float mark_trodden : hint_range(0.0, 1.0) = 0.85;
uniform float mark_sink = 0.03;
uniform float mark_slide = 0.012;
uniform float mark_hollow : hint_range(0.0, 1.0) = 0.12;
uniform float mark_churn = 1.6;
uniform float mark_wet : hint_range(0.0, 1.0) = 0.85;

group_uniforms detail_reach;
uniform float rock_far_from = 0.6;

group_uniforms soil;
uniform vec4 soil_tint : source_color = vec4(0.18, 0.15, 0.21, 1.0);
uniform vec4 moss_tint : source_color = vec4(0.16, 0.19, 0.16, 1.0);
uniform vec4 silt_tint : source_color = vec4(0.3, 0.28, 0.33, 1.0);
uniform vec4 dirt_tint : source_color = vec4(0.32, 0.28, 0.36, 1.0);
uniform float soil_reach = 1.0;
uniform float soil_share : hint_range(0.0, 1.0) = 0.9;
uniform float dirt_from : hint_range(0.0, 1.0) = 0.08;
uniform float lush_from : hint_range(0.0, 1.0) = 0.4;
uniform float lush_full : hint_range(0.0, 1.0) = 0.75;
uniform float gravel_most : hint_range(0.0, 1.0) = 0.15;
uniform float clod_size = 0.18;

group_uniforms stones;
uniform vec4 stone_tint : source_color = vec4(0.46, 0.42, 0.5, 1.0);
uniform vec4 stone_pale : source_color = vec4(0.74, 0.71, 0.77, 1.0);
uniform float stone_reach = 4.5;
uniform float stone_size = 0.14;
uniform float rubble_size = 0.45;
uniform float stone_most : hint_range(0.0, 1.0) = 0.3;
uniform float stone_patch = 4.0;

group_uniforms brushwork;
uniform vec2 brush_sweep = vec2(9.0, 2.6);
uniform vec2 brush_spacing = vec2(0.05, 0.11);
uniform float brush_depth = 0.0035;
uniform float brush_shade : hint_range(0.0, 0.3) = 0.08;
uniform float brush_ripples : hint_range(0.0, 1.0) = 0.35;
uniform float paint_bands : hint_range(0.0, 1.0) = 0.2;
uniform float paint_edges = 0.9;

group_uniforms regions;
uniform float region_reach = 2.5;
uniform float region_ragged : hint_range(0.0, 1.0) = 0.3;
uniform vec4 beach_tint : source_color = vec4(0.64, 0.61, 0.56, 1.0);
uniform vec4 beach_shade : source_color = vec4(0.5, 0.48, 0.45, 1.0);
uniform vec4 pebble_tint : source_color = vec4(0.68, 0.66, 0.62, 1.0);
uniform vec4 pebble_dark : source_color = vec4(0.52, 0.51, 0.49, 1.0);
uniform float beach_pebbles : hint_range(0.0, 1.0) = 0.9;
uniform float beach_ripples : hint_range(0.0, 1.0) = 0.0;
uniform vec4 earth_tint : source_color = vec4(0.44, 0.4, 0.34, 1.0);
uniform vec4 woods_earth_tint : source_color = vec4(0.5, 0.32, 0.22, 1.0);
uniform vec4 scrub_tint : source_color = vec4(0.18, 0.24, 0.11, 1.0);
uniform vec4 scrub_light : source_color = vec4(0.36, 0.4, 0.24, 1.0);
uniform vec4 scrub_bare : source_color = vec4(0.4, 0.38, 0.3, 1.0);
uniform float scrub_from : hint_range(0.0, 1.0) = 0.49;
uniform vec4 floor_tint : source_color = vec4(0.27, 0.39, 0.13, 1.0);
uniform vec4 floor_shade : source_color = vec4(0.25, 0.36, 0.12, 1.0);
uniform vec4 path_tint : source_color = vec4(0.6, 0.44, 0.32, 1.0);
uniform vec4 path_edge : source_color = vec4(0.5, 0.35, 0.25, 1.0);
uniform float path_from : hint_range(0.0, 1.0) = 0.9;
uniform float floor_from : hint_range(0.0, 1.0) = 0.6;

group_uniforms salt;
uniform vec4 salt_tint : source_color = vec4(0.95, 0.95, 0.97, 1.0);
uniform vec4 salt_ridge : source_color = vec4(0.87, 0.86, 0.88, 1.0);
uniform float salt_plate = 1.8;
uniform float salt_tilt : hint_range(0.0, 1.0) = 0.12;

group_uniforms glints;
uniform float glint_size = 0.05;
uniform float glint_share : hint_range(0.0, 1.0) = 0.12;
uniform float glint_strength = 3.0;
uniform float glint_sharpness = 80.0;
group_uniforms;

varying vec3 world_spot;
varying vec3 broad_field;
varying vec3 glint_facet;
varying float glint_power;
varying float paint_broken;

#include "res://assets/shaders/noise.gdshaderinc"
#include "res://assets/shaders/wind.gdshaderinc"
#include "res://assets/shaders/rock.gdshaderinc"
#include "res://assets/shaders/paint.gdshaderinc"

global uniform sampler2D marks_map;
global uniform vec4 marks_area;
#include "res://assets/shaders/swash.gdshaderinc"
#include "res://assets/shaders/moon_shade.gdshaderinc"
#include "res://assets/shaders/lava.gdshaderinc"

// Two octaves only: enough for the fields that change over tens of metres.
float fbm_soft(vec2 at) {
	return noise_slope(at).x * 0.67 + noise_slope(at * 2.03 + vec2(17.1, 9.4)).x * 0.33;
}

// The slow fields, which the relief works out once a vertex rather than once a pixel: the tone of
// the sand, where ripples gather, and how far the wind turns from its heading.
vec3 broad(vec2 at) {
	return vec3(fbm_soft(at / tone_length), fbm_soft(at / 11.0 + 3.7), fbm_soft(at / 34.0 + 21.0));
}

// Where a spot on the map falls on the heightmap and the ground map, which share one grid.
vec2 map_uv(vec2 at) {
	return ((at - corner) / pixel + 0.5) / vec2(grid);
}

// The ground's height at a spot on the map, bilinear, from a mip of the heights.
float height_at(vec2 at, float lod) {
	return textureLod(heights, map_uv(at), lod).r;
}

// The ground's facing at a spot, from the heights around it, as finely as a pixel can show.
vec3 facing_at(vec2 at, float footprint) {
	float lod = clamp(log2(max(footprint, 0.0001) / pixel), 0.0, 8.0);
	float reach = pixel * exp2(lod);
	float west = height_at(at - vec2(reach, 0.0), lod);
	float east = height_at(at + vec2(reach, 0.0), lod);
	float north = height_at(at - vec2(0.0, reach), lod);
	float south = height_at(at + vec2(0.0, reach), lod);
	return normalize(vec3(west - east, 2.0 * reach, north - south));
}

// How far a spot stands proud of the ground a couple of metres round it: above zero on crests and
// edges, below it in creases.
float proudness(vec2 at) {
	float centre = height_at(at, 1.0);
	float around = height_at(at + vec2(2.0, 0.0), 1.0) + height_at(at - vec2(2.0, 0.0), 1.0)
			+ height_at(at + vec2(0.0, 2.0), 1.0) + height_at(at - vec2(0.0, 2.0), 1.0);
	return centre - around * 0.25;
}


// The way the wind lays the ripples, turned by a slow field so it wanders across the sands.
vec2 wind_at(float wander) {
	float swing = (wander - 0.5) * wind_wander * 2.0;
	return mat2(vec2(cos(swing), sin(swing)), vec2(-sin(swing), cos(swing))) * normalize(wind);
}

// The marks feet leave in the sand, from the map of them that follows the party (SandMarks): how
// far the sand is pressed down (below zero) or heaped up round a print (above), and its slope
// along x and along z; nothing outside the map.
vec3 marks_at(vec2 at) {
	if (marks_area.z <= 0.0) {
		return vec3(0.0);
	}
	vec2 uv = (at - marks_area.xy) / marks_area.zw;
	float inside = min(min(uv.x, uv.y), min(1.0 - uv.x, 1.0 - uv.y));
	if (inside <= 0.0) {
		return vec3(0.0);
	}
	vec2 texel = 1.0 / vec2(textureSize(marks_map, 0));
	vec2 cell = marks_area.zw * texel;
	float here = textureLod(marks_map, uv, 0.0).r;
	float east = textureLod(marks_map, uv + vec2(texel.x, 0.0), 0.0).r;
	float west = textureLod(marks_map, uv - vec2(texel.x, 0.0), 0.0).r;
	float south = textureLod(marks_map, uv + vec2(0.0, texel.y), 0.0).r;
	float north = textureLod(marks_map, uv - vec2(0.0, texel.y), 0.0).r;
	return vec3(here, (east - west) / (2.0 * cell.x), (south - north) / (2.0 * cell.y))
			* smoothstep(0.0, 0.05, inside);
}

// How wet the prints and drips of wet bodies left the sand at a spot (0 to 1).
float marks_wet(vec2 at) {
	if (marks_area.z <= 0.0) {
		return 0.0;
	}
	vec2 uv = (at - marks_area.xy) / marks_area.zw;
	if (min(min(uv.x, uv.y), min(1.0 - uv.x, 1.0 - uv.y)) <= 0.0) {
		return 0.0;
	}
	return textureLod(marks_map, uv, 0.0).g;
}

// Stones strewn over the ground, one to a cell of a grid of `size`, a cell holding one as often as
// `share` says, each an uneven oval of its own size and turn: how much of the spot a stone covers
// (x, 0 to 1), which way its dome tilts there (yz), and which stone it is (w, for its colour).
// Where a stone would be finer than a pixel it gives way to a soft shade.
vec4 strewn_stones(vec2 at, float size, float share, float footprint) {
	if (share <= 0.0) {
		return vec4(0.0);
	}
	if (footprint > size * 0.6) {
		return vec4(share * 0.35, 0.0, 0.0, 0.5);
	}
	vec2 cell = floor(at / size);
	vec4 found = vec4(0.0);
	for (int row = -1; row <= 1; row++) {
		for (int column = -1; column <= 1; column++) {
			vec2 id = cell + vec2(float(column), float(row));
			if (hash21(id + 9.7) > share) {
				continue;
			}
			vec2 luck = hash22(id + 3.1);
			vec2 middle = (id + 0.2 + luck * 0.6) * size;
			float turn = hash21(id + 5.9) * TAU;
			vec2 across = vec2(cos(turn), sin(turn));
			vec2 off = at - middle;
			off = vec2(dot(off, across), dot(off, vec2(-across.y, across.x)));
			vec2 radius = size * vec2(0.22 + 0.3 * luck.x, 0.16 + 0.22 * luck.y);
			vec2 inside = off / radius;
			float reach = length(inside);
			if (reach < 1.0 && reach < 1.0 - found.x + 0.001) {
				float dome = sqrt(max(1.0 - reach * reach, 0.04));
				vec2 lean = -inside / dome * 0.7;
				lean = lean.x * across + lean.y * vec2(-across.y, across.x);
				found = vec4(1.0 - smoothstep(0.85, 1.0, reach), lean, hash21(id + 1.3));
			}
		}
	}
	return found;
}

// A dry lake's crust of salt at a spot: plates a metre or so across, each tilted its own way,
// their pressed-up edges greyer (x, 0 to 1 on an edge) and how a plate tilts the facing (yz),
// fading to an even crust where a plate is finer than a pixel.
vec3 salt_crust(vec2 at, float footprint) {
	float fine = 1.0 - smoothstep(salt_plate * 0.05, salt_plate * 0.2, footprint);
	if (fine <= 0.0) {
		return vec3(0.0);
	}
	vec2 warped = at + (vec2(noise_slope(at * 0.9 + 1.7).x, noise_slope(at * 0.9 + 8.3).x) - 0.5)
			* salt_plate * 0.5;
	vec4 plate = rock_blocks(warped / salt_plate);
	float width = 0.03 + 0.05 * noise_slope(at * 1.3 + 4.1).x;
	float formed = smoothstep(0.35, 0.65, noise_slope(at / (salt_plate * 5.0) + 2.2).x);
	float edge = (1.0 - smoothstep(width * 0.5, width, plate.z)) * formed;
	return vec3(edge, (plate.xy - 0.5) * salt_tilt * formed) * fine;
}

// The slope of one set of wind ripples at a spot, and how high its crest stands there (-1 to 1).
// The wind that laid them keeps creeping them downwind, `crawl` metres a second.
vec2 ripple_slope(vec2 at, vec2 way, float span, float bend, float crawl, out float crest) {
	float drift_scale = span * 7.0;
	vec3 drift = noise_slope(at / drift_scale);
	float phase = (dot(at, way) - TIME * crawl) / span + drift.x * bend;
	vec2 phase_rate = way / span + drift.yz / drift_scale * bend;
	float turn = phase * TAU;
	float bent = turn + ripple_skew * sin(turn);
	crest = sin(bent);
	float rate = cos(bent) * (1.0 + ripple_skew * cos(turn));
	return rate * phase_rate * span;
}

// Lays the volcano over the ground worked out so far: its black ground, the glow of the lava on
// it, and the lava itself where the lava map says, carried down the slope of the ground under it;
// `covered` says how much of the sand's own glints and brushwork it has covered.
void lay_volcano(vec2 at, float footprint, float rocky, inout vec3 normal, inout vec3 albedo,
		inout float roughness, inout vec3 emission, out float covered, mat4 view) {
	covered = 0.0;
	vec4 lava = lava_laid(at, 0.0);
	if (lava.b > 0.0) {
		albedo = mix(albedo, volcanic_ground(at, rocky), lava.b);
		roughness = mix(roughness, mix(0.95, 0.7, rocky), lava.b);
		covered = lava.b;
	}
	if (lava.g > 0.0) {
		emission = albedo * lava_colour(0.45) * lava.g * lava.g * LAVA_GLOW;
	}
	float edge = lava.r + (noise_slope(at * 1.3 + 2.2).x - 0.5) * 0.12;
	if (edge < 0.4) {
		return;
	}
	float molten_here = smoothstep(0.45, 0.55, edge);
	float banked = smoothstep(0.4, 0.95, lava_laid(at, 2.0).r);
	float heat = lava.a * mix(0.55, 1.0, banked);
	vec3 slope_facing = facing_at(at, 3.0);
	vec2 downhill = slope_facing.xz / max(slope_facing.y, 0.2);
	float speed = clamp(length(downhill) * 3.0, 0.0, 1.4) * banked;
	vec2 churn = (noise_slope(at * 0.03 + 5.5).yz) * 0.1;
	vec2 flow = downhill / max(length(downhill), 0.0001) * speed + churn;
	vec4 surface = lava_surface(at, flow, heat, footprint);
	float molten = surface.x;
	float shimmer = 0.9 + 0.1 * sin(TIME * 1.7 + at.x * 0.3 + at.y * 0.2);
	vec3 crust = mix(vec3(0.028, 0.025, 0.027), vec3(0.06, 0.045, 0.04), surface.w);
	vec3 glow = lava_colour(surface.w * mix(0.55, 0.85, molten)) * shimmer
			* (molten * mix(LAVA_CRACKS, LAVA_HOT, heat) + (1.0 - molten) * 0.06 * heat);
	vec3 plated = normalize(facing_at(at, footprint) - vec3(surface.y, 0.0, surface.z) * 0.5);
	albedo = mix(albedo, mix(crust, vec3(0.2, 0.05, 0.02), molten), molten_here);
	emission = mix(emission, glow, molten_here);
	roughness = mix(roughness, mix(0.38, 0.85, molten), molten_here);
	normal = normalize(mix(normal, normalize((view * vec4(plated, 0.0)).xyz), molten_here));
	covered = max(covered, molten_here);
}

void vertex() {
	NORMAL = vec3(0.0, 1.0, 0.0);
	if (relief) {
		float cell = INSTANCE_CUSTOM.x;
		float base = VERTEX.y;
		vec2 at = round(VERTEX.xz / cell) * cell;
		float near = base + height_at(at, INSTANCE_CUSTOM.w);
		float gap = distance(vec3(at.x, near, at.y), lod_eye);
		float morph = clamp((gap - INSTANCE_CUSTOM.y)
				/ max(INSTANCE_CUSTOM.z - INSTANCE_CUSTOM.y, 0.001), 0.0, 1.0);
		at -= mod(round(at / cell), 2.0) * cell * morph;
		VERTEX = vec3(at.x, base + height_at(at, INSTANCE_CUSTOM.w + morph), at.y);
		NORMAL = facing_at(at, cell);
	}
	world_spot = VERTEX;
	broad_field = relief ? broad(world_spot.xz) : vec3(0.5);
}

void fragment() {
	vec2 at = world_spot.xz;
	float footprint = max(length(dFdx(at)), length(dFdy(at)));
	vec3 base = relief ? facing_at(at, footprint) : vec3(0.0, 1.0, 0.0);
	float steep = 1.0 - base.y;

	vec3 field = relief ? broad_field : broad(at);
	vec3 sand = mix(sand_tint.rgb, shade_tint.rgb, clamp((0.55 - field.x) * 2.0, 0.0, 1.0)
			* tone_swing);

	vec2 painted_at = brushwork > 0.0 ? at + brush_warp(at, paint_edges) : at;
	vec4 laid = relief && ground_on ? texture(ground_map, map_uv(painted_at)) : vec4(0.0);
	float life = relief && ground_on ? textureLod(ground_map, map_uv(painted_at), soil_reach).b
			: 0.0;
	float near_rock = relief && ground_on
			? textureLod(ground_map, map_uv(at), stone_reach).r : 0.0;
	float region = relief && ground_on ? textureLod(ground_map, map_uv(at), region_reach).a : 1.0;
	region += ((noise_slope(at * 0.05 + 5.1).x - 0.5) * 0.7
			+ (noise_slope(at * 0.3 + 1.7).x - 0.5) * 0.3) * region_ragged;
	float desert = smoothstep(0.56, 0.94, region);
	float woods = 1.0 - smoothstep(0.06, 0.44, region);
	bool rock_far = footprint > rock_far_from;
	float rock_share = 1.0;
	vec3 imported_shade = vec3(1.0);
	if (relief && (laid.r > 0.97 || steep > rock_full + 0.15)) {
		float rock_noise = 0.5;
		vec4 bare_fractures = vec4(0.0);
		vec4 bare_grit = vec4(0.0);
		vec3 bare = base;
		float proud = 0.0;
		if (rock_far) {
			rock_noise = noise_slope(at / 3.0 + 11.0).x;
		} else {
			rock_noise = rock_grain(world_spot, base);
			bare_fractures = rock_fractures(world_spot, base, footprint);
			bare_grit = rock_grit_detail(world_spot, base, footprint);
			float carved = 1.0 - (1.0 - desert) * 0.7;
			bare = normalize(base - (rock_bumps(world_spot, base, footprint)
					+ bare_fractures.xyz + bare_grit.xyz) * carved);
			bare = normalize(mix(bare, limestone_facing(world_spot, bare), 1.0 - desert));
			proud = proudness(at);
		}
		NORMAL = normalize((VIEW_MATRIX * vec4(bare, 0.0)).xyz);
		ALBEDO = rock_colour_of(world_spot, base, rock_noise, bare_fractures.w, proud,
				bare_grit.w, 1.0 - desert);
		ROUGHNESS = rock_roughness;
		glint_power = 0.0;
		paint_broken = 0.0;
		glint_facet = NORMAL;
	} else {
		float tone = clamp((0.55 - field.x) * 2.0, 0.0, 1.0) * tone_swing;
		float ragged = (noise_slope(at * 0.6 + 4.4).x - 0.5) * 0.12
				+ (noise_slope(at * 3.0 + 1.2).x - 0.5) * 0.05;
		float land = 1.0 - desert;
		float near_sea = shore_on ? 1.0 - smoothstep(shore_level + 14.0, shore_level + 18.0,
				world_spot.y) : 0.0;
		float beach = land * near_sea * (1.0 - smoothstep(0.06, 0.14, life + ragged * 0.5));
		sand = mix(sand, mix(beach_tint.rgb, beach_shade.rgb, tone), land);
		if (land > 0.0) {
			float swing = noise_slope(at * 0.12 + 9.7).x * 0.6 + noise_slope(at * 0.5 + 2.2).x * 0.4;
			vec3 earth = mix(earth_tint.rgb, woods_earth_tint.rgb, woods) * (0.9 + 0.2 * swing);
			float clumps = noise_slope(at * 0.45 + 3.3).x * 0.6 + noise_slope(at * 1.6 + 8.8).x
					* 0.4;
			vec3 scrub = mix(scrub_tint.rgb, scrub_light.rgb, smoothstep(0.45, 0.8, swing));
			scrub = mix(scrub, scrub_bare.rgb, smoothstep(0.62, 0.8, clumps) * 0.7);
			scrub *= 0.85 + 0.3 * smoothstep(0.2, 0.6, clumps);
			vec3 ground = mix(earth, scrub, smoothstep(scrub_from, scrub_from + 0.05, life + ragged
					* 0.3));
			float greened = smoothstep(floor_from - 0.02, floor_from + 0.06, life + ragged * 0.5);
			ground = mix(ground, mix(floor_shade.rgb, floor_tint.rgb, swing), greened);
			float path_in = smoothstep(path_from, path_from + 0.04, life + ragged * 0.15);
			path_in *= 1.0 - smoothstep(0.02, 0.2, desert);
			float path_middle = smoothstep(path_from + 0.03, path_from + 0.08, life);
			ground = mix(ground, mix(path_edge.rgb, path_tint.rgb, path_middle)
					* (0.94 + 0.12 * swing), path_in);
			sand = mix(sand, mix(ground, sand, beach), land);
		}
		float salt = desert * smoothstep(0.06, 0.14, laid.g)
				* (1.0 - smoothstep(0.3, 0.42, laid.g));
		float wet = laid.g * damp_share * (1.0 - salt);
		float film = 0.0;
		float soak = 0.0;
		float residue = 0.0;
		if (shore_on) {
			wet = max(wet, 1.0 - smoothstep(shore_level, shore_level + wet_reach, world_spot.y));
			if (shore_swash > 0.0 && world_spot.y < shore_level + shore_swash) {
				float phase = swash_phase(at, tide_clock, swash_period, swash_spread);
				vec2 left = swash_left(at, world_spot.y, shore_level, shore_swash, phase,
						swash_period);
				film = exp(-left.x / film_fade);
				soak = exp(-left.x / soak_fade) * soak_share;
				float bubbles = smoothstep(0.62, 0.78, noise_slope(at / residue_size + 3.3).x)
						* smoothstep(0.35, 0.65, noise_slope(at / (residue_size * 12.0) + 7.1).x);
				float line = smoothstep(0.8, 0.97, left.y) * (1.0 - smoothstep(0.97, 1.0, left.y));
				residue = exp(-left.x / residue_fade) * max(bubbles * 0.7, line
						* smoothstep(0.3, 0.6, noise_slope(at / (residue_size * 4.0)).x));
				residue *= 1.0 - smoothstep(residue_size * 0.3, residue_size, footprint) * 0.6;
			}
		}
		float fertile = smoothstep(dirt_from, dirt_from + 0.12, life + ragged) * soil_share
				* desert;
		float lush = smoothstep(lush_from, lush_full, life + ragged);
		float silt = smoothstep(0.45, 0.85, laid.g);
		float gravel = 0.0;
		if (fertile > 0.0) {
			float clods = noise_slope(at / clod_size + 2.7).x * 0.6
					+ noise_slope(at / (clod_size * 4.0) + 8.1).x * 0.4;
			vec3 soil = mix(soil_tint.rgb, moss_tint.rgb, smoothstep(0.45, 0.8, clods));
			soil = mix(soil, silt_tint.rgb, silt);
			vec3 dirt = mix(dirt_tint.rgb, soil_tint.rgb, smoothstep(0.55, 0.9, clods) * 0.4);
			sand = mix(sand, mix(dirt, soil, lush) * (0.9 + 0.2 * clods), fertile);
			gravel = fertile * (1.0 - lush);
		}
		vec3 crust = vec3(0.0);
		if (salt > 0.0) {
			salt *= 1.0 - fertile;
			crust = salt_crust(at, footprint);
			sand = mix(sand, mix(salt_tint.rgb, salt_ridge.rgb, crust.x), salt);
		}
		wet = max(wet, marks_wet(at) * mark_wet);
		sand = mix(sand, wet_tint.rgb, max(max(wet * (1.0 - fertile * 0.5), film * 0.5), soak));
		imported_shade *= mix(vec3(1.0), wet_tint.rgb,
				max(max(wet * (1.0 - fertile * 0.5), film * 0.5), soak));
		float speck_fine = 1.0 - smoothstep(speck_length * 0.4, speck_length * 1.2, footprint);
		float speck_mid = 1.0 - smoothstep(speck_length * 1.2, speck_length * 3.5, footprint);
		float grainy = (noise_slope(at / (speck_length * 9.0) + 2.4).x - 0.5) * 0.2;
		if (speck_mid > 0.0) {
			grainy += (noise_slope(at / (speck_length * 3.0) + 6.1).x - 0.5) * speck_mid * 0.3;
			if (speck_fine > 0.0) {
				grainy += (noise_slope(at / speck_length + 1.3).x - 0.5) * speck_fine * 0.5;
			}
		}
		sand *= 1.0 + grainy * speck_swing * 2.0 * (1.0 - 0.85 * brushwork);

		vec3 mark = marks_at(at);
		vec3 view_world = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec2 sunk = view_world.xz / max(view_world.y, 0.3) * mark.x * mark_sink;
		vec2 moved_at = at + sunk - mark.yz * mark_slide;

		float calm = (1.0 - smoothstep(steep_calm * 0.5, steep_calm, steep))
				* (1.0 - max(wet, soak) * 0.85) * (1.0 - fertile * 0.85)
				* (desert + beach * beach_ripples) * (1.0 - salt);
		float patchy = mix(1.0 - ripple_patch, 1.0, smoothstep(0.3, 0.7, field.y));
		vec2 way = wind_at(field.z);
		vec2 stroke_way = vec2(-way.y, way.x);
		float slope_length = length(base.xz);
		if (slope_length > 0.001) {
			vec2 contour = vec2(-base.z, base.x) / slope_length;
			contour *= sign(dot(contour, stroke_way) + 0.0001);
			stroke_way = normalize(mix(stroke_way, contour, smoothstep(0.03, 0.2, slope_length)));
		}
		vec3 bristles = brushwork > 0.0 ? brush_marks(moved_at, stroke_way, brush_sweep,
				brush_spacing, footprint) * (1.0 - fertile) * (1.0 - max(wet, soak) * 0.7)
				: vec3(0.0);
		paint_broken = bristles.x;
		sand *= 1.0 + bristles.x * brush_shade * brushwork;
		float crest = 0.0;
		float swell_crest = 0.0;
		vec2 tilt = vec2(0.0);
		float ripple_fade = 1.0 - smoothstep(ripple_length * 0.12, ripple_length * 0.35,
				footprint);
		if (ripple_fade * calm > 0.0) {
			tilt += ripple_slope(moved_at, way, ripple_length, ripple_bend, ripple_crawl, crest)
					* ripple_depth * ripple_fade * calm * patchy
					* mix(1.0, brush_ripples, brushwork);
		}
		float swell_fade = 1.0 - smoothstep(swell_length * 0.12, swell_length * 0.35, footprint);
		if (swell_fade * calm > 0.0) {
			vec2 swell_way = mat2(vec2(0.96, 0.28), vec2(-0.28, 0.96)) * way;
			tilt += ripple_slope(moved_at, swell_way, swell_length, ripple_bend * 0.6,
					ripple_crawl * 0.25, swell_crest)
					* swell_depth * swell_fade * calm;
		}
		float grain_fade = 1.0 - smoothstep(grain_length * 0.25, grain_length * 0.8, footprint);
		float trodden = clamp(-mark.x * 2.0, 0.0, 1.0);
		tilt += bristles.yz * brush_depth * brushwork;
		if (grain_fade > 0.0) {
			tilt += noise_slope(moved_at / grain_length + 5.3).yz * grain_depth * grain_fade
					* (1.0 - 0.85 * brushwork)
					* (1.0 + trodden * mark_churn);
		}
		if (fertile > 0.0) {
			tilt += noise_slope(at / clod_size + 2.7).yz * 0.08 * fertile
					* (1.0 - smoothstep(clod_size * 0.2, clod_size * 0.6, footprint));
		}
		tilt = mix(tilt, crust.yz, salt);

		float rocky = smoothstep(rock_from - 0.1, rock_full, steep);
		vec3 rock = rock_tint.rgb;
		vec4 fractures = vec4(0.0);
		vec4 grit = vec4(0.0);
		if (rocky > 0.0 || laid.r > 0.0) {
			float rock_noise = rock_far ? noise_slope(at / 3.0 + 11.0).x
					: rock_grain(world_spot, base);
			float scree = laid.r + (rock_noise - 0.5) * 0.4 + (noise_slope(at * 1.7).x - 0.5) * 0.5
					+ (noise_slope(at * 7.0 + 2.9).x - 0.5) * 0.12;
			float scree_edge = max(footprint * 0.35, 0.015);
			rocky = max(smoothstep(rock_from, rock_full, steep + (rock_noise - 0.5) * 0.2),
					smoothstep(0.5 - scree_edge, 0.5 + scree_edge, scree));
			float proud = 0.0;
			if (!rock_far) {
				fractures = rock_fractures(world_spot, base, footprint);
				grit = rock_grit_detail(world_spot, base, footprint);
				proud = relief ? proudness(at) : 0.0;
			}
			rock = rock_colour_of(world_spot, base, rock_noise, fractures.w, proud, grit.w,
					1.0 - desert);
		}
		tilt *= 1.0 - rocky;
		trodden *= 1.0 - rocky;
		tilt = tilt * (1.0 - trodden * mark_trodden * 0.6) + mark.yz * mark_depth * (1.0 - rocky);
		sand *= 1.0 - trodden * mark_darken - clamp(-mark.x, 0.0, 1.0) * mark_hollow;
		sand *= 1.0 + clamp(mark.x, 0.0, 1.0) * mark_hollow * 0.3;
		imported_shade *= (1.0 - trodden * mark_darken
				- clamp(-mark.x, 0.0, 1.0) * mark_hollow)
				* (1.0 + clamp(mark.x, 0.0, 1.0) * mark_hollow * 0.3);

		float strewn = smoothstep(0.04, 0.35, near_rock) * (1.0 - rocky) * stone_most
				* smoothstep(0.3, 0.75, noise_slope(at / stone_patch + 6.6).x);
		strewn = max(max(strewn, silt * 0.06), gravel * gravel_most) * desert;
		float pebbled = beach * beach_pebbles * (1.0 - rocky);
		strewn = max(strewn, pebbled);
		vec4 stone = strewn_stones(at, stone_size, strewn, footprint);
		vec4 rubble = strewn_stones(at + 17.3, rubble_size, strewn * strewn * 0.6
				* (1.0 - pebbled), footprint);
		if (rubble.x > stone.x) {
			stone = rubble;
		}
		if (stone.x > 0.0) {
			vec3 pebble = mix(stone_tint.rgb, stone_pale.rgb, stone.w);
			pebble = mix(pebble, dirt_tint.rgb * 1.25, gravel * 0.7);
			pebble = mix(pebble, mix(pebble_dark.rgb, pebble_tint.rgb, stone.w), pebbled);
			sand = mix(sand, pebble, stone.x);
			tilt = mix(tilt, stone.yz * (0.8 - pebbled * 0.5), stone.x);
		}

		vec3 detailed = normalize(base - vec3(tilt.x, 0.0, tilt.y));
		if (rocky > 0.0 && !rock_far) {
			detailed = normalize(detailed - (rock_bumps(world_spot, base, footprint)
					+ fractures.xyz + grit.xyz) * rocky * (1.0 - (1.0 - desert) * 0.7));
			detailed = normalize(mix(detailed, limestone_facing(world_spot, detailed),
					rocky * (1.0 - desert)));
			paint_broken *= 1.0 - rocky;
		}
		NORMAL = normalize((VIEW_MATRIX * vec4(detailed, 0.0)).xyz);
		ALBEDO = mix(sand * (1.0 + crest * crest_light * ripple_fade * calm * patchy), rock,
				rocky);
		ALBEDO = mix(ALBEDO, vec3(0.9, 0.91, 0.93), residue);
		ROUGHNESS = mix(mix(mix(mix(sand_roughness, 0.97, max(fertile, land * (1.0 - beach))),
				1.0 - wet_gloss, wet),
				1.0 - film_gloss, film), rock_roughness, rocky);

		float glint_fade = 1.0 - smoothstep(glint_size * 0.35, glint_size * 0.9, footprint);
		glint_power = 0.0;
		glint_facet = NORMAL;
		if (glint_fade > 0.0) {
			vec2 grain_cell = floor(at / glint_size);
			vec2 luck = hash22(grain_cell + 0.37);
			float chosen = step(1.0 - glint_share, hash21(grain_cell + 7.1));
			vec2 inside = fract(at / glint_size) - 0.5 - (luck - 0.5) * 0.5;
			float speck = 1.0 - smoothstep(0.12, 0.3, length(inside));
			glint_power = chosen * speck * glint_fade * glint_strength * (1.0 - rocky)
					* max(calm, salt) * (1.0 - fertile) * desert;
			vec3 facet = normalize(detailed + vec3(luck.x - 0.5, 0.0, luck.y - 0.5) * 0.9);
			glint_facet = normalize((VIEW_MATRIX * vec4(facet, 0.0)).xyz);
		}
		rock_share = rocky;
	}
	if (relief && colour_on) {
		ALBEDO = texture(colour_map, map_uv(at)).rgb * imported_shade;
	}
	if (relief) {
		float covered = 0.0;
		lay_volcano(at, footprint, rock_share, NORMAL, ALBEDO, ROUGHNESS, EMISSION, covered,
				VIEW_MATRIX);
		glint_power *= 1.0 - covered;
		paint_broken *= 1.0 - covered;
	}
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float wrapped = clamp((facing + soft_wrap) / (1.0 + soft_wrap), 0.0, 1.0);
	float shade = brush_shadow(with_moon_shade(ATTENUATION, LIGHT,
			normalize((VIEW_MATRIX * vec4(moon_way, 0.0)).xyz), LIGHT_IS_DIRECTIONAL, world_spot,
			INV_VIEW_MATRIX[3].xyz), paint_broken);
	DIFFUSE_LIGHT += brush_light(wrapped * shade, paint_broken, paint_bands) * LIGHT_COLOR / PI;
	vec3 halfway = normalize(LIGHT + VIEW);
	float lit = clamp(facing, 0.0, 1.0);
	float shine = pow(clamp(dot(NORMAL, halfway), 0.0, 1.0), sheen_power) * sheen;
	SPECULAR_LIGHT += shine * lit * shade * LIGHT_COLOR;
	if (glint_power > 0.0) {
		float spark = pow(clamp(dot(reflect(-LIGHT, glint_facet), VIEW), 0.0, 1.0),
				glint_sharpness);
		SPECULAR_LIGHT += spark * glint_power * lit * shade * LIGHT_COLOR;
	}
}
