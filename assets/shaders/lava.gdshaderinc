// The volcano's lava and the black ground round it, from the lava map the placeholder world paints
// (world/terrain/lava.png), which the LavaField hands over as `lava_map` over `lava_area` (its
// corner on the map and its size in metres): red how much of a texel is lava, green how much of
// its glow reaches the ground there, blue how volcanic the ground is, alpha how hot the lava runs.
//
// The lava is drawn after what real lava does (80.lv, "Making Lava for Games"; Clark, "Volcanoes
// and the Color of Lava"): a skin of dark, glassy basalt crust broken into plates, the molten rock
// showing red through the cracks between them, the cracks wider and the colour hotter where it
// runs hotter, and here and there the crust torn open over molten rock, orange rather than yellow,
// since yellow-white is only a camera's saturation. The plates ride the flow: downhill, faster
// where it is steeper and in the middle of a flow, slower toward its banks where the crust is
// thicker; a lake's crust barely stirs. The flow is drawn as two copies of the crust carried along
// and swapped in turn (the flow-map method), each phase offset by a slow noise so the swaps never
// pulse together. Its light is its own emission, above 1 so the bloom takes it, and its glow on
// the ground round it is the map's green, a light the ground gives off in the lava's colour.
// Needs noise.gdshaderinc.

global uniform sampler2D lava_map;
global uniform vec4 lava_area;

const float LAVA_PLATE = 1.6;
const float LAVA_CYCLE = 7.0;
const float LAVA_HOT = 4.0;
const float LAVA_CRACKS = 2.4;
const float LAVA_GLOW = 2.2;

// The lava map at a spot of the map at a mip, or nothing off it.
vec4 lava_laid(vec2 at, float lod) {
	if (lava_area.z <= 0.0) {
		return vec4(0.0);
	}
	vec2 uv = (at - lava_area.xy) / lava_area.zw;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return vec4(0.0);
	}
	return textureLod(lava_map, uv, lod);
}

// The colour molten rock glows at a heat from 0 to 1, after a blackbody: a dull red, a bright
// red, an orange, a yellowish orange at its hottest.
vec3 lava_colour(float heat) {
	vec3 colour = mix(vec3(0.3, 0.015, 0.0), vec3(1.0, 0.1, 0.0), smoothstep(0.0, 0.4, heat));
	colour = mix(colour, vec3(1.0, 0.34, 0.03), smoothstep(0.35, 0.75, heat));
	return mix(colour, vec3(1.0, 0.62, 0.2), smoothstep(0.78, 1.0, heat));
}

// The crust's plates round a spot, in plates: x how far the spot lies from the crack between its
// plate and the next, yz which way its plate's middle lies from it, w a number for the plate.
vec4 lava_plates(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	vec2 nearest = vec2(0.0);
	vec2 nearest_cell = vec2(0.0);
	float first = 8.0;
	for (int row = -1; row <= 1; row++) {
		for (int column = -1; column <= 1; column++) {
			vec2 step_to = vec2(float(column), float(row));
			vec2 to = step_to + hash22(cell + step_to) * 0.85 - part;
			float gap = dot(to, to);
			if (gap < first) {
				first = gap;
				nearest = to;
				nearest_cell = step_to;
			}
		}
	}
	float edge = 8.0;
	for (int row = -2; row <= 2; row++) {
		for (int column = -2; column <= 2; column++) {
			vec2 step_to = nearest_cell + vec2(float(column), float(row));
			vec2 to = step_to + hash22(cell + step_to) * 0.85 - part;
			vec2 apart = to - nearest;
			if (dot(apart, apart) > 0.00001) {
				edge = min(edge, dot(0.5 * (nearest + to), normalize(apart)));
			}
		}
	}
	return vec4(edge, nearest, hash21(cell + nearest_cell + 0.5));
}

// The lava's surface at a spot: x how molten it shows (0 crust, 1 a crack or a torn patch, the
// crust beside a crack faintly lit from under it), yz the tilt of its plates, w how hot it shows
// there; carried along `flow` (metres a second) and faded to the plates' average where a pixel
// (`footprint`) is too coarse to show them. Big plates are split by finer, dimmer cracks, and a
// crack's width wanders along it, so the crust never reads as a honeycomb.
vec4 lava_surface(vec2 at, vec2 flow, float heat, float footprint) {
	float offset = noise_slope(at * 0.04 + 3.1).x;
	vec4 surface = vec4(0.0);
	float detail = 1.0 - smoothstep(LAVA_PLATE * 0.06, LAVA_PLATE * 0.4, footprint);
	float fine_detail = 1.0 - smoothstep(LAVA_PLATE * 0.02, LAVA_PLATE * 0.12, footprint);
	float width = mix(0.012, 0.05, heat);
	for (int phase_index = 0; phase_index < 2; phase_index++) {
		float phase = fract(TIME / LAVA_CYCLE + offset + float(phase_index) * 0.5);
		float weight = 1.0 - abs(phase * 2.0 - 1.0);
		vec2 carried = at - flow * phase * LAVA_CYCLE + float(phase_index) * vec2(37.0, 11.0);
		vec4 plates = lava_plates(carried / LAVA_PLATE);
		float wander = 0.4 + 1.2 * noise_slope(carried * 0.9 + 4.2).x;
		float wide = width * wander;
		float crack = 1.0 - smoothstep(wide * 0.4, wide + footprint / LAVA_PLATE, plates.x);
		float under = exp(-plates.x / (wide * 3.0 + 0.001)) * 0.15 * heat;
		float fine = 0.0;
		if (fine_detail > 0.0) {
			vec4 chips = lava_plates(carried / (LAVA_PLATE * 0.35) + 9.3);
			fine = (1.0 - smoothstep(wide * 0.3, wide * 0.8 + footprint / LAVA_PLATE * 2.9,
					chips.x)) * 0.45 * fine_detail
					* smoothstep(0.45, 0.65, noise_slope(carried * 0.5 + 1.7).x);
		}
		float torn = smoothstep(0.66, 0.78, fbm(carried * 0.1) + (heat - 0.9) * 0.5
				+ (plates.w - 0.5) * 0.15);
		float molten = max(max(crack, torn), max(fine, under));
		vec2 tilt = -normalize(plates.yz + 0.0001) * (1.0 - smoothstep(0.0, 0.3, plates.x))
				* 0.6 * (1.0 - molten);
		surface += vec4(molten, tilt, heat * (0.75 + 0.25 * plates.w)) * weight;
	}
	float average = mix(0.04, 0.12, heat);
	surface.x = mix(average, surface.x, detail);
	surface.yz *= detail;
	return surface;
}

// How the ground of the volcano looks: black ash on its open ground and dark basalt on its rock
// (`rocky`), never quite flat in colour.
vec3 volcanic_ground(vec2 at, float rocky) {
	float swing = noise_slope(at * 0.15 + 7.7).x * 0.6 + noise_slope(at * 0.9 + 1.9).x * 0.4;
	vec3 ash = mix(vec3(0.035, 0.033, 0.034), vec3(0.075, 0.068, 0.066), swing);
	vec3 basalt = mix(vec3(0.025, 0.023, 0.026), vec3(0.06, 0.055, 0.058), swing);
	return mix(ash, basalt, rocky);
}
