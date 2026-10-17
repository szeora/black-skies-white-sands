shader_type spatial;
render_mode cull_disabled, world_vertex_coords, depth_draw_opaque;

// Eight views of the actual tree, blending by azimuth and handing over to its original mesh.
#include "res://assets/shaders/noise.gdshaderinc"
#define DRESSING_STATIC
#include "res://assets/shaders/dressing.gdshaderinc"

uniform sampler2D colour_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D normal_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 centre = vec3(0.0);
uniform float span = 8.0;
uniform float views = 8.0;
uniform float tint_swing = 0.15;
varying vec3 world_spot;
varying float frame;
varying float tone;
varying mat3 normal_basis;

void vertex() {
	normal_basis = transpose(inverse(mat3(MODEL_MATRIX)));
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 middle = (MODEL_MATRIX * vec4(centre, 1.0)).xyz;
	vec3 up = normalize(MODEL_MATRIX[1].xyz);
	vec3 toward = normalize(CAMERA_POSITION_WORLD - middle);
	vec3 right = normalize(cross(up, toward));
	float wide = max(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	VERTEX = middle + right * (UV.x - 0.5) * span * wide
			+ up * (0.5 - UV.y) * span * length(MODEL_MATRIX[1].xyz);
	vec3 local = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - centre;
	frame = mod(atan(local.x, local.z) / TAU * views + views, views);
	if (on_stage(origin, 1.0) || distance(origin.xz, shown_centre) < shown_reach.x - span) {
		VERTEX = middle;
	}
	world_spot = VERTEX;
	tone = INSTANCE_CUSTOM.y;
}

void fragment() {
	float kept = smoothstep(shown_reach.x, shown_reach.y, distance(world_spot.xz, shown_centre));
	if (kept <= 1.0 - dither(FRAGCOORD.xy)) { discard; }
	vec2 dimensions = vec2(textureSize(colour_atlas, 0));
	vec2 uv = clamp(UV, 0.5 / dimensions * vec2(views, 1.0),
			vec2(1.0) - 0.5 / dimensions * vec2(views, 1.0));
	vec2 first = vec2((uv.x + floor(frame)) / views, uv.y);
	vec2 second = vec2((uv.x + mod(floor(frame) + 1.0, views)) / views, uv.y);
	vec4 a = texture(colour_atlas, first);
	vec4 b = texture(colour_atlas, second);
	float mix_view = fract(frame);
	float alpha = mix(a.a, b.a, mix_view);
	if (alpha < 0.5) { discard; }
	ALBEDO = mix(a.rgb * a.a, b.rgb * b.a, mix_view) / max(alpha, 0.001)
			* (1.0 + tone * tint_swing);
	vec3 normal = mix(texture(normal_atlas, first).rgb * a.a,
			texture(normal_atlas, second).rgb * b.a, mix_view) / max(alpha, 0.001);
	normal = normalize(normal * 2.0 - 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(normal_basis * normal, 0.0)).xyz);
	ROUGHNESS = 0.8;
	BACKLIGHT = ALBEDO * 0.3;
}
