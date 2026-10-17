// Shared terrain sampling and CDLOD morphing for the ground and its grass canopy.
uniform sampler2D heights : filter_linear_mipmap, repeat_disable;
uniform bool relief = false;
uniform ivec2 grid = ivec2(1, 1);
uniform vec2 corner = vec2(0.0);
uniform float pixel = 1.0;
uniform vec3 lod_eye = vec3(0.0);

vec2 map_uv(vec2 at) {
	return ((at - corner) / pixel + 0.5) / vec2(grid);
}

float height_at(vec2 at, float lod) {
	return textureLod(heights, map_uv(at), lod).r;
}

vec3 facing_at(vec2 at, float footprint) {
	float lod = clamp(log2(max(footprint, 0.0001) / pixel), 0.0, 8.0);
	float reach = pixel * exp2(lod);
	float west = height_at(at - vec2(reach, 0.0), lod);
	float east = height_at(at + vec2(reach, 0.0), lod);
	float north = height_at(at - vec2(0.0, reach), lod);
	float south = height_at(at + vec2(0.0, reach), lod);
	return normalize(vec3(west - east, 2.0 * reach, north - south));
}

void terrain_vertex(inout vec3 position, inout vec3 facing, vec4 patch) {
	facing = vec3(0.0, 1.0, 0.0);
	if (relief) {
		float cell = patch.x;
		float base = position.y;
		vec2 at = round(position.xz / cell) * cell;
		float near = base + height_at(at, patch.w);
		float gap = distance(vec3(at.x, near, at.y), lod_eye);
		float morph = clamp((gap - patch.y)
				/ max(patch.z - patch.y, 0.001), 0.0, 1.0);
		at -= mod(round(at / cell), 2.0) * cell * morph;
		position = vec3(at.x, base + height_at(at, patch.w + morph), at.y);
		facing = facing_at(at, cell);
	}
}
