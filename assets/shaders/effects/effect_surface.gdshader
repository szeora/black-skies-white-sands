shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled,
		fog_disabled;

// A layer of an effect laid on a mesh (EffectLayer): the mesh is the shape and what slides over
// it is the motion. One grey picture of the noise sheet (`main_*`) slides over the mesh, its
// lookup bent by another (`warp_*`) so that it curls; the mesh's own ends are masked soft
// (`ends`, and its vertices' alpha); and the layer dies by being eaten from where it is
// thinnest (`gone`), its eaten edge burning hotter than its body (`ember`) while the whole of
// it cools toward its contrast tone (`cools`), so what is left of it at the end is dark on the
// sand and not white on it. With `polar` the mesh is a square read as a ring: U round its
// middle, V out from it; with `turned` the main picture is read on its side, so the sheet's
// streaks run up the mesh instead of along it.
//
// A layer need not be all picture. `grain` is how much of the picture shows in its body (1,
// all of it: smoke, a flame; near 0, a clean sheet of light that only dies by the picture);
// `rim` thins it to where its mesh turns away from the eye, so a ball is a shell of light and
// not a lump; and `glint` scatters points of its core over it that come and go, as dust of
// gold catches a light. Rún is drawn with little grain, a rim and glints: it is particles of
// light, and what is drawn all grain reads as fire.
//
// It is laid over what is behind it and not added to it (premultiplied alpha): `cover` is how
// much of the background its body hides, from 0, pure light, to 1. Light added to the white
// sand cannot be seen, which is why every effect has a contrast tone and a cover.
//
// Its colours are its effect's three tones and its clock is its layer's `age`, never TIME.

#include "res://assets/shaders/effects/effect.gdshaderinc"

uniform sampler2D sheet: filter_linear, repeat_enable;
uniform vec4 main_channel = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec2 main_tiling = vec2(1.0, 1.0);
uniform vec2 main_speed = vec2(0.0, 0.0);
uniform vec4 warp_channel = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec2 warp_tiling = vec2(1.0, 1.0);
uniform vec2 warp_speed = vec2(0.0, 0.0);
uniform float warp: hint_range(0.0, 1.0) = 0.0;
uniform bool polar = false;
uniform bool turned = false;
uniform vec4 ends = vec4(0.0, 0.0, 0.0, 0.0);
uniform float sharpen: hint_range(0.25, 8.0) = 1.0;
uniform float grain: hint_range(0.0, 1.0) = 1.0;
uniform float rim: hint_range(0.0, 8.0) = 0.0;
uniform float glint: hint_range(0.0, 4.0) = 0.0;
uniform vec2 glint_tiling = vec2(6.0, 6.0);
uniform vec2 glint_speed = vec2(0.1, 0.25);
uniform float glint_fine: hint_range(1.0, 32.0) = 8.0;
uniform float density: hint_range(0.0, 8.0) = 2.0;
uniform float heat: hint_range(0.0, 4.0) = 1.0;
uniform float edge: hint_range(0.01, 1.0) = 0.15;
uniform float ember: hint_range(0.0, 2.0) = 0.25;
uniform float cools: hint_range(0.0, 1.0) = 0.6;
uniform float cover: hint_range(0.0, 1.0) = 0.6;
uniform float glow: hint_range(0.0, 8.0) = 1.0;
uniform float soft: hint_range(0.0, 4.0) = 0.0;
uniform float swell = 0.0;
uniform float nearer = 0.0;
uniform float inside: hint_range(0.0, 1.0) = 1.0;
uniform sampler2D depth_sheet: hint_depth_texture, filter_nearest;

instance uniform vec4 tone_core: source_color = vec4(1.0, 0.98, 0.94, 1.0);
instance uniform vec4 tone_body: source_color = vec4(0.9, 0.95, 1.0, 1.0);
instance uniform vec4 tone_shade: source_color = vec4(0.1, 0.1, 0.35, 1.0);
instance uniform float age = 0.0;
instance uniform float gone = 0.0;
instance uniform float strength = 1.0;
instance uniform float seed = 0.0;

void vertex() {
	if (swell != 0.0) {
		float lump = effect_pick(textureLod(sheet, UV * warp_tiling + age * warp_speed + seed,
				0.0), warp_channel);
		VERTEX += NORMAL * (lump - 0.5) * swell;
	}
	if (nearer != 0.0) {
		vec3 eye = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		VERTEX += normalize(eye - VERTEX) * nearer;
	}
}

void fragment() {
	vec2 at = polar ? effect_polar(UV) : UV;
	float bend = effect_pick(texture(sheet, at * warp_tiling + age * warp_speed + seed),
			warp_channel) - 0.5;
	vec2 read = turned ? at.yx : at;
	float value = effect_pick(texture(sheet, read * main_tiling + age * main_speed
			+ bend * warp + seed), main_channel);
	value = pow(clamp(value, 0.0, 1.0), sharpen);
	float mask = smoothstep(0.0, max(ends.x, 0.0001), at.x)
			* (1.0 - smoothstep(1.0 - max(ends.y, 0.0001), 1.0, at.x))
			* smoothstep(0.0, max(ends.z, 0.0001), at.y)
			* (1.0 - smoothstep(1.0 - max(ends.w, 0.0001), 1.0, at.y));
	if (rim > 0.0) {
		mask *= pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), rim);
	}
	float shape = mask * mix(1.0, value, grain);
	float within = effect_depth_in(mask * value, gone, edge);
	float left = smoothstep(0.0, edge, within);
	float burning = left * (1.0 - smoothstep(edge, edge * 3.0, within))
			* smoothstep(0.0, 0.1, gone);
	float sparkle = 0.0;
	if (glint > 0.0) {
		float one = effect_pick(texture(sheet, read * glint_tiling + age * glint_speed + seed),
				vec4(0.0, 1.0, 0.0, 0.0));
		float other = effect_pick(texture(sheet, read * glint_tiling * 1.37
				- age * glint_speed * 0.61 + seed * 2.0), vec4(0.0, 1.0, 0.0, 0.0));
		sparkle = pow(one * other, glint_fine) * glint * mask;
	}
	float warmth = clamp(shape * heat * (1.0 - cools * gone) + burning * ember + sparkle, 0.0,
			1.0);
	vec3 colour = effect_tone(warmth, tone_shade.rgb, tone_body.rgb, tone_core.rgb, glow);
	if (!FRONT_FACING) {
		colour *= inside;
	}
	float solid = left * clamp(shape * density + sparkle, 0.0, 1.0) * COLOR.a * strength;
	if (soft > 0.0) {
		solid *= effect_clear(depth_sheet, SCREEN_UV, INV_PROJECTION_MATRIX, -VERTEX.z, soft);
	}
	ALBEDO = colour * solid;
	ALPHA = solid * mix(cover, 1.0, clamp(sparkle, 0.0, 1.0));
}
