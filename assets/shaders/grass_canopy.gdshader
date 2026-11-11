shader_type spatial;
render_mode cull_back, world_vertex_coords, depth_draw_opaque;

// Terrain-conforming grass seen beyond individual blades, with no distance limit.
#include "res://assets/shaders/noise.gdshaderinc"
#include "res://assets/shaders/wind.gdshaderinc"
#include "res://assets/shaders/blade.gdshaderinc"

group_uniforms ground;
#include "res://assets/shaders/terrain_relief.gdshaderinc"
uniform sampler2D ground_map : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform float life_from : hint_range(0.0, 1.0) = 0.12;
uniform float life_full : hint_range(0.0, 1.0) = 0.75;
uniform float life_most = 2.0;
uniform float rock_from : hint_range(0.0, 1.0) = 0.25;
uniform float damp_most : hint_range(0.0, 1.0) = 0.55;
uniform float sea_level = -11.0;
uniform float root_sink = 0.04;
uniform bool masked = false;
uniform sampler2D growth_mask : filter_linear, repeat_disable, hint_default_black;
uniform vec4 mask_area = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 regions = vec2(-1.0, 2.0);

group_uniforms field;
uniform float clump_size = 1.6;
uniform float height_swing : hint_range(0.0, 1.0) = 0.45;
uniform float lean = 0.35;
uniform float drift_size = 9.0;
uniform float blend : hint_range(0.0, 1.0) = 0.0;
uniform vec3 handover = vec3(1000.0, 1001.0, 1.0);
group_uniforms;

uniform vec2 cover_between = vec2(8.0, 16.0);
varying vec3 world_spot;

// How much grass a spot of the map carries, 0 to 1: as the mask says, or as alive as the ground
// map says without one; none on rock or wet ground.
float richness(vec2 at, vec4 laid) {
	float grows = laid.b * smoothstep(regions.x - 0.12, regions.x + 0.12, laid.a)
			* (1.0 - smoothstep(regions.y - 0.12, regions.y + 0.12, laid.a));
	if (masked) {
		vec2 uv = (at - mask_area.xy) / mask_area.zw;
		grows = uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0
				? textureLod(growth_mask, uv, 0.0).r : 0.0;
	}
	return smoothstep(life_from, life_full, grows)
			* (1.0 - smoothstep(life_most - 0.03, life_most, masked ? 0.0 : laid.b))
			* (1.0 - smoothstep(rock_from - 0.1, rock_from, laid.r))
			* (1.0 - smoothstep(damp_most - 0.1, damp_most, laid.g));
}

void vertex() {
	terrain_vertex(VERTEX, NORMAL, INSTANCE_CUSTOM);
	VERTEX.y += blade_height * 0.4;
	world_spot = VERTEX;
}

void fragment() {
	vec2 at = world_spot.xz;
	float away = distance(world_spot, CAMERA_POSITION_WORLD);
	float cover = smoothstep(cover_between.x, cover_between.y, away);
	if (cover <= 0.0 || world_spot.y - blade_height * 0.4 < sea_level + 0.1) {
		discard;
	}
	vec4 laid = texture(ground_map, map_uv(at));
	float rich = richness(at, laid);
	if (rich * cover <= dither(FRAGCOORD.xy)) {
		discard;
	}
	float footprint = max(length(dFdx(at)), length(dFdy(at)));
	vec3 facing = mix(facing_at(at, footprint), vec3(0.0, 1.0, 0.0), blend);
	NORMAL = normalize((VIEW_MATRIX * vec4(facing, 0.0)).xyz);
	float drift = noise_slope(at / (drift_size * 1.7) + 8.3).x;
	float tone = 0.1 + drift * 0.2;
	vec2 way = wind_way();
	float rolling = noise_slope(at / 7.0 - way * TIME * wind_speed * 0.6).x;
	float bow = (0.2 + 0.8 * rolling) * wind_gust(at, TIME);
	float dry = (1.0 - smoothstep(0.1, 0.5, rich)) * 0.4 * (1.0 - blend * 0.8);
	float resolved = 1.0 - smoothstep(0.1, 0.4, footprint);
	float grain = noise_slope(at / 0.2).x;
	float along = 0.65 + (grain - 0.5) * resolved * 0.25;
	ALBEDO = blade_colour(along, tone * (1.0 - along * blend), dry, bow);
	ROUGHNESS = mix(0.6, 0.85, blend);
	SPECULAR = mix(0.2, 0.08, blend);
	BACKLIGHT = ALBEDO * glow_through;
}
