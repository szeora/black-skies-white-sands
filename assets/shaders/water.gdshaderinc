// What both passes of the water share: the ground under it, read from the terrain's heights
// (`Terrain.share_relief()`), the level it rests at, and what tilts its surface: the open sea's
// swell, the ripples the wind raises in gusts, a river's current carrying them downstream, and
// the rings and the foam whoever moves in it leaves (WaterRipples). Needs noise.gdshaderinc and
// wind.gdshaderinc.

group_uniforms relief;
uniform sampler2D heights : filter_linear_mipmap, repeat_disable;
uniform bool relief = false;
uniform ivec2 grid = ivec2(1, 1);
uniform vec2 corner = vec2(0.0);
uniform float pixel = 1.0;
uniform float level = -11.0;
uniform bool sloped = false;
uniform float lift = 0.0;
uniform float gives_way = -10000.0;
uniform vec4 bounds = vec4(0.0);
uniform float open_water = 0.0;

group_uniforms ripples;
uniform float swell_length = 9.0;
uniform float swell_tilt : hint_range(0.0, 1.0) = 0.035;
uniform float wind_length = 0.8;
uniform float wind_tilt : hint_range(0.0, 1.0) = 0.03;
uniform float current_tilt : hint_range(0.0, 1.0) = 0.12;
uniform float ring_tilt : hint_range(0.0, 8.0) = 3.0;
uniform float mirror_calm : hint_range(0.0, 0.5) = 0.03;
uniform float mirror_rough : hint_range(0.0, 0.5) = 0.14;
group_uniforms;

global uniform sampler2D ripple_map;
global uniform vec4 ripple_area;

const float FLOW_CYCLE = 2.0;

// Whether a spot lies beyond the water's round edge: its middle on the map and its two radii are
// the bounds; the sea and a river have no radii and no edge.
bool beyond(vec2 at) {
	return bounds.z > 0.0 && length((at - bounds.xy) / bounds.zw) > 1.0;
}

// The ground's height under a spot, from the terrain's heights; far below where there are none.
float bed(vec2 at) {
	if (!relief) {
		return level - 100.0;
	}
	vec2 uv = ((at - corner) / pixel + 0.5) / vec2(grid);
	return textureLod(heights, uv, 0.0).r;
}

// Where the water rests at a spot before any wave: its level, or on a river the height of the
// sheet itself, which follows the river down to the sea, less the lift it is drawn at.
float rest_at(float sheet) {
	return sloped ? sheet - lift : level;
}

// Whether a river has come down to the water it runs into, and gives way to it there.
bool given_way(float rest) {
	return rest < gives_way;
}

// A direction on the map turned by an angle.
vec2 turned(vec2 way, float angle) {
	return vec2(cos(angle) * way.x - sin(angle) * way.y, sin(angle) * way.x + cos(angle) * way.y);
}

// How the open sea's long, low swell tilts the surface at a spot: three long-crested trains of
// waves from close to the wind's heading, each running at the speed deep water carries a wave
// that long, their crests bent by one slow noise so they never line up into a grid, and each
// fading out where it would be finer than a pixel.
vec2 swell_slope(vec2 at, float footprint) {
	vec2 way = wind_way();
	float bend = noise_slope(at / 28.0 + 3.7).x * 5.0;
	vec2 tilt = vec2(0.0);
	float span = swell_length;
	float turn = 0.22;
	for (int train = 0; train < 3; train++) {
		vec2 along = turned(way, turn);
		float number = TAU / span;
		float speed = sqrt(9.8 / number);
		float fade = 1.0 - smoothstep(span * 0.1, span * 0.3, footprint);
		tilt += along * cos((dot(at, along) - TIME * speed) * number + bend * (1.0 + float(train))
				+ float(train) * 1.7) * fade;
		span *= 0.61;
		turn = -turn * 1.4;
	}
	return tilt * swell_tilt * 0.5;
}

// Simplex noise with its gradient, from -1 to 1: x is the value, yz the slope along x and y. It
// has no grid to show, unlike value noise, so a surface built from it never looks woven.
vec3 simplex_slope(vec2 at) {
	const float SKEW = 0.366025404;
	const float UNSKEW = 0.211324865;
	vec2 cell = floor(at + (at.x + at.y) * SKEW);
	vec2 first = at - cell + (cell.x + cell.y) * UNSKEW;
	float upper = step(first.y, first.x);
	vec2 across = vec2(upper, 1.0 - upper);
	vec2 second = first - across + UNSKEW;
	vec2 third = first - 1.0 + 2.0 * UNSKEW;
	vec2 lean_first = hash22(cell) * 2.0 - 1.0;
	vec2 lean_second = hash22(cell + across) * 2.0 - 1.0;
	vec2 lean_third = hash22(cell + 1.0) * 2.0 - 1.0;
	vec3 falloff = max(0.5 - vec3(dot(first, first), dot(second, second), dot(third, third)),
			0.0);
	vec3 squared = falloff * falloff;
	vec3 fourth = squared * squared;
	vec3 along = vec3(dot(first, lean_first), dot(second, lean_second), dot(third, lean_third));
	vec3 cubed = squared * falloff * along;
	vec2 slope = -8.0 * (cubed.x * first + cubed.y * second + cubed.z * third)
			+ fourth.x * lean_first + fourth.y * lean_second + fourth.z * lean_third;
	return vec3(dot(fourth, along), slope) * 70.0;
}

// How the wind's ripples tilt the surface at a spot: three sizes of short, uneven chop, their
// crests laid across the wind, running downwind at the speed such waves run and changing as they
// go, as tall as the gust over them makes them; `drift` carries them further, with a river's
// current. Where the wind lulls they die away and the water lies like a mirror.
vec2 wind_slope(vec2 at, vec2 drift, float gust, float footprint) {
	vec2 way = wind_way();
	vec2 side = vec2(-way.y, way.x);
	vec2 moved = at - drift;
	vec2 tilt = vec2(0.0);
	float span = wind_length;
	for (int size = 0; size < 3; size++) {
		vec2 carried = moved - way * TIME * 1.25 * sqrt(span)
				+ turned(side, float(size) * 2.1) * TIME * 0.15 * sqrt(span);
		vec3 chop = simplex_slope(vec2(dot(carried, way), dot(carried, side) * 0.55) / span
				+ float(size) * 17.3);
		float fade = 1.0 - smoothstep(span * 0.15, span * 0.5, footprint);
		tilt += (way * chop.y + side * chop.z * 0.55) * fade * 0.5;
		span *= 0.5;
	}
	return tilt * wind_tilt * gust;
}

// Where a spot falls on the ripple simulation that follows the party (WaterRipples), and how far
// inside its edges it lies, as a share of its width: at or below 0 outside it.
vec3 ripple_spot(vec2 at) {
	if (ripple_area.z <= 0.0) {
		return vec3(0.0, 0.0, -1.0);
	}
	vec2 uv = (at - ripple_area.xy) / ripple_area.zw;
	return vec3(uv, min(min(uv.x, uv.y), min(1.0 - uv.x, 1.0 - uv.y)));
}

// The foam the ripple simulation carries at a spot, where the water has been churned by someone
// moving through it or a wave crashing on them: 0 outside it.
float ripple_foam(vec2 at) {
	vec3 spot = ripple_spot(at);
	if (spot.z <= 0.0) {
		return 0.0;
	}
	return textureLod(ripple_map, spot.xy, 0.0).b * smoothstep(0.0, 0.08, spot.z);
}

// How far the rings lift or press the water at a spot, in metres; 0 outside the simulation.
float ring_churn(vec2 at) {
	vec3 spot = ripple_spot(at);
	if (spot.z <= 0.0) {
		return 0.0;
	}
	return abs(textureLod(ripple_map, spot.xy, 0.0).r) * smoothstep(0.0, 0.08, spot.z);
}

// How the rings walkers leave tilt the surface at a spot: the slope of the ripple simulation
// that follows the party (WaterRipples), easing out toward its edges; nothing outside it.
vec2 ring_slope(vec2 at) {
	vec3 spot = ripple_spot(at);
	vec2 uv = spot.xy;
	float inside = spot.z;
	if (inside <= 0.0) {
		return vec2(0.0);
	}
	vec2 texel = 1.0 / vec2(textureSize(ripple_map, 0));
	float east = textureLod(ripple_map, uv + vec2(texel.x, 0.0), 0.0).r;
	float west = textureLod(ripple_map, uv - vec2(texel.x, 0.0), 0.0).r;
	float south = textureLod(ripple_map, uv + vec2(0.0, texel.y), 0.0).r;
	float north = textureLod(ripple_map, uv - vec2(0.0, texel.y), 0.0).r;
	vec2 cell = ripple_area.zw * texel;
	return vec2(east - west, south - north) / (2.0 * cell) * ring_tilt
			* smoothstep(0.0, 0.08, inside);
}

// The surface's facing at a spot, in the world: the open sea's swell, the wind's ripples, the
// rings walkers leave, and `extra` from the caller (the waves at the shore). Along a river's
// current (`flow`, metres a second) the ripples drift downstream in two copies half a cycle
// apart, blended so neither stretches far (Valve's flow maps), and the current keeps the water
// astir even without wind.
vec3 surface_facing(vec2 at, vec2 flow, float gust, float footprint, vec2 extra) {
	vec2 tilt = extra + ring_slope(at);
	if (open_water > 0.0) {
		tilt += swell_slope(at, footprint) * open_water;
	}
	if (dot(flow, flow) > 0.0001) {
		float first = fract(TIME / FLOW_CYCLE);
		float second = fract(TIME / FLOW_CYCLE + 0.5);
		float stir = max(gust, length(flow) * current_tilt / max(wind_tilt, 0.001));
		vec2 early = wind_slope(at, flow * first * FLOW_CYCLE, stir, footprint);
		vec2 late = wind_slope(at + 31.7, flow * second * FLOW_CYCLE, stir, footprint);
		tilt += mix(early, late, abs(first * 2.0 - 1.0));
	} else {
		tilt += wind_slope(at, vec2(0.0), gust, footprint);
	}
	return normalize(vec3(-tilt.x, 1.0, -tilt.y));
}

// The facing the stars are given back from: a little of the swell and the walkers' rings. The
// wind's ripples do not carry a reflected star about; they break it up (mirror_share).
vec3 calm_facing(vec2 at, float footprint) {
	vec2 tilt = ring_slope(at) + swell_slope(at, footprint) * open_water * 0.3;
	return normalize(vec3(-tilt.x, 1.0, -tilt.y));
}

// How much of a clear reflection the wind and a river's current leave, from 1 where the water
// lies still as a mirror to 0 where they have roughened it.
float mirror_share(float gust, vec2 flow) {
	float rough = gust * wind_tilt + length(flow) * current_tilt + open_water * swell_tilt;
	return 1.0 - smoothstep(mirror_calm, mirror_rough, rough);
}

// How the sky is given back from a facing, from 0.04 looking straight down to 1 at a graze.
float water_fresnel(vec3 facing, vec3 view) {
	return 0.04 + 0.96 * pow(1.0 - clamp(dot(facing, view), 0.0, 1.0), 5.0);
}
