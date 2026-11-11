// A streak of wind past a walker at speed (WindStreaks): a line in the air, in the ink a line
// over the world takes (Hairline, world_ink.gdshader): white where what lies behind it is dark
// and dark where it is light, never a grey between, read off the screen a little blurred. Its
// alpha is the particle's, which fades in and out over its short life.

shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform vec4 on_dark : source_color = vec4(1.0);
uniform vec4 on_light : source_color = vec4(0.04, 0.04, 0.07, 1.0);
uniform float turn = 0.45;
uniform float blur = 3.0;

void fragment() {
	vec3 behind = textureLod(screen_texture, SCREEN_UV, blur).rgb;
	float light = dot(behind, vec3(0.2126, 0.7152, 0.0722));
	vec4 ink = mix(on_dark, on_light, smoothstep(turn - 0.08, turn + 0.08, light));
	ALBEDO = ink.rgb;
	ALPHA = ink.a * COLOR.a;
}
