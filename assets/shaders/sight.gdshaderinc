// The lens round the party that no tree standing between them and the camera may cover: a tree
// (foliage.gdshader, the kinds with a crown) dithers away whatever of it falls inside the cone
// from the eye (`sight_eye`) to the leader's middle, `sight_body.y` over their feet
// (`sight_feet`), as wide there as `sight_body.x` all round — so it reads on screen as a circle
// round them, clear in its inner half and dissolving out to a soft rim — and nearer the eye along
// it than they are by more than `sight_body.w`. It is measured along the line to the eye, not over
// the map, so a crown overhead and layer on layer of leaves are cut through wherever they cover
// them. Nothing lower over their feet than `sight_body.z` is cut. It is for trees alone: the
// ground, rock and anything built are never seen through, and the camera comes in on its arm
// instead of looking through them (WorldCamera). The world keeps it open while the party walks
// (Overworld._open_sight(), `sight_body` all zero otherwise). Needs noise.gdshaderinc.

global uniform vec3 sight_eye;
global uniform vec3 sight_feet;
global uniform vec4 sight_body;

const float SIGHT_CLEAR_SHARE = 0.5;
const float SIGHT_FLOOR_EASE = 0.3;
const float SIGHT_FRONT_EASE = 0.3;
const float SIGHT_LENS = 2.0;
const float SIGHT_GRAIN = 3.0;

// How much a tree at a spot in the world covers the party on screen, from 0 to 1: the circle,
// thinned toward its rim, over the floor and toward the front of the cone; or the leaves right
// at the lens (within `SIGHT_LENS` of the eye, thinning out to twice that), so a camera drawn in
// under a crown is not left looking at them.
float sight_cover(vec3 spot) {
	if (sight_body.x <= 0.0) {
		return 0.0;
	}
	vec3 out_there = spot - sight_eye;
	float covering = 1.0 - smoothstep(SIGHT_LENS, SIGHT_LENS * 2.0, length(out_there));
	vec3 line = sight_feet + vec3(0.0, sight_body.y, 0.0) - sight_eye;
	float span = length(line);
	vec3 ahead = line / max(span, 0.001);
	float along = dot(out_there, ahead);
	float front = span - sight_body.w - along;
	if (span >= 0.5 && along > 0.0 && front > 0.0) {
		float rim = sight_body.x * along / span;
		float aside = length(out_there - ahead * along);
		covering = max(covering, (1.0 - smoothstep(rim * SIGHT_CLEAR_SHARE, rim, aside))
				* smoothstep(0.0, SIGHT_FRONT_EASE, front)
				* smoothstep(sight_feet.y + sight_body.z,
				sight_feet.y + sight_body.z + SIGHT_FLOOR_EASE, spot.y));
	}
	return covering;
}

// Whether a fragment of a tree at a spot in the world is opened for the party. Where it is only
// partly covered it dissolves in clumps of a noise fixed to the tree itself (`SIGHT_GRAIN` to the
// metre), so it thins away the way a crown would, leaves and all, rather than through a screen of
// pixels; wholly covered, nothing of it is left.
bool in_sight_cone(vec3 spot) {
	float covering = sight_cover(spot);
	if (covering <= 0.0) {
		return false;
	}
	vec3 at = spot * SIGHT_GRAIN;
	float grain = noise_slope(at.xz + at.y * 0.61).x * 0.6
			+ noise_slope(at.zy * 1.9 + at.x * 0.37 + 4.1).x * 0.4;
	return covering > 0.98 * smoothstep(0.15, 0.85, grain);
}
