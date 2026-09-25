shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// The boundary of one battle area.
//
// The line is centred ON the boundary, not drawn inside it. The plate mesh overhangs the area by
// half a line so it has room to. Two areas that share a border each draw their line in the same
// world place, so the two coincide and the shared border is exactly as thick as an outer one —
// drawn inside, they would sit side by side and every shared border would read double width.
//
// unshaded hands ALBEDO straight out and ignores EMISSION, so the glow is ALBEDO pushed past 1.0:
// that is what crosses the environment's glow threshold and blooms. A white line at 1.0 would be
// exactly as bright as the sand it lies on, and invisible.

uniform vec2 span = vec2(8.0, 16.0);
uniform vec2 plate = vec2(8.0, 16.0);
uniform vec4 edge_tint: source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float wide = 0.07;
uniform float soft = 0.06;
uniform float glow: hint_range(0.0, 3.0) = 1.0;
uniform float gain: hint_range(1.0, 8.0) = 3.4;

// A warning drawn as a second, pulsing line a little inside the border, so it never shares the
// place of a neighbour's line and always reads as belonging to this area.
uniform vec4 threat_tint: source_color = vec4(1.0, 0.36, 0.30, 1.0);
uniform float threat: hint_range(0.0, 1.0) = 0.0;
uniform float inset = 0.3;
uniform float pulse = 4.0;

void fragment() {
	vec2 at = (UV - vec2(0.5)) * plate;
	vec2 inward = span * 0.5 - abs(at);
	float rim = min(inward.x, inward.y);
	float line = 1.0 - smoothstep(wide, wide + soft, abs(rim));
	float beat = 0.7 + 0.3 * sin(TIME * pulse);
	float warn = threat * beat * (1.0 - smoothstep(wide, wide + soft, abs(rim - inset)));

	ALBEDO = mix(edge_tint.rgb * glow, threat_tint.rgb * 1.6, step(line, warn)) * gain;
	ALPHA = max(line * edge_tint.a, warn * threat_tint.a);
}
