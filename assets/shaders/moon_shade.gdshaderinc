// The moon's shadows baked over the whole map (MoonShade, world/terrain/moon_shade.png), for a
// shader's light(): the ground, the rocks and the Tower cast them once and forever, since the moon
// never moves, so the ground far off is shaded without being drawn into the moon's shadow maps.
// Near the eye the shadows drawn every frame take over (`moon_shade_from`, the reach where the
// baked ones fade in, which GameEnvironment sets from the moon's shadow distance), so a rock there
// casts its own true shadow rather than the rounded one the bake gives it. The Terrain hands over
// the image and the area it covers (`moon_shade`, `moon_shade_area`); `moon_way` is the way the
// moonlight comes from.

global uniform sampler2D moon_shade;
global uniform vec4 moon_shade_area;
global uniform vec2 moon_shade_from;
global uniform vec3 moon_way;

// How much of the moonlight the bake lets reach a spot of the world: 1 lit, 0 in shadow, and 1
// off the map or with nothing baked.
float baked_moonlight(vec3 spot) {
	if (moon_shade_area.z <= 0.0) {
		return 1.0;
	}
	vec2 uv = (spot.xz - moon_shade_area.xy) / moon_shade_area.zw;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return 1.0;
	}
	return textureLod(moon_shade, uv, 0.0).r;
}

// A light's attenuation at a spot with the baked shade folded in, for the moon alone (a
// directional light coming from `moon_way`, given here in view space), past the reach of the
// shadows drawn every frame (`eye`, where the camera stands).
float with_moon_shade(float attenuation, vec3 light_way, vec3 moon_view, bool directional,
		vec3 spot, vec3 eye) {
	if (!directional || dot(light_way, moon_view) < 0.999) {
		return attenuation;
	}
	float far = smoothstep(moon_shade_from.x, moon_shade_from.y, distance(spot, eye));
	return min(attenuation, mix(1.0, baked_moonlight(spot), far));
}
