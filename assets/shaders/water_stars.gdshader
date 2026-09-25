shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, cull_back, fog_disabled, shadows_disabled;

// The stars a water gives back: the next pass of water.gdshader, added over it so each reflected
// star stays a sharp point of light. A star sits still in the water: only the sea's slow swell
// sways it and a walker's rings wobble it. The wind's ripples never carry one about; where a gust
// roughens the water they break it up and it goes out, and it comes back in the lulls, where the
// water lies like a mirror. Stars come out as the water deepens and fade with distance as the fog
// would fade them. `WaterBody` copies the sky group from the sky itself.

#include "res://assets/shaders/noise.gdshaderinc"
#include "res://assets/shaders/wind.gdshaderinc"
#include "res://assets/shaders/water.gdshaderinc"
#include "res://assets/shaders/night_sky.gdshaderinc"

group_uniforms look;
uniform float star_share : hint_range(0.0, 2.0) = 1.2;
uniform float star_near = 90.0;
uniform float star_far = 320.0;

group_uniforms sky;
uniform float star_scale = 90.0;
uniform float star_cut = 0.965;
uniform float star_sigma = 0.07;
uniform float star_glow = 1.3;
uniform float star_spread = 2.6;
uniform vec3 star_tint : source_color = vec3(1.0, 0.95, 0.98);
group_uniforms;

varying vec3 world_spot;
varying vec2 flow;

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
	float depth = rest - bed(at);
	if (depth < 0.05 || given_way(rest)) {
		discard;
	}
	float clear = mirror_share(wind_gust(at, TIME), flow);
	if (clear <= 0.0) {
		discard;
	}
	float footprint = max(length(dFdx(at)), length(dFdy(at)));
	vec3 facing = calm_facing(at, footprint);
	vec3 view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 bounce = reflect(-view, facing);
	if (bounce.y <= 0.0) {
		discard;
	}
	float glow = sky_stars_near(bounce, star_scale, star_cut, star_sigma, star_spread);
	float away = length(world_spot - CAMERA_POSITION_WORLD);
	ALBEDO = star_tint * glow * star_glow * star_share * clear * smoothstep(0.0, 0.12, bounce.y)
			* smoothstep(0.05, 0.6, depth) * mix(0.35, 1.0, water_fresnel(facing, view))
			* (1.0 - smoothstep(star_near, star_far, away));
}
