#[compute]
#version 450

// The marks feet leave in the sand: one step over a square of the map that follows the party
// (SandMarks). Each cell holds how far the sand is pressed down there (below zero) or heaped up
// (above), and how wet the prints and drips of wet bodies left it. A step reads the square where
// it stood before, shifted by as many cells as it has moved since, lets every mark fill back in
// and dry a little, and presses each new print: an oval dent the shape of a foot, with the sand it
// pushed aside heaped in a low rim round it, wet inside as the foot was. Prints that overlap merge
// into one hollow: where they meet the deeper dent wins, and a rim is heaped only where the sand
// is not already pressed, never inside another print. Beyond the square's edges the sand lies
// smooth and dry.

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
	float dry;
	float count;
	float spare_b;
	float spare_c;
} params;

const float RIM_REACH = 1.5;

void main() {
	ivec2 cell = ivec2(gl_GlobalInvocationID.xy);
	int size = int(params.size);
	if (cell.x >= size || cell.y >= size) {
		return;
	}
	ivec2 from = cell + params.shift;
	float height = 0.0;
	float wet = 0.0;
	if (from.x >= 0 && from.y >= 0 && from.x < size && from.y < size) {
		vec2 was = imageLoad(before, from).rg;
		height = was.r * params.keep;
		wet = was.g * params.dry;
	}
	vec2 spot = vec2(cell) + 0.5;
	for (int index = 0; index < int(params.count); index++) {
		vec4 place = stamps[index * 3];
		vec4 shape = stamps[index * 3 + 1];
		vec4 soak = stamps[index * 3 + 2];
		vec2 off = spot - place.xy;
		vec2 local = vec2(dot(off, place.zw), dot(off, vec2(-place.w, place.z))) / shape.xy;
		float reach = length(local);
		if (reach < 1.0) {
			height = min(height, -shape.z * (1.0 - reach * reach));
			wet = max(wet, soak.x * (1.0 - reach * reach * reach));
		} else if (reach < RIM_REACH && height >= 0.0) {
			height = max(height, shape.w * sin((reach - 1.0) / (RIM_REACH - 1.0) * 3.14159));
		}
	}
	imageStore(after, cell, vec4(height, wet, 0.0, 0.0));
}
