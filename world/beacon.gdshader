shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_mix, cull_disabled, depth_draw_never,
		shadows_disabled, fog_disabled;

// A beam of light standing on a pin the player set on the map, after Elden Ring's beacons: an
// upright quad turned about its own axis to face the camera, brightest down its middle and at its
// foot, fading out across and up, never fogged, and widened with distance so it still reads from
// across the map. It is mixed over what is behind it rather than added, so it shows blue on the
// white sand as well as on the night sky.

uniform vec4 tint: source_color = vec4(0.5, 0.78, 1.0, 1.0);
uniform float strength = 1.0;
uniform float width = 2.0;
uniform float widen = 0.004;
uniform float core = 3.0;
uniform float fade = 1.5;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 to_camera = CAMERA_POSITION_WORLD - foot;
	vec3 side = normalize(vec3(to_camera.z, 0.0, -to_camera.x) + vec3(0.0001, 0.0, 0.0));
	float wide = width * max(1.0, length(to_camera.xz) * widen);
	VERTEX = vec3(foot.x, VERTEX.y, foot.z) + side * (UV.x - 0.5) * wide;
}

void fragment() {
	float across = 1.0 - abs(UV.x - 0.5) * 2.0;
	ALBEDO = tint.rgb * strength;
	ALPHA = pow(across, core) * pow(UV.y, fade) * tint.a;
}
