shader_type spatial;
render_mode cull_back, world_vertex_coords;

// Gaea supplies the surface colour. This shader only draws heightmap LOD, footprints,
// wet prints, the sea's wet shoreline and the moon's baked lighting.
uniform sampler2D heights : filter_linear_mipmap, repeat_disable;
uniform bool relief = false;
uniform ivec2 grid = ivec2(1, 1);
uniform vec2 corner = vec2(0.0);
uniform float pixel = 1.0;
uniform vec3 lod_eye = vec3(0.0);
uniform sampler2D ground_map : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform bool ground_on = false;
uniform sampler2D colour_map : source_color, filter_linear_mipmap, repeat_disable;
uniform bool colour_on = false;
uniform sampler2D base_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform float base_size = 512.0;
uniform float roughness = 0.9;

uniform bool shore_on = false;
uniform float shore_level = -11.0;
uniform float wet_reach = 0.6;
uniform float shore_swash = 0.0;
uniform float swash_period = 7.0;
uniform float swash_spread = 0.02;
uniform float film_fade = 1.5;
uniform float soak_fade = 9.0;
uniform float residue_fade = 3.5;
uniform vec4 wet_tint : source_color = vec4(0.6, 0.6, 0.66, 1.0);
uniform float mark_depth = 0.07;
uniform float mark_darken = 0.04;
uniform float mark_hollow = 0.12;
uniform float mark_wet = 0.85;

global uniform sampler2D marks_map;
global uniform vec4 marks_area;
#include "res://assets/shaders/noise.gdshaderinc"
#include "res://assets/shaders/swash.gdshaderinc"
#include "res://assets/shaders/moon_shade.gdshaderinc"

varying vec3 world_spot;
varying float surface_wet;

vec2 map_uv(vec2 at) {
	return ((at - corner) / pixel + 0.5) / vec2(grid);
}

float height_at(vec2 at, float lod) {
	return textureLod(heights, map_uv(at), lod).r;
}

vec3 facing_at(vec2 at, float footprint) {
	float lod = clamp(log2(max(footprint, 0.0001) / pixel), 0.0, 8.0);
	float reach = pixel * exp2(lod);
	float west = height_at(at - vec2(reach, 0.0), lod);
	float east = height_at(at + vec2(reach, 0.0), lod);
	float north = height_at(at - vec2(0.0, reach), lod);
	float south = height_at(at + vec2(0.0, reach), lod);
	return normalize(vec3(west - east, 2.0 * reach, north - south));
}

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
}

void fragment() {
	vec2 at = world_spot.xz;
	float footprint = max(length(dFdx(at)), length(dFdy(at)));
	vec3 base = relief ? facing_at(at, footprint) : vec3(0.0, 1.0, 0.0);
	vec4 laid = relief && ground_on ? texture(ground_map, map_uv(at)) : vec4(0.0);
	vec3 colour = colour_on ? texture(colour_map, map_uv(at)).rgb
			: texture(base_texture, at / base_size).rgb;
	float markable = (1.0 - smoothstep(0.25, 0.5, laid.r))
			* (1.0 - smoothstep(0.4, 0.6, laid.b));
	vec3 mark = marks_at(at) * markable;
	float trodden = clamp(-mark.x * 2.0, 0.0, 1.0);
	colour *= (1.0 - trodden * mark_darken - clamp(-mark.x, 0.0, 1.0) * mark_hollow)
			* (1.0 + clamp(mark.x, 0.0, 1.0) * mark_hollow * 0.3);
	float wet = marks_wet(at) * mark_wet;
	float film = 0.0;
	float residue = 0.0;
	if (shore_on) {
		wet = max(wet, 1.0 - smoothstep(shore_level, shore_level + wet_reach, world_spot.y));
		if (shore_swash > 0.0 && world_spot.y < shore_level + shore_swash) {
			float phase = swash_phase(at, tide_clock, swash_period, swash_spread);
			vec2 left = swash_left(at, world_spot.y, shore_level, shore_swash, phase,
					swash_period);
			film = exp(-left.x / film_fade);
			wet = max(wet, exp(-left.x / soak_fade) * 0.8);
			float bubbles = smoothstep(0.62, 0.78, noise_slope(at / 0.05 + 3.3).x);
			residue = exp(-left.x / residue_fade) * bubbles * 0.35;
		}
	}
	colour *= mix(vec3(1.0), wet_tint.rgb, max(wet, film * 0.5));
	ALBEDO = mix(colour, vec3(0.9, 0.91, 0.93), residue);
	vec3 marked = normalize(base - vec3(mark.y, 0.0, mark.z) * mark_depth);
	NORMAL = normalize((VIEW_MATRIX * vec4(marked, 0.0)).xyz);
	surface_wet = max(wet, film);
	ROUGHNESS = mix(roughness, 0.15, surface_wet);
}

void light() {
	float shade = with_moon_shade(ATTENUATION, LIGHT,
			normalize((VIEW_MATRIX * vec4(moon_way, 0.0)).xyz), LIGHT_IS_DIRECTIONAL,
			world_spot, INV_VIEW_MATRIX[3].xyz);
	float facing = max(dot(NORMAL, LIGHT), 0.0);
	DIFFUSE_LIGHT += facing * shade * LIGHT_COLOR / PI;
	vec3 halfway = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, halfway), 0.0), 64.0) * surface_wet
			* facing * shade * LIGHT_COLOR * 0.85;
}
