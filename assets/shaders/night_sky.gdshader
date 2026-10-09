// The night sky (night_sky.gdshaderinc says how it is painted): the gradient, the washes of
// pigment over it, the field of stars in two depths, the bright rayed stars, any stars named one
// by one (a page that draws a constellation over the sky asks for them), and the twin moons where
// the moonlight comes from. The stars can turn about a pole, all but the named ones (`spin_rate`,
// radians a second; the title's turn, the world's stand); the washes stay where they are drawn
// (`wash_focus`, a direction a page gathers them round, the title's to its left), drifting in
// place, so a composition holds. The radiance map
// the engine bakes for reflections is drawn with fewer octaves, no stars and no grain, and none
// of it reads TIME, so that map is not made anew every frame: the drift runs on `sky_clock`. (The
// engine's half-resolution pass was tried for the washes and gave back a white sky: on 4.7 its
// buffer is not what the pass painted, so everything is painted at the screen's own lines.)

shader_type sky;

global uniform float sky_clock;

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
uniform float star_hue : hint_range(0.0, 1.0) = 0.6;
uniform float star_flecks : hint_range(0.0, 1.0) = 0.5;
uniform vec4 named_stars[8];
uniform int named_count = 0;

uniform float bright_scale = 11.0;
uniform float bright_cut = 0.965;
uniform float bright_glow = 1.6;
uniform float bright_reach = 0.022;
uniform float bright_glint : hint_range(0.0, 0.5) = 0.12;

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

uniform float wash_strength = 1.5;
uniform float wash_scale = 1.6;
uniform float wash_cover : hint_range(0.0, 1.0) = 0.4;
uniform vec3 wash_deep : source_color = vec3(0.1, 0.17, 0.52);
uniform vec3 wash_violet : source_color = vec3(0.38, 0.2, 0.64);
uniform vec3 wash_rose : source_color = vec3(0.56, 0.24, 0.52);
uniform vec3 wash_pale : source_color = vec3(0.56, 0.68, 0.86);
uniform float wash_rim = 2.0;
uniform float wash_dust : hint_range(0.0, 1.0) = 0.6;
uniform float wash_grain : hint_range(0.0, 1.0) = 0.15;
uniform float wash_veil : hint_range(0.0, 1.0) = 0.2;
uniform float wash_drift = 1.0;
uniform vec3 wash_focus = vec3(0.0, 1.0, 0.0);
uniform float wash_focus_weight = 0.0;

uniform vec3 spin_pole = vec3(0.0, 1.0, 0.0);
uniform float spin_rate = 0.0;

#include "res://assets/shaders/night_sky.gdshaderinc"

// The whole sky without stars or grain and with fewer octaves, for the radiance map.
vec3 sky_cheap(vec3 dir, vec3 turned, float clock, float pixel_angle, vec3 moon_way_here,
		bool moon_here) {
	vec4 focus = vec4(wash_focus, wash_focus_weight);
	vec3 washes = sky_washes(dir, clock, 3, pixel_angle, wash_scale, wash_cover, focus,
			band_normal, band_width, band_strength, wash_deep, wash_violet, wash_rose, wash_pale,
			band_tint, wash_rim, wash_dust);
	vec3 night = sky_ground(dir, deep_tint, rim_tint, rim_fall, clock, 0.0, wash_deep,
			wash_violet, wash_veil) + sky_laid(washes, dir, 0.0, wash_strength);
	if (moon_on && moon_here) {
		float shine = sky_moons(dir, moon_way_here, moon_size, moon_apart, crescent, hollow);
		night = night * (1.0 - shine) + moon_tint * shine * moon_glow;
	}
	return dir.y >= 0.0 ? night : mix(rim_tint, ground_tint, clamp(-dir.y * 4.0, 0.0, 1.0));
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float up = clamp(dir.y, 0.0, 1.0);
	float clock = sky_clock * wash_drift;
	vec3 turned = spin_rate != 0.0 ? sky_turn(dir, spin_pole, sky_clock * spin_rate) : dir;
	float pixel_angle = max(length(dFdx(dir)), length(dFdy(dir)));
	if (AT_CUBEMAP_PASS) {
		COLOR = sky_cheap(dir, turned, clock, pixel_angle, LIGHT0_DIRECTION, LIGHT0_ENABLED);
	} else {
		float paper = sky_paper(dir, pixel_angle) * wash_grain;
		vec3 washes = sky_washes(dir, clock, 5, pixel_angle, wash_scale, wash_cover,
				vec4(wash_focus, wash_focus_weight), band_normal, band_width, band_strength,
				wash_deep, wash_violet, wash_rose, wash_pale, band_tint, wash_rim, wash_dust);
		vec3 night = sky_ground(dir, deep_tint, rim_tint, rim_fall, clock, paper, wash_deep,
				wash_violet, wash_veil) + sky_laid(washes, dir, paper, wash_strength);
		float belt = sky_belt(dir, band_normal, band_width);
		vec3 stars = sky_stars_painted(turned, star_scale, star_cut, star_sigma, star_spread,
				pixel_angle, star_hue, star_flecks)
				+ sky_stars_painted(turned, far_scale, far_cut, star_sigma, star_spread,
				pixel_angle, star_hue, 0.0) * (0.3 + belt);
		float named = 0.0;
		for (int index = 0; index < named_count; index++) {
			named += named_stars[index].w * sky_star_at(dir, named_stars[index].xyz, star_scale,
					star_sigma, pixel_angle);
		}
		stars += vec3(named);
		stars += sky_bright_stars(turned, bright_scale, bright_cut, bright_reach, pixel_angle,
				sky_clock, bright_glint, star_hue) * (bright_glow / max(star_glow, 0.001));
		night += star_tint * stars * star_glow * smoothstep(0.0, 0.12, up);
		if (moon_on && LIGHT0_ENABLED) {
			float moons = sky_moons(dir, LIGHT0_DIRECTION, moon_size, moon_apart, crescent,
					hollow);
			float mottle = moons > 0.0 ? 0.8 + 0.2 * sky_fbm13(dir * 60.0, 3) : 0.0;
			float gap = acos(clamp(dot(dir, LIGHT0_DIRECTION), -1.0, 1.0));
			night = night * (1.0 - moons) + moon_tint * (moons * moon_glow * mottle
					+ exp(-gap / halo_size) * halo_strength);
		}
		COLOR = dir.y >= 0.0 ? night
				: mix(rim_tint, ground_tint, clamp(-dir.y * 4.0, 0.0, 1.0));
	}
}
