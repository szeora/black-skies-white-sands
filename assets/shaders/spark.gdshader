shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add,
		vertex_lighting;

uniform float softness: hint_range(0.5, 8.0) = 2.5;
uniform float core: hint_range(0.0, 1.0) = 0.35;
uniform sampler2D depth_sheet: hint_depth_texture, filter_linear_mipmap;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],
			INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX[0] *= length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX[1] *= length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX[2] *= length(MODEL_MATRIX[2].xyz);
}

void fragment() {
	float away = length(UV - vec2(0.5)) * 2.0;
	float body = pow(clamp(1.0 - away, 0.0, 1.0), softness) + core * (1.0 - step(0.35, away));
	float near_ground = 1.0;
	float scene_depth = texture(depth_sheet, SCREEN_UV).x;
	vec4 upright = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, scene_depth, 1.0);
	float behind = -(upright.z / upright.w);
	near_ground = clamp((behind - (-VERTEX.z)) * 2.0, 0.0, 1.0);
	ALBEDO = COLOR.rgb;
	ALPHA = clamp(body, 0.0, 1.0) * COLOR.a * near_ground;
}
