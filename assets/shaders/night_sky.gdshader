shader_type sky;

uniform vec3 deep_tint : source_color = vec3(0.022, 0.010, 0.040);
uniform vec3 rim_tint : source_color = vec3(0.105, 0.055, 0.150);
uniform vec3 ground_tint : source_color = vec3(0.30, 0.26, 0.36);
uniform float rim_fall = 0.55;

uniform float star_scale = 90.0;
uniform float star_cut = 0.965;
uniform float star_sigma = 0.07;
uniform float star_glow = 1.3;
uniform float star_spread = 2.6;
uniform float far_scale = 220.0;
uniform float far_cut = 0.978;
uniform vec3 star_tint : source_color = vec3(1.0, 0.95, 0.98);
uniform vec4 named_stars[8];
uniform int named_count = 0;

uniform bool moon_on = true;
uniform vec3 moon_tint : source_color = vec3(0.92, 0.94, 1.0);
uniform float moon_size = 0.03;
uniform float moon_glow = 6.0;
uniform float halo_size = 0.14;
uniform float halo_strength = 0.12;
uniform float moon_apart = 0.085;
uniform float crescent = 0.3;
uniform float hollow = 0.9;

uniform vec3 band_normal = vec3(0.35, 0.3, 0.88);
uniform vec3 band_tint : source_color = vec3(0.52, 0.36, 0.70);
uniform float band_width = 0.22;
uniform float band_strength = 0.55;

#include "res://assets/shaders/night_sky.gdshaderinc"

void sky() {
	vec3 dir = normalize(EYEDIR);
	float up = clamp(dir.y, 0.0, 1.0);
	float belt = sky_belt(dir, band_normal, band_width);
	float pixel_angle = max(length(dFdx(dir)), length(dFdy(dir)));
	float glow = sky_stars(dir, star_scale, star_cut, star_sigma, star_spread, pixel_angle)
			+ sky_stars(dir, far_scale, far_cut, star_sigma, star_spread, pixel_angle) * (0.3 + belt);
	for (int index = 0; index < named_count; index++) {
		glow += named_stars[index].w * sky_star_at(dir, named_stars[index].xyz, star_scale,
				star_sigma, pixel_angle);
	}
	vec3 night = sky_glow(dir, deep_tint, rim_tint, rim_fall, band_normal, band_tint, band_width,
			band_strength, 4) + star_tint * glow * star_glow * smoothstep(0.0, 0.12, up);
	if (moon_on && LIGHT0_ENABLED) {
		float moons = sky_moons(dir, LIGHT0_DIRECTION, moon_size, moon_apart, crescent, hollow);
		float mottle = moons > 0.0 ? 0.8 + 0.2 * sky_fbm13(dir * 60.0, 3) : 0.0;
		float gap = acos(clamp(dot(dir, LIGHT0_DIRECTION), -1.0, 1.0));
		night = night * (1.0 - moons) + moon_tint * (moons * moon_glow * mottle
				+ exp(-gap / halo_size) * halo_strength);
	}
	COLOR = dir.y >= 0.0 ? night : mix(rim_tint, ground_tint, clamp(-dir.y * 4.0, 0.0, 1.0));
}
