shader_type canvas_item;

uniform vec2 span = vec2(1920.0, 1080.0);
uniform float unit_height = 1080.0;
uniform float horizon = 0.5;

uniform vec3 deep_tint : source_color = vec3(0.022, 0.010, 0.040);
uniform vec3 rim_tint : source_color = vec3(0.105, 0.055, 0.150);
uniform float rim_fall = 0.55;

uniform float star_scale = 64.0;
uniform float star_cut = 0.955;
uniform float star_glow = 1.1;
uniform float star_sigma = 0.06;
uniform float star_spread = 2.6;
uniform float far_scale = 160.0;
uniform float far_cut = 0.965;
uniform float far_sigma = 0.08;
uniform vec3 star_tint : source_color = vec3(1.0, 0.95, 0.98);

uniform vec2 band_origin = vec2(0.9, 0.15);
uniform vec2 band_normal = vec2(0.6, 0.8);
uniform vec3 band_tint : source_color = vec3(0.52, 0.36, 0.70);
uniform float band_width = 0.3;
uniform float band_strength = 0.5;

float hash12(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

vec3 hash32(vec2 p) {
	return vec3(hash12(p), hash12(p + 17.1), hash12(p + 41.7));
}

float noise12(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = fract(p);
	part = part * part * (3.0 - 2.0 * part);
	float a = hash12(cell);
	float b = hash12(cell + vec2(1.0, 0.0));
	float c = hash12(cell + vec2(0.0, 1.0));
	float d = hash12(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, part.x), mix(c, d, part.x), part.y);
}

float fbm12(vec2 p) {
	float sum = 0.0;
	float gain = 0.5;
	for (int step = 0; step < 5; step++) {
		sum += noise12(p) * gain;
		p *= 2.03;
		gain *= 0.5;
	}
	return sum;
}

float field_of_stars(vec2 at, float scale, float cut, float sigma, float pixel) {
	vec2 spot = at * scale;
	vec2 cell = floor(spot);
	vec2 part = fract(spot) - 0.5;
	float wide = max(sigma, pixel * 0.85);
	float keep = (sigma * sigma) / (wide * wide);
	float lit = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 step = vec2(float(x), float(y));
			vec3 seed = hash32(cell + step);
			if (seed.z < cut) {
				continue;
			}
			vec2 away = step + (seed.xy - 0.5) * 0.6 - part;
			float gap = dot(away, away);
			float bright = pow((seed.z - cut) / max(1.0 - cut, 0.001), star_spread);
			lit += bright * keep * exp(-gap / (2.0 * wide * wide));
		}
	}
	return lit;
}

void fragment() {
	vec2 at = UV * span / unit_height;
	float up = clamp((horizon - UV.y) / max(horizon, 0.001), 0.0, 1.0);
	vec3 base = mix(rim_tint, deep_tint, pow(up, rim_fall));

	float across = abs(dot(at - band_origin, normalize(band_normal)));
	float belt = 1.0 - smoothstep(0.0, band_width, across);
	float churn = fbm12(at * 3.4 + vec2(11.0, 5.0));
	float milk = belt * pow(clamp(churn, 0.0, 1.0), 1.7) * band_strength;

	float pixel = length(fwidth(at));
	float near_stars = field_of_stars(at, star_scale, star_cut, star_sigma, pixel * star_scale);
	float far_stars = field_of_stars(at, far_scale, far_cut, far_sigma, pixel * far_scale);

	float fade = smoothstep(0.0, 0.08, up);
	vec3 glow = star_tint * (near_stars + far_stars * (0.35 + belt * 0.9)) * star_glow * fade;
	COLOR = vec4(base + band_tint * milk * fade + glow, 1.0);
}
