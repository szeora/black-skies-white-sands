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
uniform float moon_glow = 3.0;
uniform float halo_size = 0.14;
uniform float halo_strength = 0.12;
uniform float moon_seas : hint_range(0.0, 1.0) = 0.45;
uniform float moon_craters : hint_range(0.0, 1.0) = 0.35;
uniform float moon_limb : hint_range(0.0, 1.0) = 0.3;

uniform vec3 band_normal = vec3(0.35, 0.3, 0.88);
uniform vec3 band_tint : source_color = vec3(0.52, 0.36, 0.70);
uniform float band_width = 0.22;
uniform float band_strength = 0.55;

#include "res://assets/shaders/night_sky.gdshaderinc"

// A scatter of craters over the moon's face at one size (`across` to the face's width): each cell
// of a grid may hold one, a bright rim round a floor a little darker; how much brighter (x) and
// darker (y) a spot of the face is for them.
vec2 moon_pits(vec2 at, float across, float seed) {
	vec2 grid = at * across;
	vec2 home = floor(grid);
	vec2 marks = vec2(0.0);
	for (int row = -1; row <= 1; row++) {
		for (int column = -1; column <= 1; column++) {
			vec2 cell = home + vec2(float(column), float(row));
			if (sky_hash13(vec3(cell, seed)) > 0.55) {
				continue;
			}
			vec2 middle = cell + 0.2 + 0.6 * vec2(sky_hash13(vec3(cell, seed + 7.0)),
					sky_hash13(vec3(cell, seed + 13.0)));
			float wide = 0.18 + 0.3 * sky_hash13(vec3(cell, seed + 29.0));
			float reach = length(grid - middle) / wide;
			marks.x = max(marks.x, smoothstep(0.75, 0.95, reach) * (1.0 - smoothstep(0.95, 1.2,
					reach)));
			marks.y = max(marks.y, 1.0 - smoothstep(0.55, 0.9, reach));
		}
	}
	return marks;
}

// How bright the moon's face is at a direction, around 1: faint dark seas over it, craters at two
// sizes, and its edge dimmer than its middle, as a lit sphere's is. The face is laid out across
// the disc from the moon's own direction, so it never turns with the camera.
float moon_face(vec3 dir, vec3 toward) {
	vec3 side = normalize(cross(toward, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, toward);
	vec2 at = vec2(dot(dir, side), dot(dir, up)) / moon_size;
	float edge = clamp(length(at), 0.0, 1.0);
	float seas = smoothstep(0.42, 0.62, sky_fbm13(vec3(at * 1.4, 3.1), 4)) * moon_seas;
	vec2 pits = moon_pits(at, 3.0, 5.0) + moon_pits(at, 7.0, 11.0) * 0.6;
	float face = (1.0 - seas) * (1.0 + (pits.x * 0.4 - pits.y * 0.3) * moon_craters);
	return face * mix(1.0, sqrt(1.0 - edge * edge), moon_limb) * (0.92 + 0.08
			* sky_noise13(vec3(at * 9.0, 1.7)));
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float up = clamp(dir.y, 0.0, 1.0);
	float belt = sky_belt(dir, band_normal, band_width);
	float glow = sky_stars(dir, star_scale, star_cut, star_sigma, star_spread)
			+ sky_stars(dir, far_scale, far_cut, star_sigma, star_spread) * (0.3 + belt);
	vec3 night = sky_glow(dir, deep_tint, rim_tint, rim_fall, band_normal, band_tint, band_width,
			band_strength, 4) + star_tint * glow * star_glow * smoothstep(0.0, 0.12, up);
	if (moon_on && LIGHT0_ENABLED) {
		float gap = acos(clamp(dot(dir, LIGHT0_DIRECTION), -1.0, 1.0));
		float disc = 1.0 - smoothstep(moon_size * 0.92, moon_size, gap);
		night += moon_tint * (disc * moon_glow * moon_face(dir, LIGHT0_DIRECTION)
				+ exp(-gap / halo_size) * halo_strength);
	}
	COLOR = dir.y >= 0.0 ? night : mix(rim_tint, ground_tint, clamp(-dir.y * 4.0, 0.0, 1.0));
}
