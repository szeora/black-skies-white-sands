shader_type spatial;
render_mode cull_back, depth_draw_opaque, world_vertex_coords;

// A tree of the Scatter as it is seen from afar (DistantTrees): a solid stand-in, a blob of its
// crown (white in the vertex colour) on a post of its trunk (black), the crown in its kind's leaf
// colour swung by the instance's own tone as its near self's is (foliage.gdshader) and darkened
// by the shade its near self's leaves have on average (`shading`), the post in its bark's. It is
// drawn only where its near self has faded away round the leader: it dithers in over the band
// the near one dithers out over (`shown_reach` about `shown_centre`, dressing.gdshaderinc), on the
// other half of the same pattern, so the two never show together, and inside that band it folds
// to nothing, as it does on a fight's stage. Every value is a placeholder, set per kind by the
// Scatter.

#include "res://assets/shaders/noise.gdshaderinc"
#define DRESSING_STATIC
#include "res://assets/shaders/dressing.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.16, 0.24, 0.12, 1.0);
uniform vec4 bark_tint : source_color = vec4(1.0);
uniform float tint_swing : hint_range(0.0, 1.0) = 0.15;
uniform float shading : hint_range(0.0, 1.0) = 0.8;
uniform float bark_shading : hint_range(0.0, 1.0) = 0.35;
uniform float backlight : hint_range(0.0, 1.0) = 0.3;
uniform float leaf_roughness : hint_range(0.0, 1.0) = 0.75;
uniform float bark_roughness : hint_range(0.0, 1.0) = 0.9;
uniform float fold_margin = 8.0;

varying vec3 world_spot;
varying float tone;
varying float leafy;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	if (on_stage(origin, 1.0)
			|| distance(origin.xz, shown_centre) < shown_reach.x - fold_margin) {
		VERTEX = origin;
	}
	world_spot = VERTEX;
	tone = INSTANCE_CUSTOM.y;
	leafy = COLOR.r;
}

void fragment() {
	float kept = smoothstep(shown_reach.x, shown_reach.y, distance(world_spot.xz, shown_centre));
	if (kept < 1.0 && kept <= 1.0 - dither(FRAGCOORD.xy)) {
		discard;
	}
	vec3 leaves = tint.rgb * (1.0 + tone * tint_swing) * shading;
	vec3 bark = bark_tint.rgb * bark_shading;
	ALBEDO = mix(bark, leaves, leafy);
	ROUGHNESS = mix(bark_roughness, leaf_roughness, leafy);
	BACKLIGHT = leaves * backlight * leafy;
}
