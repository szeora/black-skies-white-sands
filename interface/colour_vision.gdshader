shader_type canvas_item;

// Daltonisation over the whole screen, for players with a colour vision deficiency: what a kind
// of deficiency cannot tell apart (the error between the colour and its simulation through that
// deficiency, Fidaner, Alsam and Jeffs) is shifted into channels it can, at a strength. Kind 1 is
// protanopia, 2 deuteranopia, 3 tritanopia; 0 leaves the screen alone.

uniform sampler2D screen: hint_screen_texture, filter_linear_mipmap;
uniform int kind = 0;
uniform float strength: hint_range(0.0, 1.0) = 1.0;

vec3 to_lms(vec3 c) {
	return vec3(
		17.8824 * c.r + 43.5161 * c.g + 4.11935 * c.b,
		3.45565 * c.r + 27.1554 * c.g + 3.86714 * c.b,
		0.0299566 * c.r + 0.184309 * c.g + 1.46709 * c.b);
}

vec3 to_rgb(vec3 v) {
	return vec3(
		0.0809444479 * v.x - 0.130504409 * v.y + 0.116721066 * v.z,
		-0.0102485335 * v.x + 0.0540193266 * v.y - 0.113614708 * v.z,
		-0.000365296938 * v.x - 0.00412161469 * v.y + 0.693511405 * v.z);
}

vec3 simulated(vec3 c) {
	vec3 lms = to_lms(c);
	if (kind == 1) {
		lms.x = 2.02344 * lms.y - 2.52581 * lms.z;
	} else if (kind == 2) {
		lms.y = 0.494207 * lms.x + 1.24827 * lms.z;
	} else if (kind == 3) {
		lms.z = -0.395913 * lms.x + 0.801109 * lms.y;
	}
	return to_rgb(lms);
}

void fragment() {
	vec3 seen = textureLod(screen, SCREEN_UV, 0.0).rgb;
	vec3 lost = seen - simulated(seen);
	vec3 shifted = vec3(0.0, 0.7 * lost.r + lost.g, 0.7 * lost.r + lost.b);
	COLOR = vec4(clamp(seen + shifted * strength, 0.0, 1.0), 1.0);
}
