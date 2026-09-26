shader_type particles;

// A dust devil's column (SandWind): every grain of it starts on a small ring at the ground, rises,
// and whirls round the column's middle, faster near its core, the column widening as it climbs,
// each grain fading in off the ground and out at its top. The column is the emitter's own frame,
// so it wanders wherever its node is carried. `strength` fades the whole column in and out.

uniform float height = 11.0;
uniform float rise = 3.2;
uniform float spin = 5.0;
uniform float base_radius = 0.5;
uniform float top_radius = 3.2;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform vec4 tint : source_color = vec4(0.62, 0.6, 0.66, 0.4);

// A number from 0 to 1 for a seed.
float luck_of(uint seed) {
	seed = (seed ^ 61u) ^ (seed >> 16u);
	seed *= 9u;
	seed = seed ^ (seed >> 4u);
	seed *= 0x27d4eb2du;
	seed = seed ^ (seed >> 15u);
	return float(seed % 65536u) / 65535.0;
}

void start() {
	float turn = luck_of(RANDOM_SEED) * TAU;
	float reach = mix(0.6, 1.3, luck_of(RANDOM_SEED + 1u));
	CUSTOM = vec4(turn, 0.0, reach, luck_of(RANDOM_SEED + 2u));
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = vec3(cos(turn), 0.0, sin(turn)) * base_radius * reach;
	VELOCITY = vec3(0.0);
	COLOR = vec4(tint.rgb, 0.0);
}

void process() {
	float climbed = CUSTOM.y + rise * DELTA * mix(0.6, 1.4, CUSTOM.w);
	float share = clamp(climbed / height, 0.0, 1.0);
	float radius = mix(base_radius, top_radius, share * share) * CUSTOM.z;
	float turn = CUSTOM.x + spin * DELTA * mix(1.6, 0.6, share);
	CUSTOM.x = turn;
	CUSTOM.y = climbed;
	TRANSFORM = mat4(1.0);
	float size = mix(0.6, 2.4, share) * mix(0.7, 1.3, CUSTOM.w);
	TRANSFORM[0].x = size;
	TRANSFORM[1].y = size;
	TRANSFORM[2].z = size;
	TRANSFORM[3].xyz = vec3(cos(turn) * radius, climbed, sin(turn) * radius);
	float fade = smoothstep(0.0, 0.08, share) * (1.0 - smoothstep(0.6, 1.0, share));
	COLOR = vec4(tint.rgb, tint.a * fade * strength);
	if (climbed > height) {
		ACTIVE = false;
	}
}
