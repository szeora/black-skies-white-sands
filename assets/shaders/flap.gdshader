shader_type spatial;
render_mode cull_disabled;

// A flyer's wings beating, for a shape with no bones (the placeholder silhouettes of Flock):
// every vertex out along the wingspan (the shape's x) rises and falls with the beat, the further
// out the more, so the wings flap about the body, which stays still. Each flyer beats at its own
// time (its instance's `phase`), gliding with its wings level now and then (`glide_share`).

uniform vec4 tint : source_color = vec4(1.0);
uniform float span = 0.38;
uniform float beat = 7.0;
uniform float swing = 0.55;
uniform float glide_share : hint_range(0.0, 1.0) = 0.35;
instance uniform float phase = 0.0;

void vertex() {
	float out_along = clamp(abs(VERTEX.x) / span, 0.0, 1.0);
	float cycle = TIME * 0.35 + phase * 3.7;
	float gliding = smoothstep(1.0 - glide_share, 1.0, sin(cycle) * 0.5 + 0.5);
	float lift = sin(TIME * beat + phase * 6.28) * (1.0 - gliding);
	VERTEX.y += lift * swing * out_along * out_along * span;
}

void fragment() {
	ALBEDO = tint.rgb;
	ROUGHNESS = 0.8;
}
