shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// A wisp of the mist a body goes to (MistPuff; Roberto, November 2026: a fallen foe, and
// whoever leaves for the Tower, goes in mist): a quad that always faces the eye, painted with
// the game's smoke (smoke.gdshaderinc: noise warped through itself, soft in places and crisp
// in others), round, thinning from its edges inwards as its `life` runs out. A placeholder
// for Roberto's own effect. Its motion is its puff's clock (`life`), never TIME.

#include "res://assets/shaders/smoke.gdshaderinc"

instance uniform vec4 tint : source_color = vec4(0.82, 0.84, 0.92, 0.8);
instance uniform float life = 0.0;
instance uniform float seed = 0.0;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz),
			length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size.x,
			INV_VIEW_MATRIX[1] * size.y, INV_VIEW_MATRIX[2] * size.z, MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float round = 1.0 - smoothstep(0.45, 1.0, length(at));
	vec2 drift = vec2(seed * 7.3, seed * 3.1 - life * 1.4);
	float curl = smoke_fbm(at * 2.6 + drift, 3);
	float field = smoke_fbm(at * 2.1 + drift + curl * 1.6, 4);
	float breadth = 0.05 + 0.22 * abs(smoke_noise(at * 6.0 + drift));
	float gone = mix(-0.22, 0.3, life);
	float body = smoothstep(gone, gone + breadth, field + round * 0.2 - 0.1);
	float shade = 0.75 + 0.5 * smoothstep(-0.2, 0.3, curl);
	ALBEDO = tint.rgb * shade;
	ALPHA = body * round * (1.0 - life * life) * tint.a;
}
