// The painted smoke the game draws its supernatural and its melds with (the title's horizon,
// horizon_flair.gdshader; the smoke off a Nightmare, nightmare_smoke.gdshader; the sky's washes
// are made the same way in three dimensions, night_sky.gdshaderinc). What makes it read as
// painted and not as a blur or a pattern: noise warped twice through itself (`smoke_fbm` fed its
// own output), so it curls and folds; one field passed through a `smoothstep` whose breadth
// follows a finer noise, so its edges are soft in places and crisp in others; and grain down to a
// few pixels and no finer. Callers keep its motion on a clock of their own, never on TIME.

// A cell's random slope, -1 to 1 on each axis.
vec2 smoke_slope(vec2 cell) {
	vec2 turned = vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)));
	return -1.0 + 2.0 * fract(sin(turned) * 43758.5453);
}

// Gradient noise in two dimensions, about -0.7 to 0.7.
float smoke_noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	vec2 ease = part * part * part * (part * (part * 6.0 - 15.0) + 10.0);
	float low = mix(dot(smoke_slope(cell), part),
			dot(smoke_slope(cell + vec2(1.0, 0.0)), part - vec2(1.0, 0.0)), ease.x);
	float high = mix(dot(smoke_slope(cell + vec2(0.0, 1.0)), part - vec2(0.0, 1.0)),
			dot(smoke_slope(cell + vec2(1.0, 1.0)), part - vec2(1.0, 1.0)), ease.x);
	return mix(low, high, ease.y);
}

// The noise summed over octaves, each turned against the last so no axis shows.
float smoke_fbm(vec2 at, int octaves) {
	float sum = 0.0;
	float gain = 0.5;
	mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int octave = 0; octave < octaves; octave++) {
		sum += smoke_noise(at) * gain;
		at = turn * at * 2.03 + vec2(3.7, 1.9);
		gain *= 0.5;
	}
	return sum;
}
