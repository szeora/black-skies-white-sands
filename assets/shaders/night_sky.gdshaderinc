// The night sky as functions of a direction, shared by the sky itself (night_sky.gdshader) and by
// every water that gives it back (water.gdshader, water_stars.gdshader), so what the water
// reflects is the sky that is there: the same gradient, the same milky band, the same stars.

const float STAR_FLOOR = 0.8;
const float STAR_WIDEST = 0.34;

float sky_hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float sky_noise13(vec3 p) {
	vec3 cell = floor(p);
	vec3 part = fract(p);
	part = part * part * (3.0 - 2.0 * part);
	float a = mix(sky_hash13(cell), sky_hash13(cell + vec3(1.0, 0.0, 0.0)), part.x);
	float b = mix(sky_hash13(cell + vec3(0.0, 1.0, 0.0)), sky_hash13(cell + vec3(1.0, 1.0, 0.0)),
			part.x);
	float c = mix(sky_hash13(cell + vec3(0.0, 0.0, 1.0)), sky_hash13(cell + vec3(1.0, 0.0, 1.0)),
			part.x);
	float d = mix(sky_hash13(cell + vec3(0.0, 1.0, 1.0)), sky_hash13(cell + vec3(1.0, 1.0, 1.0)),
			part.x);
	return mix(mix(a, b, part.y), mix(c, d, part.y), part.z);
}

float sky_fbm13(vec3 p, int octaves) {
	float sum = 0.0;
	float gain = 0.5;
	for (int step = 0; step < octaves; step++) {
		sum += sky_noise13(p) * gain;
		p *= 2.03;
		gain *= 0.5;
	}
	return sum;
}

// One field of stars: every 3D cell of the direction's shell may hold one, lit as a gaussian.
// Whether a cell holds one is asked first, since most do not, and the rest only of those.
// A star is never drawn narrower than the pixels can hold (`pixel_angle`, the angle one of them
// covers): under about half a pixel wide its light would depend on where it fell on the grid,
// and it would blink as the camera turned. Widened, it is dimmed by as much, so it gives the
// same light whatever the resolution.
float sky_stars(vec3 dir, float scale, float cut, float sigma, float spread, float pixel_angle) {
	vec3 spot = dir * scale;
	vec3 cell = floor(spot);
	float wide = clamp(STAR_FLOOR * pixel_angle * scale, sigma, STAR_WIDEST);
	float share = sigma * sigma / (wide * wide);
	float lit = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 near = cell + vec3(float(x), float(y), float(z));
				float chance = sky_hash13(near + 41.7);
				if (chance < cut) {
					continue;
				}
				vec3 seed = vec3(sky_hash13(near), sky_hash13(near + 17.1), chance);
				vec3 centre = near + 0.5 + (seed - 0.5) * 0.6;
				float gap = length(normalize(centre) * scale - spot);
				float bright = pow((seed.z - cut) / max(1.0 - cut, 0.001), spread);
				lit += bright * share * exp(-gap * gap / (2.0 * wide * wide));
			}
		}
	}
	return lit;
}

// One star where it is said to stand, lit as the field's own are (`sky_stars()`): as wide as
// they are for the same pixels, and dimmed by as much when it is widened.
float sky_star_at(vec3 dir, vec3 star, float scale, float sigma, float pixel_angle) {
	float wide = clamp(STAR_FLOOR * pixel_angle * scale, sigma, STAR_WIDEST);
	float gap = length(star - dir) * scale;
	return sigma * sigma / (wide * wide) * exp(-gap * gap / (2.0 * wide * wide));
}

// The same field of stars for a reflection, at a fraction of the cost: only the eight cells
// nearest the spot are asked, which is every star that can reach it but for the odd one pushed
// across a cell by the shell it sits on. Waves blur a reflection too much for that to show.
float sky_stars_near(vec3 dir, float scale, float cut, float sigma, float spread) {
	vec3 spot = dir * scale;
	vec3 first = floor(spot - 0.5);
	float lit = 0.0;
	for (int x = 0; x <= 1; x++) {
		for (int y = 0; y <= 1; y++) {
			for (int z = 0; z <= 1; z++) {
				vec3 near = first + vec3(float(x), float(y), float(z));
				float chance = sky_hash13(near + 41.7);
				if (chance < cut) {
					continue;
				}
				vec3 seed = vec3(sky_hash13(near), sky_hash13(near + 17.1), chance);
				vec3 centre = near + 0.5 + (seed - 0.5) * 0.6;
				float gap = length(normalize(centre) * scale - spot);
				float bright = pow((seed.z - cut) / max(1.0 - cut, 0.001), spread);
				lit += bright * exp(-gap * gap / (2.0 * sigma * sigma));
			}
		}
	}
	return lit;
}

// How much of the milky band's belt a direction lies in, from 0 outside to 1 on its middle line.
float sky_belt(vec3 dir, vec3 belt_normal, float belt_width) {
	return 1.0 - smoothstep(0.0, belt_width, abs(dot(dir, normalize(belt_normal))));
}

// The sky in a direction with its stars left out: the gradient from the rim to the zenith and
// the milky band, which fades out toward the horizon, churned by as many octaves as asked.
vec3 sky_glow(vec3 dir, vec3 deep, vec3 rim, float fall, vec3 belt_normal, vec3 belt_tint,
		float belt_width, float belt_strength, int octaves) {
	float up = clamp(dir.y, 0.0, 1.0);
	vec3 base = mix(rim, deep, pow(up, fall));
	float churn = sky_fbm13(dir * 6.0 + vec3(11.0, 5.0, 3.0), octaves);
	float milk = sky_belt(dir, belt_normal, belt_width) * pow(clamp(churn, 0.0, 1.0), 1.7)
			* belt_strength;
	return base + belt_tint * milk * smoothstep(0.0, 0.12, up);
}

// How much of a moon's disc of a size, centred on a direction, covers a direction, soft at its
// rim.
float sky_moon_disc(vec3 dir, vec3 middle, float size) {
	float gap = acos(clamp(dot(dir, middle), -1.0, 1.0));
	return 1.0 - smoothstep(size * 0.92, size, gap);
}

// The twin crescent moons, `)(`, round the way the moonlight comes from (`toward`) seen in a
// direction: how much of their light covers it. They are crescents and nothing more: no dark
// part of a disc stands behind either, so the sky and its stars show between a moon's horns.
// They stand side by side `apart` across that way, each its disc less a smaller one (`bite` of
// its size) set `shade` of its size away from the other moon, so their lit limbs face and their
// horns reach further round than half the disc, as a C's do.
float sky_moons(vec3 dir, vec3 toward, float size, float apart, float shade, float bite) {
	vec3 side = cross(toward, vec3(0.0, 1.0, 0.0));
	vec3 across = length(side) > 0.001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
	vec3 left_moon = normalize(toward - across * apart * 0.5);
	vec3 right_moon = normalize(toward + across * apart * 0.5);
	vec3 left_bite = normalize(left_moon - across * shade * size);
	vec3 right_bite = normalize(right_moon + across * shade * size);
	return sky_moon_disc(dir, left_moon, size)
			* (1.0 - sky_moon_disc(dir, left_bite, size * bite))
			+ sky_moon_disc(dir, right_moon, size)
			* (1.0 - sky_moon_disc(dir, right_bite, size * bite));
}
