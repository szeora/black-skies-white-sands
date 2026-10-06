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

uniform bool moon_on = true;
uniform vec3 moon_tint : source_color = vec3(0.92, 0.94, 1.0);
uniform float moon_size = 0.03;
uniform float moon_glow = 6.0;
uniform float halo_size = 0.14;
uniform float halo_strength = 0.12;
uniform float moon_apart = 0.085;
uniform float crescent = 0.6;
uniform float moonshade = 0.04;

uniform vec3 band_normal = vec3(0.35, 0.3, 0.88);
uniform vec3 band_tint : source_color = vec3(0.52, 0.36, 0.70);
uniform float band_width = 0.22;
uniform float band_strength = 0.55;

#include "res://assets/shaders/night_sky.gdshaderinc"

// How much of a moon's disc, centred on a direction, covers a direction of the sky, soft at its
// rim.
float moon_disc(vec3 dir, vec3 middle) {
	float gap = acos(clamp(dot(dir, middle), -1.0, 1.0));
	return 1.0 - smoothstep(moon_size * 0.92, moon_size, gap);
}

// How much of a crescent moon is lit at a direction: its disc, less the same disc shifted
// `crescent` of its size toward `away`, so its lit limb faces the other way.
float crescent_lit(vec3 dir, vec3 middle, vec3 away) {
	vec3 shade = normalize(middle + away * crescent * moon_size);
	return moon_disc(dir, middle) * (1.0 - moon_disc(dir, shade));
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float up = clamp(dir.y, 0.0, 1.0);
	float belt = sky_belt(dir, band_normal, band_width);
	float pixel_angle = max(length(dFdx(dir)), length(dFdy(dir)));
	float glow = sky_stars(dir, star_scale, star_cut, star_sigma, star_spread, pixel_angle)
			+ sky_stars(dir, far_scale, far_cut, star_sigma, star_spread, pixel_angle) * (0.3 + belt);
	vec3 night = sky_glow(dir, deep_tint, rim_tint, rim_fall, band_normal, band_tint, band_width,
			band_strength, 4) + star_tint * glow * star_glow * smoothstep(0.0, 0.12, up);
	if (moon_on && LIGHT0_ENABLED) {
		vec3 toward = LIGHT0_DIRECTION;
		vec3 side = cross(toward, vec3(0.0, 1.0, 0.0));
		vec3 across = length(side) > 0.001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
		vec3 left_moon = normalize(toward - across * moon_apart * 0.5);
		vec3 right_moon = normalize(toward + across * moon_apart * 0.5);
		float body = max(moon_disc(dir, left_moon), moon_disc(dir, right_moon));
		float lit = crescent_lit(dir, left_moon, -across) + crescent_lit(dir, right_moon, across);
		float mottle = body > 0.0 ? 0.8 + 0.2 * sky_fbm13(dir * 60.0, 3) : 0.0;
		float gap = acos(clamp(dot(dir, toward), -1.0, 1.0));
		night = night * (1.0 - body) + moon_tint * (lit * moon_glow * mottle + body * moonshade
				+ exp(-gap / halo_size) * halo_strength);
	}
	COLOR = dir.y >= 0.0 ? night : mix(rim_tint, ground_tint, clamp(-dir.y * 4.0, 0.0, 1.0));
}
