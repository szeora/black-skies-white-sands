// The smoke that rises off a Nightmare (Avatar.dress_nightmare()): dark pigment of the night
// curling up from its body and thinning out by its head, so the black figures read as made of
// the night they come out of, on the white sand and in a fight alike. It is the game's painted
// smoke (smoke.gdshaderinc), as the title's horizon and the sky's washes are: noise warped twice
// through itself, soft-edged in places and crisp in others, never a blur. It stands on a plane
// that turns about the upright to face the eye, as tall as `reach` metres from the feet and
// `breadth` across, its column hugging the body low and spreading a little as it rises; it moves
// up on the sky's clock (`sky_clock`), each Nightmare its own way (`seed`), and fades with the
// body (`shown`). Its ink is the night's deep violet near black (`ink`), its edges a little
// paler where the smoke thins (`rim`), drawn over what stands behind it with no light of its own.

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://assets/shaders/smoke.gdshaderinc"

global uniform float sky_clock;

uniform vec4 ink : source_color = vec4(0.06, 0.03, 0.1, 1.0);
uniform vec4 rim : source_color = vec4(0.32, 0.2, 0.48, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.85;
uniform float rise_speed = 0.35;
uniform float curl = 2.4;
uniform float softness = 0.12;
instance uniform float seed = 0.0;
instance uniform float shown = 1.0;

void vertex() {
	vec3 up = normalize(MODEL_MATRIX[1].xyz);
	vec3 to_eye = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
	vec3 across = normalize(cross(up, to_eye));
	vec3 facing = cross(across, up);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(across * length(MODEL_MATRIX[0].xyz), 0.0),
			vec4(up * length(MODEL_MATRIX[1].xyz), 0.0), vec4(facing, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	vec2 at = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float clock = sky_clock * rise_speed + seed * 17.0;
	vec2 spot = vec2(at.x * 1.4, at.y * 2.2) + vec2(seed * 5.3, -clock);
	vec2 first = vec2(smoke_fbm(spot, 4), smoke_fbm(spot + vec2(5.2, 1.3), 4));
	vec2 second = vec2(smoke_fbm(spot + curl * first + vec2(1.7, 9.2), 4),
			smoke_fbm(spot + curl * first + vec2(8.3, 2.8) + vec2(0.0, clock * 0.3), 4));
	float smoke = smoke_fbm(spot + curl * 0.8 * second, 5);
	float fine = smoke_fbm(spot * 4.0 + 2.0 * second, 3);
	float column = 1.0 - smoothstep(0.25 + 0.35 * at.y, 0.6 + 0.4 * at.y,
			abs(at.x + 0.25 * second.x * at.y));
	float field = column * (0.25 + smoke * 2.6) - 0.3;
	float breadth = softness * mix(0.4, 1.0, smoothstep(-0.25, 0.25, fine));
	float density = smoothstep(-breadth, breadth, field);
	float body = smoothstep(0.0, 0.12, at.y) * (1.0 - smoothstep(0.45, 0.95, at.y));
	float thin = 1.0 - smoothstep(0.0, breadth * 1.5, field);
	ALBEDO = mix(ink.rgb, rim.rgb, thin * 0.6);
	ALPHA = density * body * strength * shown;
}
