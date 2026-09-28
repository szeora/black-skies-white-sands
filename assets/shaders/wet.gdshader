shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

// A body soaked by the water it waded or swam through: laid over every body as the next pass of
// its own copy of the rim (characters/wet.tres), darkening and glossing it below the height
// the water reached (`wet_top`, a height in the world) as much as it is still wet (`wet_amount`,
// 1 just out of the water, falling to nothing as it dries). The line wavers a little, so it
// never reads as a ruled edge. Both are set on each body's own copy (Avatar.set_wet()); a dry
// body draws nothing here at all. Every value is a placeholder.

uniform vec4 wet_tint : source_color = vec4(0.02, 0.02, 0.05, 1.0);
uniform float darken : hint_range(0.0, 1.0) = 0.42;
uniform float wet_roughness : hint_range(0.0, 1.0) = 0.22;
uniform float line_soft = 0.06;
uniform float line_waver = 0.05;
uniform float wet_top = -1000.0;
uniform float wet_amount = 0.0;
uniform float fade = 1.0;

varying float height;
varying vec2 around;

void vertex() {
	if (wet_amount <= 0.001) {
		VERTEX = vec3(0.0);
	}
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	height = world.y;
	around = world.xz;
}

void fragment() {
	float waver = sin(around.x * 9.0 + around.y * 7.0) * line_waver;
	float wet = (1.0 - smoothstep(wet_top - line_soft, wet_top + line_soft, height + waver))
			* wet_amount * fade;
	if (wet <= 0.01) {
		discard;
	}
	ALBEDO = wet_tint.rgb;
	ALPHA = wet * darken;
	ROUGHNESS = wet_roughness;
	SPECULAR = 0.8;
}
