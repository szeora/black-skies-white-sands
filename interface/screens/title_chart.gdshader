// The night's chart drawn into the title's set (TitleStage), on a plate that stands in the scene
// itself, facing the eye from far off the way the moons lie. Drawn there it is seen as the
// moons are, through the eye's own lens, which a circle laid over the picture afterwards was
// not (Roberto, October 2026: the circle did not really encompass the moons, which stand in
// perspective, and had to be in the game as the fight's menu is; and there was to be more of
// it in the sky).
//
// It is the chart's own figure (SkyChart) and one more round it: a plain circle (`inner`),
// broken at its top and at its foot with a small ring standing in each break; and a wider one of
// another design (`outer`), broken at either side with a four-pointed star in each break. So
// the first marks the upright through its middle and the second the level. Everything is line
// and flat tone in one ink, measured in the plate's own half-side, and every line is as thick
// on the screen as the interface draws its own (`thick`, in pixels) however the plate is
// turned: a distance is counted in pixels across the line, by how fast it changes from one
// pixel to the next.
//
// The ink is handed over by the title from the theme of the sky's ground, and its strength with
// it, worked out there for a picture that is mixed in linear light: the interface mixes its own
// in the screen's, where the same share of a pale ink shows far fainter on the dark.

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 ink : source_color = vec3(0.94, 0.95, 1.0);
uniform float strength = 0.05;
uniform float mark_strength = 0.2;
uniform float inner = 0.5;
uniform float outer = 0.8;
uniform float open = 0.35;
uniform float ring = 0.02;
uniform float outer_open = 0.12;
uniform float star = 0.05;
uniform float waist = 0.36;
uniform float thick = 1.5;

float chart_pixels(float gap) {
	return gap / max(length(vec2(dFdx(gap), dFdy(gap))), 0.0000001);
}

float chart_line(float gap) {
	return 1.0 - smoothstep(thick * 0.5 - 0.5, thick * 0.5 + 0.5, abs(chart_pixels(gap)));
}

float chart_star(vec2 from) {
	vec2 folded = abs(from);
	folded = folded.y > folded.x ? folded.yx : folded;
	vec2 point = vec2(star, 0.0);
	vec2 edge = vec2(star * waist) * 0.70710678 - point;
	float gap = dot(folded - point, normalize(vec2(edge.y, -edge.x)));
	return clamp(0.5 - chart_pixels(gap), 0.0, 1.0);
}

void fragment() {
	vec2 at = (UV * 2.0 - 1.0) * vec2(1.0, -1.0);
	float far = length(at);
	float off_upright = atan(abs(at.x), abs(at.y));
	float off_level = atan(abs(at.y), abs(at.x));
	float lines = chart_line(far - inner)
			* clamp(chart_pixels((off_upright - open) * inner) + 0.5, 0.0, 1.0);
	lines = max(lines, chart_line(length(vec2(at.x, abs(at.y) - inner)) - ring));
	lines = max(lines, chart_line(far - outer)
			* clamp(chart_pixels((off_level - outer_open) * outer) + 0.5, 0.0, 1.0));
	ALBEDO = ink;
	ALPHA = max(lines * strength, chart_star(vec2(abs(at.x) - outer, at.y)) * mark_strength);
}
