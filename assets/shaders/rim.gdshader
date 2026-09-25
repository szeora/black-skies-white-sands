shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, ambient_light_disabled, fog_disabled;

// A rim of light: a crisp bright band along part of a body's silhouette, only where the key light
// falls on it, gone wherever the body stands in shadow. Only a directional light bright enough to
// be the key (the moon, not the faint fill from the other side) casts it, and it takes that
// light's colour but not its strength, so it never blooms into a glassy outline. It is laid over a
// body as its material_overlay (Avatar does it), so the stand-ins and the real models share it.
// The look is authored in characters/rim.tres; `fade` is set per body, so a fading body takes its
// rim with it.

uniform vec4 rim_tint : source_color = vec4(1.0, 0.97, 0.92, 1.0);
uniform float width : hint_range(0.0, 1.0) = 0.18;
uniform float softness : hint_range(0.0, 0.2) = 0.02;
uniform float strength = 1.4;
uniform float lit_from : hint_range(-1.0, 1.0) = 0.3;
uniform float key_from = 2.5;
instance uniform float fade = 1.0;

void fragment() {
	ALBEDO = rim_tint.rgb;
}

void light() {
	float power = max(max(LIGHT_COLOR.r, max(LIGHT_COLOR.g, LIGHT_COLOR.b)), 0.001);
	float key = LIGHT_IS_DIRECTIONAL ? smoothstep(key_from * 0.6, key_from, power) : 0.0;
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float band = smoothstep(1.0 - width - softness, 1.0 - width + softness, edge);
	float lit = smoothstep(lit_from - 0.05, lit_from + 0.05, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += band * lit * key * ATTENUATION * LIGHT_COLOR / power * strength * fade;
}
