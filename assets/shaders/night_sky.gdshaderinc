// The night sky as functions of a direction, shared by the sky itself (night_sky.gdshader) and by
// every water that gives it back (water.gdshader, water_stars.gdshader), so what the water
// reflects is the sky that is there: the same gradient, the same washes, the same stars.
//
// The sky is painted, after watercolour (Roberto, October 2026: "a living watercolour painting of
// a fantastical night sky", deep and purplish-black). Over the night's gradient lie washes of
// pigment (`sky_washes()`): smoke of noise warped twice through itself, as the title's horizon
// meld is made, gathered along the milky band and scattered thinner elsewhere, each wash darker
// and richer at its rim where pigment pools as it dries, grainy where it settles into the paper,
// and its colour wandering from indigo through violet to a muted rose with pale cyan blooms; a
// warm pale core along the band and a lane of dark dust through it. The stars are of three
// kinds: the field's points, each its own size and colour (a few large and soft, as flecks of
// paint are); and a few bright stars with four rays, the brightest bursting with eight. All of it
// drifts on a clock of its own (`clock`, the global `sky_clock` the game advances), slowly,
// each layer its own way, so the washes turn over rather than scroll.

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

// A point's three random numbers, each 0 to 1, without a sine.
vec3 sky_hash33(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

// Simplex noise in three dimensions, about -0.6 to 0.6: the space cut into tetrahedra rather than
// cubes, so each point asks four corners for their slopes, not eight, at half the cost of
// gradient noise and with no grid to show. It is scaled to spread as that noise did (a standard
// deviation of 0.19, measured), which every threshold of the washes was set by.
float sky_snoise13(vec3 p) {
	vec3 cell = floor(p + dot(p, vec3(1.0 / 3.0)));
	vec3 from = p - cell + dot(cell, vec3(1.0 / 6.0));
	vec3 order = step(vec3(0.0), from - from.yzx);
	vec3 first = order * (1.0 - order.zxy);
	vec3 second = 1.0 - order.zxy * (1.0 - order);
	vec3 to_first = from - first + 1.0 / 6.0;
	vec3 to_second = from - second + 1.0 / 3.0;
	vec3 to_last = from - 0.5;
	vec4 fall = max(0.6 - vec4(dot(from, from), dot(to_first, to_first),
			dot(to_second, to_second), dot(to_last, to_last)), 0.0);
	fall *= fall;
	fall *= fall;
	vec4 slope = vec4(dot(sky_hash33(cell) * 2.0 - 1.0, from),
			dot(sky_hash33(cell + first) * 2.0 - 1.0, to_first),
			dot(sky_hash33(cell + second) * 2.0 - 1.0, to_second),
			dot(sky_hash33(cell + 1.0) * 2.0 - 1.0, to_last));
	return dot(slope * fall, vec4(20.3));
}

// Simplex noise summed over octaves, each turned against the last so no axis shows.
float sky_gfbm13(vec3 p, int octaves) {
	float sum = 0.0;
	float gain = 0.5;
	mat3 turn = mat3(vec3(0.00, 0.80, 0.60), vec3(-0.80, 0.36, -0.48), vec3(-0.60, -0.48, 0.64));
	for (int octave = 0; octave < octaves; octave++) {
		sum += sky_snoise13(p) * gain;
		p = turn * p * 2.03 + vec3(1.7, 9.2, 3.1);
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

// The colour of a star from its random number: blue-white, white, warm, rose or cyan, the cool
// ones the most, mixed toward white by as much as the sky asks (`hue`).
vec3 sky_star_hue(float pick, float hue) {
	vec3 tone = pick < 0.45 ? vec3(0.74, 0.84, 1.0) : pick < 0.78 ? vec3(1.0)
			: pick < 0.88 ? vec3(1.0, 0.88, 0.74) : pick < 0.95 ? vec3(1.0, 0.8, 0.94)
			: vec3(0.72, 0.97, 1.0);
	return mix(vec3(1.0), tone, hue);
}

// One field of stars as `sky_stars()` lights it, each star of its own size and colour: most of
// them small, a few large and soft as a fleck of paint is (`flecks`, how many grow, and how far).
vec3 sky_stars_painted(vec3 dir, float scale, float cut, float sigma, float spread,
		float pixel_angle, float hue, float flecks) {
	vec3 spot = dir * scale;
	vec3 cell = floor(spot);
	vec3 lit = vec3(0.0);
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
				float grown = 1.0 + flecks * pow(sky_hash13(near + 5.3), 5.0) * 3.0;
				float own = min(sigma * grown, STAR_WIDEST);
				float wide = clamp(STAR_FLOOR * pixel_angle * scale, own, STAR_WIDEST);
				float share = own * own / (wide * wide);
				float gap = length(normalize(centre) * scale - spot);
				float bright = pow((seed.z - cut) / max(1.0 - cut, 0.001), spread);
				float body = grown > 1.5 ? smoothstep(wide * 1.25, wide * 0.55, gap) * 0.7
						: exp(-gap * gap / (2.0 * wide * wide));
				lit += sky_star_hue(seed.x, hue) * bright * share * body;
			}
		}
	}
	return lit;
}

// The few bright stars, lit in a direction: a core, a soft halo and four rays as thin as a pixel
// across and as long as the star is bright (`reach` at the brightest, an angle), level and
// upright to the world; the very brightest burst with four more rays between those. Each glints
// a little and slowly on the sky's clock (`glint`), never blinking.
vec3 sky_bright_stars(vec3 dir, float scale, float cut, float reach, float pixel_angle,
		float clock, float glint, float hue) {
	vec3 spot = dir * scale;
	vec3 cell = floor(spot);
	vec3 lit = vec3(0.0);
	float span = max(pixel_angle, 0.00001);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 near = cell + vec3(float(x), float(y), float(z));
				float chance = sky_hash13(near + 71.3);
				if (chance < cut) {
					continue;
				}
				vec3 seed = vec3(sky_hash13(near + 3.7), sky_hash13(near + 29.1),
						(chance - cut) / max(1.0 - cut, 0.001));
				vec3 star = normalize(near + 0.5 + (seed - 0.5) * 0.7);
				vec3 across = cross(star, vec3(0.0, 1.0, 0.0));
				across = length(across) > 0.001 ? normalize(across) : vec3(1.0, 0.0, 0.0);
				vec3 upward = cross(across, star);
				vec3 off = dir - star;
				vec2 at = vec2(dot(off, across), dot(off, upward)) / span;
				float power = pow(seed.z, 1.6);
				float length_px = reach * (0.35 + 0.65 * power) / span;
				float far = length(at);
				if (far > length_px + 12.0 || dot(dir, star) < 0.0) {
					continue;
				}
				float core = exp(-far * far / (2.0 * pow(0.8 + 1.1 * power, 2.0)));
				float halo = exp(-far / (2.5 + 5.0 * power)) * 0.22;
				float rays = exp(-abs(at.y) / 0.7) * exp(-abs(at.x) / (length_px * 0.32))
						+ exp(-abs(at.x) / 0.7) * exp(-abs(at.y) / (length_px * 0.32));
				vec2 slant = vec2(at.x + at.y, at.x - at.y) * 0.70710678;
				float burst = seed.x > 0.82 ? exp(-abs(slant.y) / 0.7)
						* exp(-abs(slant.x) / (length_px * 0.14)) + exp(-abs(slant.x) / 0.7)
						* exp(-abs(slant.y) / (length_px * 0.14)) : 0.0;
				float shine = 1.0 + glint * sin(clock * (0.6 + 1.4 * seed.y) + seed.x * 40.0);
				lit += sky_star_hue(seed.y, hue) * (0.35 + power) * shine
						* (core + halo + (rays * 0.5 + burst * 0.3) * (0.4 + 0.6 * power));
			}
		}
	}
	return lit;
}

// A direction turned by an angle about an axis, for a sky that turns as the world does.
vec3 sky_turn(vec3 dir, vec3 pole, float angle) {
	vec3 axis = normalize(pole);
	return dir * cos(angle) + cross(axis, dir) * sin(angle)
			+ axis * dot(axis, dir) * (1.0 - cos(angle));
}

// The paper's tooth in a direction, about -1 to 1: two grains of noise a few pixels across at a
// full-size window, each fading out where it would be finer than a pixel, so it never shimmers.
float sky_paper(vec3 dir, float pixel_angle) {
	float fine = 1.0 - smoothstep(0.0012, 0.003, pixel_angle);
	float finer = 1.0 - smoothstep(0.0006, 0.0015, pixel_angle);
	return sky_snoise13(dir * 190.0) * fine + sky_snoise13(dir * 430.0) * finer * 0.7;
}

// How much of the milky band's belt a direction lies in, from 0 outside to 1 on its middle line.
float sky_belt(vec3 dir, vec3 belt_normal, float belt_width) {
	return 1.0 - smoothstep(0.0, belt_width, abs(dot(dir, normalize(belt_normal))));
}

// The pigment laid over the night in a direction, as light to add to it. Where the washes may
// gather (`room`: a broad field, along the band most, `band` its share in the belt, round a
// direction a page draws them to, `focus`, its weight in w, and thinner over the rest of the sky,
// `cover`) smoke of simplex noise warped twice through itself, drifting on the clock, says how
// dense the pigment lies; nothing else is worked out where there is no room. A wash's edge is
// mostly soft, as wet-in-wet, and crisp in places, with a darker rim there where pigment pooled as
// it dried (`rim`, its width in pixels held across distances); its colour bleeds a little out into
// the night round it. Inside, the colour wanders by cloud and within it from `deep` through
// `violet` to `rose`, with blooms of `pale`, a warm core along the band (`core`), a lane of dark
// dust through it (`dust`) and a little granulation. The paper's tooth over all of it is the
// caller's to lay (sky_paper()). Three octaves serve the radiance map; one, for a reflection the
// waves blur, leaves the smoke unwarped at a tenth of the cost.
vec3 sky_washes(vec3 dir, float clock, int octaves, float pixel_angle, float scale,
		float cover, vec4 focus, vec3 belt_normal, float belt_width, float band, vec3 deep,
		vec3 violet, vec3 rose, vec3 pale, vec3 core, float rim, float dust) {
	vec3 p = dir * scale;
	vec3 slow = clock * vec3(0.0021, 0.0007, -0.0013);
	vec3 slower = clock * vec3(-0.0011, 0.0016, 0.0009);
	float belt = sky_belt(dir, belt_normal, belt_width);
	float gather = sky_gfbm13(dir * scale * 0.42 + vec3(7.0, 3.0, 1.0) + slower * 0.3, 3);
	float drawn = focus.w > 0.0 ? focus.w * (smoothstep(0.74, 0.98,
			dot(dir, normalize(focus.xyz))) - 0.45) : 0.0;
	float room = smoothstep(-0.2, 0.3, gather * 1.2 + belt * band + (cover - 0.5) * 0.8
			+ drawn);
	vec3 painted = vec3(0.0);
	if (room > 0.002) {
		vec3 first = vec3(0.0);
		vec3 second = vec3(0.0);
		if (octaves > 1) {
			int warps = max(octaves - 3, 2);
			first.xy = vec2(sky_gfbm13(p + slow, warps),
					sky_gfbm13(p + vec3(5.2, 1.3, 2.8) - slow, warps));
			first.z = first.x * 0.6 - first.y * 0.8;
			second.xy = vec2(sky_gfbm13(p + 1.6 * first + vec3(8.3, 2.8, 1.1) + slower, warps),
					sky_gfbm13(p + 1.6 * first + vec3(2.3, 6.1, 7.7) - slower, warps));
			second.z = second.y * 0.7 + second.x * 0.7;
		}
		float smoke = sky_gfbm13(p + 1.4 * second + slow * 0.5, octaves);
		float density = room * smoothstep(-0.15, 0.4, smoke + 0.1 * room);
		float wet = smoothstep(-0.2, 0.3, sky_snoise13(p * 0.8 + vec3(9.0, 1.0, 4.0) + slower)
				* 0.6);
		float soft = mix(0.06, 0.24, wet);
		float inside = smoothstep(0.16 - soft, 0.16 + soft * 0.7, density);
		float bleed = smoothstep(0.0, 0.2, density) * (1.0 - inside);
		float width = max(fwidth(density), 0.0001);
		float pooled = smoothstep(-0.05, 0.3, sky_snoise13(p * 3.1 + vec3(2.0, 8.0, 5.0)) * 0.6)
				* (1.0 - wet);
		float edge = (1.0 - smoothstep(0.0, rim * width + 0.02, abs(density - 0.17))) * pooled
				* (1.0 - wet);
		float clumps = sky_snoise13(dir * 70.0 + second * 4.0) * (1.0 - smoothstep(0.0025, 0.006,
				pixel_angle));
		float family = 0.5 + 1.6 * sky_gfbm13(dir * scale * 0.3 + vec3(3.3, 7.1, 0.9), 2);
		float wander = family + 0.9 * second.y + 0.5 * first.z;
		vec3 tone = mix(deep, violet, smoothstep(0.3, 0.6, wander));
		tone = mix(tone, rose, smoothstep(0.75, 1.0, wander));
		float blooming = smoothstep(0.35, 0.65, density);
		float bloom = smoothstep(0.1, 0.42, second.x + 0.5 * second.z) * blooming;
		float bloom_edge = (1.0 - smoothstep(0.0, rim * max(fwidth(bloom), 0.0001) + 0.01,
				abs(bloom - 0.5))) * blooming;
		tone = mix(tone, pale, bloom * 0.35);
		float lane = belt * dust * room * (1.0 - smoothstep(0.0, 0.06, abs(sky_gfbm13(p * 2.2
				+ second * 1.3 + vec3(6.0, 2.0, 9.0), 2) + 0.04)));
		float turbulence = 0.7 + 0.6 * smoothstep(-0.3, 0.3, second.z + 0.6 * first.x);
		float body = clamp(room * (smoke + 0.3) * 1.5, 0.0, 1.0);
		float amount = inside * (0.06 + 0.94 * pow(body, 2.1)) * turbulence
				* (1.0 - lane * 0.9);
		amount *= 1.0 + clumps * 0.3 * (1.0 - wet);
		painted = tone * amount * (1.0 - 0.35 * edge) + tone * bleed * 0.22 * room;
		painted += core * pow(max(density - 0.55, 0.0) * 2.2, 2.0) * belt * (1.0 - lane);
	}
	return max(painted, vec3(0.0));
}

// The night's gradient in a direction, from the rim to the zenith, under a first wash of its
// own, broad and faint (`veil`), wandering between the deep blue and the violet of the washes over
// it, so the dark between them is a tinted night and never a bare black beside colour; grained a
// little by the paper.
vec3 sky_ground(vec3 dir, vec3 deep_night, vec3 rim_night, float fall, float clock, float paper,
		vec3 deep, vec3 violet, float veil) {
	float up = clamp(dir.y, 0.0, 1.0);
	vec3 base = mix(rim_night, deep_night, pow(up, fall));
	float stain = sky_gfbm13(dir * 1.6 + vec3(2.0, 4.0, 1.0) + clock * vec3(0.0004, 0.0, 0.0006),
			2);
	vec3 first_wash = mix(deep, violet, smoothstep(-0.25, 0.3, stain));
	return (base + first_wash * veil * (0.55 + stain)) * (1.0 + 0.2 * paper);
}

// The washes laid over the night in a direction, as light to add: as strong as asked, grained by
// the paper's tooth, and fading out toward the horizon.
vec3 sky_laid(vec3 washes, vec3 dir, float paper, float strength) {
	return washes * (1.0 + paper * 1.4) * strength * smoothstep(0.0, 0.14, dir.y);
}

// The sky in a direction with its stars left out (a reflection's, which waves blur): the gradient
// and the washes over it, painted together and with no grain.
vec3 sky_glow(vec3 dir, vec3 deep_night, vec3 rim_night, float fall, float clock, int octaves,
		float pixel_angle, float scale, float cover, vec3 belt_normal, float belt_width,
		float band, vec3 deep, vec3 violet, vec3 rose, vec3 pale, vec3 core, float rim,
		float dust, float strength) {
	vec3 washes = sky_washes(dir, clock, octaves, pixel_angle, scale, cover, vec4(0.0),
			belt_normal, belt_width, band, deep, violet, rose, pale, core, rim, dust);
	return sky_ground(dir, deep_night, rim_night, fall, clock, 0.0, deep, violet, 0.0)
			+ sky_laid(washes, dir, 0.0, strength);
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
