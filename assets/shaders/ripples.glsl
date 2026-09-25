#[compute]
#version 450

// The rings and the foam whoever moves in the water leaves: one step of the wave equation over a
// square of the map that follows the party (WaterRipples). Each cell holds the water's height
// there now (red), a step ago (green), and the foam on it (blue). A step reads the cells where the
// square stood before, shifted by as many cells as it has moved since, and writes the next: the
// pull of the four neighbours, a little damping so each ring dies away, and every press (a limb
// moving through the water, a foot plunging in, a wave crashing) pushing the water down. Foam is
// raised by every press and wherever the rings crowd so steeply they would break, spreads a
// little, and bursts away. Beyond the square's edges the water lies still and clear.

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(rgba32f, set = 0, binding = 0) uniform restrict readonly image2D before;
layout(rgba32f, set = 0, binding = 1) uniform restrict writeonly image2D after;
layout(set = 0, binding = 2, std430) restrict readonly buffer Stamps {
	vec4 stamps[];
};

layout(push_constant, std430) uniform Params {
	ivec2 shift;
	float size;
	float pull;
	float keep;
	float count;
	float foam_gain;
	float foam_keep;
} params;

const float BREAK_CURVE = 0.0015;
const float BREAK_FOAM = 12.0;
const float FOAM_SPREAD = 0.08;

// The water's height now, a step ago, and its foam at a cell of the square as it stood, still
// clear water outside.
vec3 height_at(ivec2 cell) {
	int size = int(params.size);
	if (cell.x < 0 || cell.y < 0 || cell.x >= size || cell.y >= size) {
		return vec3(0.0);
	}
	return imageLoad(before, cell).rgb;
}

void main() {
	ivec2 cell = ivec2(gl_GlobalInvocationID.xy);
	if (cell.x >= int(params.size) || cell.y >= int(params.size)) {
		return;
	}
	ivec2 from = cell + params.shift;
	vec3 here = height_at(from);
	vec3 east = height_at(from + ivec2(1, 0));
	vec3 west = height_at(from - ivec2(1, 0));
	vec3 south = height_at(from + ivec2(0, 1));
	vec3 north = height_at(from - ivec2(0, 1));
	float around = east.r + west.r + south.r + north.r;
	float curve = around - 4.0 * here.r;
	float next = (2.0 * here.r - here.g + params.pull * curve) * params.keep;
	float foam = mix(here.b, (east.b + west.b + south.b + north.b) * 0.25, FOAM_SPREAD);
	foam += max(abs(curve) - BREAK_CURVE, 0.0) * BREAK_FOAM;
	vec2 spot = vec2(cell) + 0.5;
	for (int index = 0; index < int(params.count); index++) {
		vec4 stamp = stamps[index];
		float gap = distance(spot, stamp.xy);
		if (gap < stamp.z) {
			float fall = 1.0 - gap / stamp.z;
			next -= stamp.w * fall * fall;
			foam += abs(stamp.w) * params.foam_gain * fall;
		}
	}
	imageStore(after, cell, vec4(next, here.r, clamp(foam * params.foam_keep, 0.0, 1.5), 0.0));
}
