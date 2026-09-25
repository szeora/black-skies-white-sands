shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, blend_add;

uniform vec4 tint: source_color = vec4(1.0, 0.92, 0.6, 1.0);
uniform float strength: hint_range(0.0, 4.0) = 1.0;
uniform float climb: hint_range(0.0, 4.0) = 0.6;
uniform float rings: hint_range(0.0, 12.0) = 3.0;

void fragment() {
	float up = UV.y;
	float hem = smoothstep(0.0, 0.2, up) * (1.0 - smoothstep(0.3, 0.85, up));
	float band = 0.6 + 0.4 * sin(up * rings * TAU - TIME * climb * TAU);
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	ALBEDO = tint.rgb * strength;
	ALPHA = hem * band * rim * tint.a;
}
