// Where the title's sky and sand meet at either end of the horizon they flow into each other, as
// League of Legends draws its interface's flair (Roberto, October 2026, after a smoky melt that
// read as low resolution): crisp shapes cut out of smooth, flowing noise at the screen's own
// resolution, never a blur. Toward each side of the screen the line where sky gives way to sand
// rolls in slow waves, curled by a warp that turns as it goes (`reach`, `depth`), traced by a fine
// line in the mist's tint (`line_tint`); and out of it the horizon unravels into ribbons, each the
// thickest by the line and tapering to nothing as it runs off (`ribbon_width`), the sand's into
// the sky (as far as `ribbon_rise`, clear of the moons) and the sky's a shorter way into the sand
// (`ribbon_fall`), where a dark stroke weighs more. Everything streams outward, toward the edges,
// unhurried (`drift`). Every shape is a flat tone of the ground it came from, picked off the
// screen just clear of the horizon, its edge a pixel wide. What the screen shows right at the
// horizon is read from its brightness, so the shapes meet the set's own line wherever it falls to
// the pixel. In the middle it leaves the picture exactly as it was. It holds still while the
// interface does (`still`).

shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float horizon = 0.42;
uniform float reach = 0.4;
uniform float depth = 0.16;
uniform float grain = 5.0;
uniform float drift = 0.012;
uniform float ribbon_width = 4.5;
uniform float ribbon_rise = 1.0;
uniform float ribbon_fall = 0.75;
uniform vec4 line_tint : source_color = vec4(0.62, 0.56, 0.66, 0.7);
uniform float line_width = 1.0;
uniform bool still = false;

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

float flair_waves(vec2 at) {
	return flair_noise(at) * 0.7
			+ flair_noise(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * at * 2.03 + vec2(3.7, 1.9)) * 0.3;
}

float flair_line(float field, float width) {
	float apart = abs(field) / max(fwidth(field), 1e-6);
	return 1.0 - smoothstep(width - 0.5, width + 0.5, apart);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 pixel = SCREEN_PIXEL_SIZE;
	float aspect = pixel.y / pixel.x;
	float time = still ? 0.0 : TIME * drift;
	float side = 1.0 - smoothstep(0.0, reach, min(uv.x, 1.0 - uv.x));
	side *= side;
	float outward = sign(uv.x - 0.5);
	vec2 spot = vec2(uv.x * aspect, uv.y) * grain;
	vec2 flow = vec2(outward * time * grain, 0.0);
	vec2 warp = vec2(flair_waves(spot * vec2(0.4, 1.0) + vec2(0.0, time * 2.0)),
			flair_waves(spot * vec2(0.4, 1.0) + vec2(4.3, 1.7) - vec2(time * 2.0, 0.0)));
	float rise = uv.y - horizon;
	float span = max(depth * side, 1e-5);
	float cut = rise / span + flair_waves(spot * vec2(0.5, 1.4) - flow + warp * 1.2) * 2.6;
	float edge = max(fwidth(cut), 1e-6);
	float sand = smoothstep(-edge, edge, cut);
	float strand = flair_noise(spot * vec2(0.3, 1.8) - flow * 1.4 + warp * 0.8 + vec2(2.9, 8.1));
	float runs = depth * mix(ribbon_rise, ribbon_fall, step(0.0, rise));
	float thick = ribbon_width * side * (1.0 - smoothstep(0.0, runs, abs(rise)));
	float apart = abs(strand) / max(fwidth(strand), 1e-6);
	float ribbon = (1.0 - smoothstep(thick - 0.5, thick + 0.5, apart)) * clamp(thick, 0.0, 1.0);
	float ground = mix(sand, 1.0 - sand, ribbon);
	vec3 here = textureLod(screen_texture, uv, 0.0).rgb;
	float bright = smoothstep(0.3, 0.6, dot(here, vec3(0.299, 0.587, 0.114)));
	float near = 1.0 - smoothstep(2.0 * pixel.y, 4.0 * pixel.y, abs(rise));
	float truth = mix(step(0.0, rise), bright, near);
	vec3 sky_tone = vec3(1.0);
	for (int step_x = -2; step_x <= 2; step_x++) {
		vec2 at = vec2(uv.x + float(step_x) * 3.0 * pixel.x, horizon - 4.0 * pixel.y);
		sky_tone = min(sky_tone, textureLod(screen_texture, at, 0.0).rgb);
	}
	vec3 sand_tone = textureLod(screen_texture, vec2(uv.x, horizon + 4.0 * pixel.y), 0.0).rgb;
	vec3 fill = mix(sky_tone, sand_tone, ground);
	float band = (1.0 - step(depth * 1.8, abs(rise))) * step(0.001, side);
	float differs = abs(ground - truth) * band;
	float traced = flair_line(cut, line_width) * smoothstep(0.02, 0.3, side) * line_tint.a
			* band;
	float alpha = differs * (1.0 - traced) + traced;
	vec3 tone = (fill * differs * (1.0 - traced) + line_tint.rgb * traced) / max(alpha, 1e-6);
	COLOR = vec4(tone, alpha);
}
