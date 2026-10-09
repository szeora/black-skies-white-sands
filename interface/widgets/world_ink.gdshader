// The ink of a line drawn straight over the world (Hairline, `over_world`): white where what lies
// behind it is dark and black where it is light, never a grey between (Roberto, October 2026:
// world hairlines are never grey; white over the dark, black over the light, and no shadow).
// What lies behind is read off the screen a little blurred (a coarser level of the screen's
// copy), so the ink follows the ground under the line and not every star or grain of sand, and it
// turns from one to the other over a short span of brightness rather than flickering at a point.
// The two inks are the theme's, handed over by the line.

shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform vec4 on_dark : source_color = vec4(1.0);
uniform vec4 on_light : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float turn = 0.45;
uniform float blur = 3.0;

void fragment() {
	vec3 behind = textureLod(screen_texture, SCREEN_UV, blur).rgb;
	float light = dot(behind, vec3(0.2126, 0.7152, 0.0722));
	vec4 ink = mix(on_dark, on_light, smoothstep(turn - 0.08, turn + 0.08, light));
	COLOR = vec4(ink.rgb, ink.a * COLOR.a);
}
