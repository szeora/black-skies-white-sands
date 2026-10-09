// Where the title's sky and sand meet at either end of the horizon they meld: the sand lifts into
// the sky as smoke and the sky sinks into the sand as shade, flowing outward, after the painted
// smoke of Pyre's title card and the veils of magic in League of Legends' interface (Roberto,
// October 2026). What it must not be was learnt from what he refused: a smear of the screen
// read as low resolution, and so does any shape with a wide soft edge; ribbons with a traced
// edge read as strange lines, and so does anything that thins to a thread; flat calm layers
// read as hills on the horizon. So it is smoke, with grain, and nothing in it is a line. It is
// kept loose, too: wound tight through itself (`curl`) it drew rings as agate has, and left
// dark blots in the sand like stains.
//
// One field says how much of a point is sand: how far it stands under the horizon, measured in
// the meld's own depth there (`depth`, growing from nothing where the meld begins, `reach` in
// from each side), plus smoke made of noise warped twice through itself (`curl`) and carried
// outward (`phase`, the title's own clock, which it stops to hold the smoke as it is; `swell` is
// how far the smoke moves the line, `lift` how much more of it rises than sinks). Where that
// field passes from sky to sand it does so over a breadth of its own (`softness`), narrower
// where the smoke's grain is fine, so the meld has wisps and never a blur or an edge; the grain
// stops at six octaves, its finest strand a few pixels across. Under the horizon the smoke is
// broader and calmer, since a dark curl on white sand weighs far more than a white one on the
// dark. Over the body a faint veil thins out a little higher into the sky and lower into the
// sand (`veil`, `veil_rise`), growing from nothing at the line itself so the two sides of it
// still agree; and a few motes of sand drift in it, each a point a pixel or two across
// (`motes`).
//
// The two tones are picked off the screen just clear of the horizon, which the title gives as
// the very row the set draws its line on (`horizon`, TitleStage.horizon_y()): over the sky the
// meld lays the sand's tone and over the sand the sky's, so a horizon given a pixel off would
// show through it as a hairline. A meld thinner than a few pixels is left out altogether
// (`thin`), the middle of the picture is exactly as the set draws it, and nothing is worked out
// for a point the smoke cannot reach.

shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float horizon = 0.42;
uniform float reach = 0.4;
uniform float depth = 0.15;
uniform float phase = 0.0;
uniform float grain = 3.2;
uniform float stretch = 0.55;
uniform float curl = 2.6;
uniform float swell = 3.4;
uniform float lift = 0.1;
uniform float softness = 0.42;
uniform float veil = 0.14;
uniform float veil_rise = 0.7;
uniform float motes = 0.8;
uniform float thin = 5.0;

vec2 flair_slope(vec2 cell) {
	vec2 turned = vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)));
	return -1.0 + 2.0 * fract(sin(turned) * 43758.5453);
}

float flair_noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	vec2 ease = part * part * part * (part * (part * 6.0 - 15.0) + 10.0);
	float low = mix(dot(flair_slope(cell), part),
			dot(flair_slope(cell + vec2(1.0, 0.0)), part - vec2(1.0, 0.0)), ease.x);
	float high = mix(dot(flair_slope(cell + vec2(0.0, 1.0)), part - vec2(0.0, 1.0)),
			dot(flair_slope(cell + vec2(1.0, 1.0)), part - vec2(1.0, 1.0)), ease.x);
	return mix(low, high, ease.y);
}

float flair_smoke(vec2 at, int octaves) {
	float sum = 0.0;
	float gain = 0.5;
	mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int octave = 0; octave < octaves; octave++) {
		sum += flair_noise(at) * gain;
		at = turn * at * 2.03 + vec2(3.7, 1.9);
		gain *= 0.5;
	}
	return sum;
}

float flair_motes(vec2 uv, vec2 pixel, float outward, float cover) {
	vec2 drift = vec2(outward * phase * 0.9, -phase * 0.5);
	vec2 at = (uv - drift * vec2(pixel.x / pixel.y, 1.0) * 0.35) / (pixel * 46.0);
	vec2 cell = floor(at);
	vec2 seed = flair_slope(cell + vec2(17.0, 43.0)) * 0.5 + 0.5;
	vec2 spot = (fract(at) - (0.2 + 0.6 * seed)) * 46.0;
	float size = mix(0.7, 1.5, fract(seed.x * 7.31));
	float glint = 0.5 + 0.5 * sin(phase * 40.0 * (0.4 + seed.y) + seed.x * 6.283);
	return (1.0 - smoothstep(size - 0.6, size + 0.6, length(spot))) * step(0.62, seed.y)
			* glint * cover;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 pixel = SCREEN_PIXEL_SIZE;
	float side = 1.0 - smoothstep(0.0, reach, min(uv.x, 1.0 - uv.x));
	float span = max(depth * side * side, 1e-6);
	float under = (uv.y - horizon) / span;
	float whole = smoothstep(thin * 0.3, thin, span / pixel.y);
	COLOR = vec4(0.0);
	if (whole > 0.0 && abs(under + lift) < swell + softness * 1.6 + veil_rise) {
		float outward = sign(uv.x - 0.5);
		vec2 spot = vec2(uv.x * pixel.y / pixel.x * stretch, uv.y) * grain;
		vec2 flow = vec2(outward * phase, 0.0);
		vec2 rise = vec2(0.0, phase * 0.35);
		vec2 first = vec2(flair_smoke(spot - flow * 0.4 + rise, 4),
				flair_smoke(spot + vec2(5.2, 1.3) - flow * 0.4 + rise, 4));
		vec2 second = vec2(flair_smoke(spot + curl * first + vec2(1.7, 9.2) - flow * 0.7, 4),
				flair_smoke(spot + curl * first + vec2(8.3, 2.8) - flow * 0.7, 4));
		float smoke = flair_smoke(spot + curl * 0.8 * second - flow, 6);
		float fine = flair_smoke(spot * 5.0 + 2.0 * second - flow * 5.0, 3);
		float below = smoothstep(0.0, 0.8, under);
		float breadth = softness * mix(mix(0.6, 1.0, smoothstep(-0.25, 0.25, fine)), 2.0,
				below);
		float sand = smoothstep(-breadth, breadth,
				under + lift + smoke * swell * mix(1.0, 0.5, below));
		float sheet = flair_smoke(spot * vec2(0.6, 1.3) + curl * 0.5 * first - flow * 1.3
				+ vec2(2.3, 6.1), 4);
		float far = abs(under + lift) / (swell * 0.5 + veil_rise);
		float hung = veil * smoothstep(0.0, 0.6, abs(under)) * (1.0 - smoothstep(0.0, 1.0, far))
				* smoothstep(-0.2, 0.35, sheet);
		float shows = step(horizon, uv.y);
		float lifted = 1.0 - (1.0 - sand) * (1.0 - hung);
		float sunk = 1.0 - sand * (1.0 - hung * 0.5);
		lifted = max(lifted, flair_motes(uv, pixel, outward, hung * motes * 2.0));
		vec3 sky_tone = vec3(1.0);
		for (int step_x = -2; step_x <= 2; step_x++) {
			vec2 at = vec2(uv.x + float(step_x) * 3.0 * pixel.x, horizon - 5.0 * pixel.y);
			sky_tone = min(sky_tone, textureLod(screen_texture, at, 0.0).rgb);
		}
		vec3 sand_tone = textureLod(screen_texture, vec2(uv.x, horizon + 5.0 * pixel.y),
				0.0).rgb;
		COLOR = vec4(mix(sand_tone, sky_tone, shows), mix(lifted, sunk, shows) * whole);
	}
}
