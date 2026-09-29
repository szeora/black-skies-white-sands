shader_type spatial;
render_mode unshaded, cull_disabled;

// The stand-in a tree casts its shadow with (Scatter): a blob of its crown on a post of its trunk,
// drawn only into the moon's shadow maps. A tree's own cut-out leaves drawn into every shadow
// cascade cost more than all the rest of a forest; this blob is cut instead by a noise laid in the
// world (`gaps` of it open, in holes about `gap_size` across), so the moonlight still falls
// through a crown in dapples, and only its two faces are ever drawn. It folds away off a fight's
// stage and fades in with the tree it stands for (dressing.gdshaderinc).

#include "res://assets/shaders/noise.gdshaderinc"
#include "res://assets/shaders/dressing.gdshaderinc"

uniform float gaps : hint_range(0.0, 1.0) = 0.53;
uniform float gap_size = 1.1;

varying vec3 world_spot;

void vertex() {
	if (on_stage(MODEL_MATRIX[3].xyz, 1.0)) {
		VERTEX = vec3(0.0);
	}
	world_spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (faded_out(world_spot, FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = vec3(0.0);
	vec3 at = world_spot / gap_size;
	float leaves = noise_slope(at.xz + at.y * 0.61).x * 0.6
			+ noise_slope(at.zy * 1.9 + at.x * 0.37 + 4.1).x * 0.4;
	ALPHA = step(gaps, leaves);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
