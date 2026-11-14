shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled,
		fog_disabled;

// A sprite of an effect: a square that faces the eye, one of the shapes sheet's pictures on it
// (a soft dot, a brush's dab, a star, a ring), eaten away by the noise sheet as it ages. It is
// what a particle wears (a mote, a spark, a wisp), and a single square can wear it too (a
// flash). A particle tells it how much of its life is spent (INSTANCE_CUSTOM, y over w, as the
// engine's particle material writes it) and how it is turned (x); a square alone is eaten by
// its layer's `gone`. With `along` it is a streak: it keeps its own length, which a particle
// aligned to its velocity lays along its way, and turns only about that to face the eye.
// With `twinkle` it comes and goes that many times in its life, each on a beat of its own, as
// a mote of gold turning in a light does.
//
// Laid over what is behind it as every layer is (premultiplied alpha, `cover`), in its
// effect's three tones.

#include "res://assets/shaders/effects/effect.gdshaderinc"

uniform sampler2D shapes: filter_linear_mipmap, repeat_disable;
uniform sampler2D sheet: filter_linear, repeat_enable;
uniform vec4 shape_channel = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 bite_channel = vec4(0.0, 0.0, 0.0, 1.0);
uniform float bite_tiling = 0.5;
uniform bool along = false;
uniform float spends: hint_range(0.0, 1.0) = 1.0;
uniform float twinkle: hint_range(0.0, 16.0) = 0.0;
uniform float density: hint_range(0.0, 8.0) = 1.5;
uniform float heat: hint_range(0.0, 4.0) = 1.0;
uniform float edge: hint_range(0.01, 1.0) = 0.2;
uniform float cover: hint_range(0.0, 1.0) = 0.3;
uniform float glow: hint_range(0.0, 8.0) = 1.0;
uniform float soft: hint_range(0.0, 4.0) = 0.25;
uniform sampler2D depth_sheet: hint_depth_texture, filter_nearest;

instance uniform vec4 tone_core: source_color = vec4(1.0, 0.98, 0.94, 1.0);
instance uniform vec4 tone_body: source_color = vec4(0.9, 0.95, 1.0, 1.0);
instance uniform vec4 tone_shade: source_color = vec4(0.1, 0.1, 0.35, 1.0);
instance uniform float gone = 0.0;
instance uniform float strength = 1.0;
instance uniform float seed = 0.0;

varying float spent;
varying float own;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz),
			length(MODEL_MATRIX[2].xyz));
	if (along) {
		vec3 up = MODEL_MATRIX[1].xyz / max(size.y, 0.0001);
		vec3 eye = normalize(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz);
		vec3 side = normalize(cross(up, eye));
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side * size.x, 0.0), vec4(up * size.y, 0.0),
				vec4(cross(side, up) * size.z, 0.0), MODEL_MATRIX[3]);
	} else {
		float turn = INSTANCE_CUSTOM.x;
		mat4 spin = mat4(vec4(cos(turn), -sin(turn), 0.0, 0.0),
				vec4(sin(turn), cos(turn), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0),
				vec4(0.0, 0.0, 0.0, 1.0));
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size.x,
				INV_VIEW_MATRIX[1] * size.y, INV_VIEW_MATRIX[2] * size.z, MODEL_MATRIX[3])
				* spin;
	}
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	spent = INSTANCE_CUSTOM.w > 0.0 ? clamp(INSTANCE_CUSTOM.y / INSTANCE_CUSTOM.w, 0.0, 1.0)
			: 0.0;
	own = float(INSTANCE_ID) * 0.137;
}

void fragment() {
	float shape = effect_pick(texture(shapes, UV), shape_channel);
	float bite = effect_pick(texture(sheet, UV * bite_tiling + own + seed), bite_channel);
	float eaten = max(gone, spent * spends);
	float within = effect_depth_in(shape * (0.5 + bite), eaten, edge);
	float left = smoothstep(0.0, edge, within);
	float warmth = clamp(shape * heat * (1.0 - 0.5 * eaten), 0.0, 1.0);
	vec3 colour = effect_tone(warmth, tone_shade.rgb, tone_body.rgb, tone_core.rgb, glow);
	float solid = left * clamp(shape * density, 0.0, 1.0) * COLOR.a * strength;
	if (twinkle > 0.0) {
		solid *= 0.25 + 0.75 * pow(0.5 + 0.5 * sin(spent * twinkle * TAU + own * 47.0), 2.0);
	}
	if (soft > 0.0) {
		solid *= effect_clear(depth_sheet, SCREEN_UV, INV_PROJECTION_MATRIX, -VERTEX.z, soft);
	}
	ALBEDO = colour * solid;
	ALPHA = solid * cover;
}
