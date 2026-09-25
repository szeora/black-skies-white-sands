shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform int look = 0;
uniform vec2 span = vec2(8.0, 16.0);
uniform vec4 tint: source_color = vec4(1.0, 0.45, 0.12, 1.0);
uniform vec4 deep_tint: source_color = vec4(0.5, 0.06, 0.02, 1.0);
uniform float strength: hint_range(0.0, 3.0) = 1.0;
uniform float speed: hint_range(0.0, 4.0) = 1.0;
uniform float grain: hint_range(0.5, 12.0) = 3.0;
uniform float fade_edge: hint_range(0.0, 1.0) = 0.22;

float hashed(vec2 at) {
	return fract(sin(dot(at, vec2(127.1, 311.7))) * 43758.5453);
}

float noised(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	float a = hashed(cell);
	float b = hashed(cell + vec2(1.0, 0.0));
	float c = hashed(cell + vec2(0.0, 1.0));
	float d = hashed(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, part.x), mix(c, d, part.x), part.y);
}

float fbm(vec2 at) {
	float sum = 0.0;
	float weight = 0.5;
	for (int step = 0; step < 4; step++) {
		sum += noised(at) * weight;
		at *= 2.02;
		weight *= 0.5;
	}
	return sum;
}

float ridged(vec2 at) {
	return 1.0 - abs(fbm(at) * 2.0 - 1.0);
}

void fragment() {
	vec2 metres = (UV - vec2(0.5)) * span;
	vec2 field = metres / grain;
	float clock = TIME * speed;
	float shape = 0.0;
	vec3 shade = tint.rgb;
	if (look == 0) {
		float flame = fbm(field * 1.6 + vec2(0.0, -clock * 1.3));
		float flick = fbm(field * 3.4 + vec2(clock * 0.7, -clock * 2.1));
		shape = smoothstep(0.42, 0.82, flame * 0.65 + flick * 0.45);
		shade = mix(deep_tint.rgb, tint.rgb, smoothstep(0.35, 0.95, shape));
		shape *= 0.75 + 0.25 * sin(clock * 6.0 + metres.x);
	} else if (look == 1) {
		float drift = fbm(field * 1.4 + vec2(clock * 0.12, clock * 0.07)) * 2.2;
		float wave = sin((metres.x * 1.1 + metres.y * 0.6) * 1.3 + clock * 1.7 + drift);
		float swell = sin((metres.x * -0.7 + metres.y * 1.4) * 1.6 - clock * 1.1 + drift * 0.6);
		float ridges = pow(max(wave, 0.0) * max(swell, 0.0), 2.5);
		float sheen = 0.22 + fbm(field * 1.1 - clock * 0.1) * 0.3;
		shape = sheen * 0.8 + ridges * 1.3;
		shade = mix(deep_tint.rgb, tint.rgb, clamp(ridges * 1.5 + sheen * 0.4, 0.0, 1.0));
	} else if (look == 2) {
		float cloud = fbm(field * 0.9 + vec2(clock * 0.15, clock * 0.11));
		float veins = ridged(field * 2.1 - vec2(clock * 0.08, 0.0));
		shape = smoothstep(0.30, 0.85, cloud * 0.8 + veins * 0.35) * 0.8;
		shade = mix(deep_tint.rgb, tint.rgb, cloud);
	} else if (look == 3) {
		float rings = sin(length(metres) * 1.5 - clock * 2.2) * 0.5 + 0.5;
		float haze = fbm(field * 1.2 + clock * 0.25);
		shape = (pow(rings, 3.0) * 0.8 + haze * 0.5) * (1.0 - length(metres) / max(span.x, span.y));
		shade = mix(tint.rgb, deep_tint.rgb, haze * 0.5);
	} else {
		float vines = ridged(field * 2.6 + vec2(clock * 0.05, 0.0));
		float bramble = ridged(field * 5.1 - vec2(0.0, clock * 0.04));
		shape = smoothstep(0.72, 0.98, max(vines, bramble * 0.9));
		shade = mix(deep_tint.rgb, tint.rgb, bramble);
	}
	vec2 inward = vec2(0.5) - abs(UV - vec2(0.5));
	float hem = smoothstep(0.0, fade_edge * 0.5, min(inward.x, inward.y));
	ALBEDO = shade;
	EMISSION = shade * max(strength - 1.0, 0.0) * shape;
	ALPHA = clamp(shape * strength, 0.0, 1.0) * hem * tint.a;
}
