shader_type canvas_item;

// A picture as its own shape in one flat colour: the tint wherever the picture is, nothing
// elsewhere, with the picture's own edge. The flat copy a figure stands in front of, a little to
// one side, which is how the interface gives a model depth without a glow or a soft shadow.

uniform vec4 tint: source_color = vec4(0.37, 0.35, 0.44, 0.5);

void fragment() {
	COLOR = vec4(tint.rgb, tint.a * smoothstep(0.25, 0.75, texture(TEXTURE, UV).a));
}
