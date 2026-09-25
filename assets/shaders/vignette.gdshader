shader_type canvas_item;

// A soft darkening toward the corners of the screen, drawn over the 3D and under every interface
// layer. GameEnvironment lays it, so each place (the sands, the hall) can take its own strength.

uniform float strength : hint_range(0.0, 1.0) = 0.35;
uniform float reach : hint_range(0.0, 1.5) = 0.55;
uniform float edge : hint_range(0.5, 2.0) = 1.2;
uniform vec4 tint : source_color = vec4(0.02, 0.01, 0.04, 1.0);

void fragment() {
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 centred = vec2((UV.x - 0.5) * aspect, UV.y - 0.5) * 2.0 / sqrt(aspect * aspect + 1.0);
	float shade = smoothstep(reach, edge, length(centred));
	COLOR = vec4(tint.rgb, shade * strength);
}
