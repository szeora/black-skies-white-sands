shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;

uniform float erosion: hint_range(0.0, 1.0) = 0.55;
uniform float climb: hint_range(0.0, 4.0) = 1.4;
uniform float grain: hint_range(1.0, 16.0) = 7.0;
uniform float taper: hint_range(0.5, 4.0) = 1.6;
uniform float core: hint_range(0.0, 1.0) = 0.12;
uniform sampler2D depth_sheet: hint_depth_texture, filter_linear_mipmap;

varying vec2 seedling;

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
	for (int step = 0; step < 3; step++) {
		sum += noised(at) * weight;
		at *= 2.03;
		weight *= 0.5;
	}
	return sum;
}

void vertex() {
	seedling = INSTANCE_CUSTOM.xy;
}

void fragment() {
	vec2 at = UV;
	float from_base = clamp(at.y, 0.0, 1.0);
	float waist = abs(at.x - 0.5) * 2.0;
	float width = pow(from_base, 0.5);
	float body = 1.0 - smoothstep(width * 0.15, width, waist);
	float lick = fbm(vec2(at.x * grain, at.y * grain + TIME * climb)
			+ vec2(seedling.x * 13.0, seedling.y * 17.0));
	float veil = mix(1.0 - erosion * 0.75, 1.0, lick);
	float shape = body * veil * smoothstep(0.0, 0.18, from_base) * (0.3 + from_base * 0.7);
	float hot = pow(clamp(shape, 0.0, 1.0), 3.0) * core * from_base;
	float scene_depth = texture(depth_sheet, SCREEN_UV).x;
	vec4 upright = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, scene_depth, 1.0);
	float behind = -(upright.z / upright.w);
	float clearance = clamp((behind - (-VERTEX.z)) * 2.0, 0.0, 1.0);
	ALBEDO = COLOR.rgb + vec3(hot);
	ALPHA = clamp(shape, 0.0, 1.0) * COLOR.a * 0.75 * clearance;
}
