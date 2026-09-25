// The wind over the world, shared by everything it moves: the ripples it raises on the water and
// the sand it drives across the dunes. Which way it blows, how fast and how gusty it is are
// global uniforms (project.godot, [shader_globals]), so a change turns them all together. Needs
// noise.gdshaderinc.

global uniform vec2 wind_heading;
global uniform float wind_speed;
global uniform float wind_gusts;

// Which way the wind blows, on the map.
vec2 wind_way() {
	return normalize(wind_heading + vec2(0.0001, 0.0));
}

// How hard the wind blows over a spot this instant, about 1 on average: gusts in patches tens of
// metres long, carried downwind at its speed and changing shape as they go, with lulls between
// them where it drops toward nothing. `wind_gusts` runs from 0 (steady) to 1 (all gusts and
// lulls).
float wind_gust(vec2 at, float clock) {
	vec2 way = wind_way();
	vec2 side = vec2(-way.y, way.x);
	vec2 carried = at - way * wind_speed * clock;
	vec3 broad = noise_slope(vec2(dot(carried, way), dot(carried, side)) / vec2(30.0, 17.0));
	float patchy = broad.x + (broad.y + broad.z) * 0.12;
	return mix(1.0, smoothstep(0.4, 0.75, patchy) * 2.0, wind_gusts);
}
