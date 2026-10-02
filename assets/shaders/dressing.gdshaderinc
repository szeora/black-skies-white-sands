// What every piece of dressing strewn over the land shares (the trees, plants and stones of the
// Scatter, and the rock of the Outcrops), from global uniforms the world sets (project.godot,
// [shader_globals]):
//
// - the circle round the party (sight.gdshaderinc): whatever covers a circle round the leader on
//   screen, between the camera and them, is dithered away, so a canopy overhead, a branch or a
//   crag never hides them;
// - the near cut: a tree's crown standing between the camera and the party, nearer the eye than
//   they are and higher than a trunk, is mostly dithered away, as top-down games thin the trees
//   between the camera and the player, so the forest floor round the party stays in view and only
//   the trunks and a hint of the crowns mark what stands there;
// - the stage: while a fight stands (`stage_area`: its middle on the map, its turn, and 1 while it
//   stands; `stage_half`: its half size), whatever stands on it folds away, so no tree grows
//   through a lineup;
// - the land: the terrain's heights and ground map (`land_heights`, `land_map`, over `land_area`:
//   its corner on the map and its size in metres), so dressing can read the ground it stands on;
// - how far it is drawn: a kind the Scatter streams is drawn in full out to `shown_reach.x` from
//   the point on the map it is laid round (`shown_centre`, the leader) and dithered away by
//   `shown_reach.y`, so no cell ever appears whole at the edge of what is drawn, and a cell laid
//   late fades in as its `shown_share` (per instance) rises to 1. The same in a shadow pass as on
//   screen, since neither reads the camera. Both stay off for anything the Scatter does not set
//   them on.
// Needs noise.gdshaderinc.

#include "res://assets/shaders/sight.gdshaderinc"

global uniform sampler2D land_heights;
global uniform sampler2D land_map;
global uniform vec4 land_area;
global uniform vec3 sight_subject;
global uniform float sight_open;
global uniform vec4 stage_area;
global uniform vec2 stage_half;
global uniform vec2 shown_centre;

uniform vec2 shown_reach = vec2(0.0);
instance uniform float shown_share = 1.0;

// Whether a fragment of dressing at a spot is dithered away: past its kind's reach of the point
// it is drawn round, or not yet faded in.
bool faded_out(vec3 spot, vec2 fragment) {
	float kept = shown_share;
	if (shown_reach.y > 0.0) {
		kept *= 1.0 - smoothstep(shown_reach.x, shown_reach.y, distance(spot.xz, shown_centre));
	}
	return kept < 1.0 && kept <= bayer4(fragment);
}

// Whether something whose origin stands at a spot of the map is on the stage of a fight standing
// now, a margin wider all round.
bool on_stage(vec3 origin, float margin) {
	if (stage_area.w < 0.5) {
		return false;
	}
	vec2 off = origin.xz - stage_area.xy;
	float turn = stage_area.z;
	vec2 local = vec2(cos(turn) * off.x - sin(turn) * off.y, sin(turn) * off.x + cos(turn) * off.y);
	return abs(local.x) < stage_half.x + margin && abs(local.y) < stage_half.y + margin;
}

// Whether a fragment of a tree's crown at a spot in the world falls in the near cut: nearer the
// eye than the party by more than `margin` along the view, higher over their feet than `crown`,
// and then dithered away to `share` of it.
bool in_near_cut(vec3 spot, vec2 fragment, float margin, float crown, float share) {
	if (sight_open <= 0.0) {
		return false;
	}
	vec3 line = sight_subject - sight_eye;
	float span = length(line);
	float along = dot(spot - sight_eye, line / max(span, 0.001));
	float nearer = smoothstep(0.0, 3.0, span - margin - along);
	float lifted = smoothstep(0.0, 1.0, spot.y - (sight_subject.y - 1.2) - crown);
	return nearer * lifted * share * sight_open > bayer4(fragment);
}

// The height of the ground under a spot of the map, or far below where there is no land.
float land_height(vec2 at) {
	if (land_area.z <= 0.0) {
		return -1000.0;
	}
	return textureLod(land_heights, (at - land_area.xy) / land_area.zw, 0.0).r;
}

// The ground map under a spot of the map (rock, damp, life, region), or the desert's bare sand
// where there is no land.
vec4 land_laid(vec2 at) {
	if (land_area.z <= 0.0) {
		return vec4(0.0, 0.0, 0.0, 1.0);
	}
	return textureLod(land_map, (at - land_area.xy) / land_area.zw, 1.0);
}
