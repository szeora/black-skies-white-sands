// Noise shared by the ground and the sea: two hashes, value noise with its gradient, a
// four-octave fbm, and a 4 x 4 ordered dither for see-through holes.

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

float bayer2(vec2 at) {
	at = floor(at);
	return fract(at.x * 0.5 + at.y * at.y * 0.75);
}

float bayer4(vec2 at) {
	return bayer2(at * 0.5) * 0.25 + bayer2(at);
}
