// The party's silhouette as the camera sees it, which nothing standing between the two may hide:
// every piece of dressing and the ground itself (dressing.gdshaderinc, sand.gdshader) dither away
// whatever of them falls inside the pyramid from the eye (`sight_eye`) to the leader's body — as
// wide as `sight_body.x` to each side of them, from `sight_body.y` over their feet (`sight_feet`),
// the knees, to `sight_body.z`, the top of the head — and nearer the eye than they are by more
// than `sight_body.w`. A bush beside the party, or one only as high as their shins, is outside it
// and stays; a branch, a crown, a boulder or a cliff that covers them on screen is cut through,
// whether anything solid stands there or not. The world keeps it open while the party walks
// (Overworld._open_sight(), `sight_body` all zero otherwise). Needs noise.gdshaderinc.

global uniform vec3 sight_eye;
global uniform vec3 sight_feet;
global uniform vec4 sight_body;

// Whether a fragment at a spot in the world covers the party on screen, dithered at the edges of
// their silhouette so the cut never shows a hard rim.
bool in_sight_frustum(vec3 spot, vec2 fragment) {
	if (sight_body.x <= 0.0) {
		return false;
	}
	vec2 level = sight_feet.xz - sight_eye.xz;
	float span = length(level);
	if (span < 0.5) {
		return false;
	}
	vec2 ahead = level / span;
	vec2 out_there = spot.xz - sight_eye.xz;
	float along = dot(out_there, ahead);
	if (along <= 0.0 || along > span - sight_body.w) {
		return false;
	}
	float share = along / span;
	float aside = abs(out_there.x * ahead.y - out_there.y * ahead.x);
	float wide = sight_body.x * share;
	float knees = mix(sight_eye.y, sight_feet.y + sight_body.y, share);
	float head = mix(sight_eye.y, sight_feet.y + sight_body.z, share);
	float covering = (1.0 - smoothstep(wide * 0.7, wide, aside))
			* smoothstep(knees, knees + 0.2, spot.y) * (1.0 - smoothstep(head, head + 0.3, spot.y));
	return covering > bayer4(fragment);
}
