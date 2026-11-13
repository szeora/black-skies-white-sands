// What every effect's shader shares (world/effects/, documents/EFFECTS.md §3). An effect is a few
// simple layers in agreement, each a mesh or a sprite over which grey pictures slide: the mesh
// carries the shape and the pictures the motion. The pictures come four to a sheet, one a
// channel (assets/textures/effects/). A layer's colour is never its own: it is a heat from 0 to
// 1 read through the three tones its effect was given (its contrast tone, its body, its core),
// which is what lets one spell be gold and the same spell, under a ring, be lightning.
//
// Parameters here are named for what they are in this file, never after a uniform a caller
// might declare: a function's parameter may not share a uniform's name.

// What an unlit colour is raised by to show as it was painted: the night is drawn at a low
// exposure, under which a colour written as it should look comes out darker than the sand the
// moon lights. GameEnvironment sets it from the environment's own exposure.
global uniform float effect_lift;

// One grey picture out of a packed sheet's texel: `which` is 1 in the channel wanted.
float effect_pick(vec4 texel, vec4 which) {
	return dot(texel, which);
}

// A square's own UV as a turn round its middle (x, from 0 to 1) and a distance from it (y, 0
// at the middle to 1 at the edge), so a straight picture wraps into a ring or a vortex.
vec2 effect_polar(vec2 square) {
	vec2 from_middle = square * 2.0 - 1.0;
	return vec2(atan(from_middle.y, from_middle.x) / TAU + 0.5, length(from_middle));
}

// How far inside the part not yet eaten a value lies: an effect dies by being eaten away from
// where it is thinnest, never by fading whole. `eaten` runs from 0 (nothing) to 1 (all of it);
// `breadth` is how soft the eaten edge is. Under 0 is gone, over `breadth` is whole.
float effect_depth_in(float value, float eaten, float breadth) {
	return value - mix(-breadth, 1.0, eaten);
}

// The colour of a heat through an effect's three tones, as a painter lays a light: the
// contrast tone at its rim, where it is faintest; its body over most of it; its core only
// where it is hottest. It is shown as painted (`effect_lift`), and only its hottest part is
// raised past that, by `past_white`, which is what blooms: a body raised whole burns out to
// white and loses the colour it was given.
vec3 effect_tone(float warmth, vec3 dark, vec3 mid, vec3 bright, float past_white) {
	vec3 low = mix(dark, mid, smoothstep(0.0, 0.6, warmth));
	float hottest = smoothstep(0.7, 1.0, warmth);
	return mix(low, bright, hottest) * effect_lift * (1.0 + past_white * hottest);
}

// How clear a fragment stands of what is drawn behind it: 0 touching it, 1 a `reach` in front
// or more, so a layer softens into the ground and the bodies it meets and shows no hard line.
float effect_clear(sampler2D depth_picture, vec2 on_screen, mat4 unproject, float own_depth,
		float reach) {
	float scene = texture(depth_picture, on_screen).x;
	vec4 upright = unproject * vec4(on_screen * 2.0 - 1.0, scene, 1.0);
	return clamp((-(upright.z / upright.w) - own_depth) / reach, 0.0, 1.0);
}
