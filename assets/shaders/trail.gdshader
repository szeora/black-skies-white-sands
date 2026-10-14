shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled, shadows_disabled;

// A Trail3D's ribbon (Godot 4.8), turned about its own length to face the eye, in its own colour
// and bright enough to bloom: the trail hands its colour over in COLOR, which it holds to 1, and
// `glow` raises it past that. It is laid over what is behind it, not added to it, so it shows on
// the white sand as well as on the night. The engine's own trail shaders are the same less the
// glow; the turning is theirs (CUSTOM0 carries the trail's way along xyz, the half width in w).

uniform float glow = 1.0;

void vertex() {
	if (dot(CUSTOM0.xyz, CUSTOM0.xyz) > 0.0) {
		vec3 toward = VERTEX - (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		vec3 along = CUSTOM0.xyz;
		vec3 across = normalize(cross(toward, along));
		vec3 facing = normalize(cross(along, across));
		VERTEX += CUSTOM0.w * across;
		NORMAL = facing;
		TANGENT = normalize(cross(across, facing));
		BINORMAL = across;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb * glow;
	ALPHA = COLOR.a;
}
