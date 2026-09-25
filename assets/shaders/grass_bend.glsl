#[compute]
#version 450

// Where grass has been pushed aside: one step over a square of the map that follows the party
// (GrassBend). Each cell holds which way and how far the grass there leans away from whatever
// passed through it (red and green, along x and z, at most 1). A step reads the square where it
// stood before, shifted by as many cells as it has moved since, lets every lean spring back a
// little, and pushes the grass round every stamp (a foot, a knee, the hips) straight away from it.
// Beyond the square's edges the grass stands straight.

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(rg32f, set = 0, binding = 0) uniform restrict readonly image2D before;
layout(rg32f, set = 0, binding = 1) uniform restrict writeonly image2D after;
layout(set = 0, binding = 2, std430) restrict readonly buffer Stamps {
	vec4 stamps[];
};

layout(push_constant, std430) uniform Params {
	ivec2 shift;
	float size;
	float keep;
	float spare_a;
	float count;
	float spare_b;
	float spare_c;
} params;

void main() {
	ivec2 cell = ivec2(gl_GlobalInvocationID.xy);
	int size = int(params.size);
	if (cell.x >= size || cell.y >= size) {
		return;
	}
	ivec2 from = cell + params.shift;
	vec2 lean = vec2(0.0);
	if (from.x >= 0 && from.y >= 0 && from.x < size && from.y < size) {
		lean = imageLoad(before, from).rg * params.keep;
	}
	vec2 spot = vec2(cell) + 0.5;
	for (int index = 0; index < int(params.count); index++) {
		vec4 stamp = stamps[index];
		vec2 off = spot - stamp.xy;
		float gap = length(off);
		if (gap < stamp.z && gap > 0.001) {
			float fall = 1.0 - gap / stamp.z;
			lean += off / gap * fall * stamp.w;
		}
	}
	float most = length(lean);
	if (most > 1.0) {
		lean /= most;
	}
	imageStore(after, cell, vec4(lean, 0.0, 0.0));
}
