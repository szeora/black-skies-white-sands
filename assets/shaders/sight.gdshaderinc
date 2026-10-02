// The circle round the party that nothing standing between them and the camera may cover: every
// piece of dressing and the ground itself (dressing.gdshaderinc, sand.gdshader) dither away
// whatever of them falls inside the cone from the eye (`sight_eye`) to the leader's middle,
// `sight_body.y` over their feet (`sight_feet`), as wide there as `sight_body.x` all round — so
// it reads on screen as a circle round them, clear in its inner half and dithering out to a soft
// rim — and nearer the eye along it than they are by more than `sight_body.w`. It is measured
// along the line to the eye, not over the map, so a crown overhead, layer on layer of leaves, a
// boulder, a cliff or a slope in front is cut through wherever it covers them, whether anything
// solid stands there or not. Nothing lower over their feet than `sight_body.z` is cut, so the
// ground they stand on and the roots and stones lying on it stay; a bush beside them, no nearer
// the camera than they are, stays too. The world keeps it open while the party walks
// (Overworld._open_sight(), `sight_body` all zero otherwise). Needs noise.gdshaderinc.

global uniform vec3 sight_eye;
global uniform vec3 sight_feet;
global uniform vec4 sight_body;

const float SIGHT_CLEAR_SHARE = 0.5;
const float SIGHT_FLOOR_EASE = 0.3;
const float SIGHT_FRONT_EASE = 0.3;

// Whether a fragment at a spot in the world covers the party on screen, dithered toward the rim of
// the circle, over the floor and toward the front of the cone, so the cut never shows a hard edge.
bool in_sight_cone(vec3 spot, vec2 fragment) {
	if (sight_body.x <= 0.0) {
		return false;
	}
	vec3 line = sight_feet + vec3(0.0, sight_body.y, 0.0) - sight_eye;
	float span = length(line);
	if (span < 0.5) {
		return false;
	}
	vec3 ahead = line / span;
	vec3 out_there = spot - sight_eye;
	float along = dot(out_there, ahead);
	float front = span - sight_body.w - along;
	if (along <= 0.0 || front <= 0.0) {
		return false;
	}
	float rim = sight_body.x * along / span;
	float aside = length(out_there - ahead * along);
	float covering = (1.0 - smoothstep(rim * SIGHT_CLEAR_SHARE, rim, aside))
			* smoothstep(0.0, SIGHT_FRONT_EASE, front)
			* smoothstep(sight_feet.y + sight_body.z,
			sight_feet.y + sight_body.z + SIGHT_FLOOR_EASE, spot.y);
	return covering > bayer4(fragment);
}
