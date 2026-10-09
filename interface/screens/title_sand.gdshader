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

shader_type spatial;

uniform vec3 sand : source_color = vec3(0.98, 0.97, 0.945);
uniform vec3 ambient = vec3(0.47, 0.45, 0.56);
uniform float exposure = 1.15;
uniform float brink = 0.78;
uniform float rise = 0.2;
uniform float fall = 0.4;
uniform float depth = 0.3;
uniform float shade_lit = 0.05;

varying float folded;

void fragment() {
	ALBEDO = sand;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float beyond = fract(brink - UV.x);
	float fold = smoothstep(0.0, rise, beyond) * (1.0 - smoothstep(rise, rise + fall, beyond));
	folded = clamp(fold * UV.y * depth, 0.0, 1.0);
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
	DIFFUSE_LIGHT += mix(shown, min(key * shade_lit, shown), folded);
}
