// Noise shared by the ground, the sea and the dressing: two hashes, value noise with its
// gradient, a four-octave fbm, and the threshold everything that dithers away is cut against.

float hash21(vec2 at) {
	vec3 mixed = fract(vec3(at.xyx) * 0.1031);
	mixed += dot(mixed, mixed.yzx + 33.33);
	return fract((mixed.x + mixed.y) * mixed.z);
}

vec2 hash22(vec2 at) {
	vec3 mixed = fract(vec3(at.xyx) * vec3(0.1031, 0.1030, 0.0973));
	mixed += dot(mixed, mixed.yzx + 33.33);
	return fract((mixed.xx + mixed.yz) * mixed.zy);
}

// Value noise with its gradient: x is the value, yz the slope along x and y.
vec3 noise_slope(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	vec2 ease = part * part * (3.0 - 2.0 * part);
	vec2 ease_rate = 6.0 * part * (1.0 - part);
	float a = hash21(cell);
	float b = hash21(cell + vec2(1.0, 0.0));
	float c = hash21(cell + vec2(0.0, 1.0));
	float d = hash21(cell + vec2(1.0, 1.0));
	float value = a + (b - a) * ease.x + (c - a) * ease.y + (a - b - c + d) * ease.x * ease.y;
	vec2 slope = ease_rate * (vec2(b - a, c - a) + (a - b - c + d) * ease.yx);
	return vec3(value, slope);
}

float fbm(vec2 at) {
	float sum = 0.0;
	float weight = 0.5;
	for (int step = 0; step < 4; step++) {
		sum += noise_slope(at).x * weight;
		at = at * 2.03 + vec2(17.1, 9.4);
		weight *= 0.5;
	}
	return sum;
}

// The threshold a pixel dithers against, from 0 to 1: interleaved gradient noise (Jimenez, 2014),
// which spreads its values so evenly over any few neighbouring pixels that a fade reads as a
// fine, even grain, where an ordered 4 x 4 pattern shows its sixteen cells as a screen of pixels.
float dither(vec2 screen_at) {
	return fract(52.9829189 * fract(dot(floor(screen_at), vec2(0.06711056, 0.00583715))));
}
