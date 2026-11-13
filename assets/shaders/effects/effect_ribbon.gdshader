shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled,
		fog_disabled;

// The ribbon a Trail3D lays (Godot 4.8) behind something that moves: a bolt, a blade, a body
// at speed. The trail gives each point its colour, which it holds to 1 and which here is only
// how much of the ribbon is left there (its alpha, falling to the tail); the ribbon's colour is
// its effect's three tones, hot along its spine and at its head, streaked along its length by
// the noise sheet, and raised past white so that it blooms. The turning to face the eye is the
// engine's own (CUSTOM0 carries the trail's way in xyz and half its width in w; a trail
// aligned to its node leaves it at nothing and keeps the node's own facing).

#include "res://assets/shaders/effects/effect.gdshaderinc"

uniform sampler2D sheet: filter_linear, repeat_enable;
uniform vec4 main_channel = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec2 main_tiling = vec2(1.0, 1.0);
uniform vec2 main_speed = vec2(0.0, 0.0);
uniform float streaks: hint_range(0.0, 1.0) = 0.5;
uniform float spine: hint_range(0.25, 8.0) = 1.5;
uniform float density: hint_range(0.0, 8.0) = 2.0;
uniform float heat: hint_range(0.0, 4.0) = 1.0;
uniform float cover: hint_range(0.0, 1.0) = 0.4;
uniform float glow: hint_range(0.0, 8.0) = 1.0;

instance uniform vec4 tone_core: source_color = vec4(1.0, 0.98, 0.94, 1.0);
instance uniform vec4 tone_body: source_color = vec4(0.82, 0.88, 1.0, 1.0);
instance uniform vec4 tone_shade: source_color = vec4(0.25, 0.3, 0.5, 1.0);
instance uniform float age = 0.0;
instance uniform float strength = 1.0;
instance uniform float seed = 0.0;

void vertex() {
	if (dot(CUSTOM0.xyz, CUSTOM0.xyz) > 0.0) {
		vec3 toward = VERTEX - (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		vec3 way = CUSTOM0.xyz;
		vec3 across = normalize(cross(toward, way));
		vec3 facing = normalize(cross(way, across));
		VERTEX += CUSTOM0.w * across;
		NORMAL = facing;
		TANGENT = normalize(cross(across, facing));
		BINORMAL = across;
	}
}

void fragment() {
	float value = effect_pick(texture(sheet, UV * main_tiling + age * main_speed + seed),
			main_channel);
	float middle = pow(clamp(1.0 - abs(UV.y * 2.0 - 1.0), 0.0, 1.0), spine);
	float shape = middle * mix(1.0, value * 1.6, streaks) * COLOR.a;
	float warmth = clamp(shape * heat, 0.0, 1.0);
	vec3 colour = effect_tone(warmth, tone_shade.rgb, tone_body.rgb, tone_core.rgb, glow);
	float solid = clamp(shape * density, 0.0, 1.0) * strength;
	ALBEDO = colour * solid;
	ALPHA = solid * cover;
}
