// The sand of the title's set (TitleStage): white, matte, lit as any ground is, with the far
// dunes painted into it. Near the eye the dunes are the ground's own shape; far from it they
// would be a few pixels each, so the ground lies flat there and the dunes are drawn on it as
// what is left of them at that distance: a soft fold of the sky's shade behind each brink, one
// behind the other up to the horizon and fainter as they go (Roberto, October 2026: the dunes
// are not to stop at the title's words, only to fade). A fold is a tone and never a line: it
// rises over `rise` of a dune's width behind its brink and falls away over `fall` of it, and
// a painted dune with a crisp edge, tried first, read as ruled paper.
//
// The set hands every point of the ground its place among the dunes (`UV.x`: how many dunes
// lie between it and the eye, counted by the same reckoning that shapes the near ones, so the
// painted brinks carry on from the raised ones) and how much of a painted dune shows there
// (`UV.y`: none where the dunes are raised, the most where they have just sunk into the flat,
// none again at the horizon).
//
// A fold takes the key light away, as a dune's back turned from it does, and so falls into the
// shade the raised dunes fall into; nothing here names a colour. It is done in the lighting and
// not by leaning the ground's normal, because the far sand stands well over white under that
// light (the engine's diffuse model, Burley's, brightens a matte ground seen and lit at a low
// angle from the same side) and by more to one side of the view than to the other: a normal
// leant a little there changes nothing that is seen, and leant a little more draws a hard dark
// line. So `light()` works out what the engine would (the same model, term for term), takes
// what shows as white for the fold to start from (`exposure` and the sky's own light, `ambient`,
// handed over by the set), and goes `depth` of the way from there to a back's shade, evenly.
//
// The wind blows across it (Roberto, October 2026: subtle wind across the sand, restrained):
// spindrift, faint wisps of blown sand streaming downwind across the dunes, thickest just past
// each brink where the wind lifts the sand off the crest and in passing gusts, and fading with
// distance, so only the near dunes show it. It moves on the sky's clock (`sky_clock`, which
// stands still while motion is reduced), slowly, never on TIME. A wisp draws the key light toward
// half of what shows as white: paler over a dune's shaded back, a breath darker over its lit face
// (whose light is first held to white, which looks the same, since anything over white would
// swallow the wisp; the sky's light alone fills two thirds of white, so half the key's share is a
// few levels on the screen).

shader_type spatial;

global uniform float sky_clock;

uniform vec3 sand : source_color = vec3(0.98, 0.97, 0.945);
uniform vec3 ambient = vec3(0.47, 0.45, 0.56);
uniform float exposure = 1.15;
uniform float brink = 0.78;
uniform float rise = 0.2;
uniform float fall = 0.4;
uniform float depth = 0.4;
uniform float shade_lit = 0.05;
uniform vec2 wind = vec2(0.97, 0.24);
uniform float wind_speed = 3.0;
uniform float drift_strength = 0.8;
uniform float drift_reach = 420.0;

varying float folded;
varying float drift;
varying vec3 world_at;

// A point's random slope, without a sine.
vec2 sand_slope(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.xx + p.yz) * p.zy) * 2.0 - 1.0;
}

// Gradient noise in two dimensions, about -0.7 to 0.7.
float sand_noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	vec2 ease = part * part * part * (part * (part * 6.0 - 15.0) + 10.0);
	return mix(mix(dot(sand_slope(cell), part), dot(sand_slope(cell + vec2(1.0, 0.0)),
			part - vec2(1.0, 0.0)), ease.x), mix(dot(sand_slope(cell + vec2(0.0, 1.0)),
			part - vec2(0.0, 1.0)), dot(sand_slope(cell + vec2(1.0)), part - vec2(1.0)),
			ease.x), ease.y);
}

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = sand;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float beyond = fract(brink - UV.x);
	float fold = smoothstep(0.0, rise, beyond) * (1.0 - smoothstep(rise, rise + fall, beyond));
	folded = clamp(fold * UV.y * depth, 0.0, 1.0);
	vec2 flat_at = world_at.xz;
	vec2 way = normalize(wind);
	float along = dot(flat_at, way) - sky_clock * wind_speed;
	float across = dot(flat_at, vec2(-way.y, way.x));
	float wisps = sand_noise(vec2(along / 16.0, across / 2.2) + vec2(0.0, sky_clock * 0.04))
			+ 0.5 * sand_noise(vec2(along / 7.0, across / 1.1) + vec2(13.0, 7.0));
	float gust = smoothstep(-0.3, 0.15, sand_noise((flat_at - way * sky_clock * wind_speed
			* 0.6) / 140.0 + vec2(5.0, 1.0)));
	float crest = 0.45 + 0.55 * exp(-fract(brink - UV.x) * 7.0);
	float near = 1.0 - smoothstep(drift_reach * 0.25, drift_reach, length(world_at.xz));
	drift = smoothstep(0.0, 0.35, wisps) * gust * crest * near * drift_strength;
}

void light() {
	float lit = max(dot(NORMAL, LIGHT), 0.0);
	float seen = max(dot(NORMAL, VIEW), 0.0001);
	float along = clamp(dot(LIGHT, normalize(VIEW + LIGHT)), 0.0, 1.0);
	float grazing = 2.0 * along * along * ROUGHNESS - 0.5;
	float matte = (1.0 + grazing * pow(1.0 - seen, 5.0)) * (1.0 + grazing * pow(1.0 - lit, 5.0))
			* lit / PI;
	vec3 key = LIGHT_COLOR * matte * ATTENUATION;
	vec3 white = 1.0 / (max(ALBEDO, vec3(0.001)) * exposure) - ambient;
	vec3 shown = mix(key, min(key, white), smoothstep(0.0, 0.05, folded));
	vec3 laid = mix(shown, min(key * shade_lit, shown), folded);
	vec3 capped = mix(laid, min(laid, white), smoothstep(0.0, 0.02, drift));
	DIFFUSE_LIGHT += mix(capped, white * 0.45, drift);
}
