// The soft light behind a button's words (WordGlow): a line of light lying along the words
// (`words`, half their box, about `middle`), strongest on the line and falling away from it as
// a bell does (`spread`: how far over or under the line it is down to a third), and `along`
// times as slowly past the ends of the words as over and under them. So it has no edge and no
// shape of its own to be seen, and it trails off level, the way the dunes behind it run: the
// shade behind the words thins toward them and nothing reads as a patch laid on the sand.

shader_type canvas_item;

uniform vec4 ink : source_color = vec4(1.0);
uniform vec2 middle = vec2(0.0);
uniform vec2 words = vec2(96.0, 16.0);
uniform float spread = 24.0;
uniform float along = 3.0;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 from = at - middle;
	float off = length(vec2(max(abs(from.x) - words.x, 0.0) / along, from.y));
	COLOR = vec4(ink.rgb, ink.a * exp(-off * off / (spread * spread)));
}
