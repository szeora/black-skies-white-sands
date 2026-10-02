shader_type canvas_item;

// A picture in greys: its own colours turned to their brightness, lifted toward a mid grey so a
// dark face never sinks to black, for whatever the interface shows as standing aside (a
// companion left at the tower on the Party page).

uniform float lift : hint_range(0.0, 1.0) = 0.2;

void fragment() {
	vec4 seen = texture(TEXTURE, UV) * COLOR;
	float grey = dot(seen.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(vec3(mix(grey, 0.55, lift)), seen.a);
}
