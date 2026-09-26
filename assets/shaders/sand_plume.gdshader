shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

// A puff of blown sand, facing the camera: the plumes torn off the dunes' crests, the veils of
// sand a gust drives along the ground, and the dust devils' columns (SandWind). Soft at its edge
// and broken up by a noise so no two read alike, it fades where it meets the ground behind it, as
// the motes of dust do (spark.gdshader), and takes its colour and how thick it is from its
// particle.

#include "res://assets/shaders/noise.gdshaderinc"

uniform float softness : hint_range(0.5, 6.0) = 1.6;
uniform float grain : hint_range(0.0, 1.0) = 0.5;
uniform float grain_size = 3.0;
uniform sampler2D depth_sheet : hint_depth_texture, filter_linear_mipmap;

varying float luck;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],
			INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX[0] *= length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX[1] *= length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX[2] *= length(MODEL_MATRIX[2].xyz);
	luck = hash21(MODEL_MATRIX[3].xz * 1.37 + MODEL_MATRIX[3].y);
}

void fragment() {
	float away = length(UV - vec2(0.5)) * 2.0;
	float body = pow(clamp(1.0 - away, 0.0, 1.0), softness);
	float broken = noise_slope(UV * grain_size + luck * 17.0).x;
	body *= mix(1.0, smoothstep(0.2, 0.8, broken), grain);
	float scene_depth = texture(depth_sheet, SCREEN_UV).x;
	vec4 upright = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, scene_depth, 1.0);
	float behind = -(upright.z / upright.w);
	float near_ground = clamp((behind - (-VERTEX.z)) * 1.5, 0.0, 1.0);
	ALBEDO = COLOR.rgb;
	ALPHA = clamp(body, 0.0, 1.0) * COLOR.a * near_ground;
}
