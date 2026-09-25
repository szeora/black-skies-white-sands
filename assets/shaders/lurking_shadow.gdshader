shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// The shape of something vast moving under the deep sea: a long dark body, tapering to its tail,
// laid just over the water and drawn after it. `fade` is how near it has come (DeepSeaGuard). A
// placeholder for whatever Roberto makes of it.

uniform vec4 shade : source_color = vec4(0.0, 0.0, 0.02, 1.0);
uniform float darkest : hint_range(0.0, 1.0) = 0.8;
instance uniform float fade = 0.0;

void fragment() {
	vec2 spot = UV * 2.0 - 1.0;
	float narrow = 1.8 + spot.x * 0.9;
	float body = 1.0 - smoothstep(0.55, 1.0, length(vec2(spot.x, spot.y * narrow)));
	ALBEDO = shade.rgb;
	ALPHA = body * fade * darkest;
}
