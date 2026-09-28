shader_type spatial;
render_mode cull_disabled, world_vertex_coords, depth_draw_opaque;

// Grass on the land (GrassField), laid the way Breath of the Wild and Ghost of Tsushima lay
// theirs: nothing about a blade is stored anywhere. The field is a grid of square tiles kept round
// the camera, every tile the same mesh of blades spread evenly over it, and each blade works out
// here, from where it stands in the world, whether it grows at all (from the field's mask when it
// has one, `masked`, else the ground map's life: the more of either, the more of its blades grow;
// none on rock, in the wet, or under the sea), how high the ground is under it (the terrain's
// heights), and its height, lean and tint (from slow noises, so the field swells and shades in
// drifts rather than in tufts), none outside the regions of the ground map (its alpha) the field
// grows in. A blade that does not grow folds to a point and draws nothing. So
// the grass is one continuous field, as thick as its mask or the ground says, that the wind rolls
// across in waves; the cost is only the tiles in view, and the far tiles carry fewer, wider
// blades. **Blended** (`blend`, toward 1), the blades read as one mass rather than as blades, the
// way Breath of the Wild's grass does: each is lit as the ground under it is (its facing turned up
// toward the sky's), nothing darkens it toward its root, and it only lightens toward its tip, over
// ground painted the colour of its root. Its tint drifts broadly and never with its height, and
// only below its tip: every tip, short or tall, ends the same light green, so blades part from one
// another only where the wind bows them or something walking through lays them over, both of
// which brighten them (`wind_sheen`).
// A blade the ground does not grow is decided before it reads the heights. **The close ring hands
// over to the near one blade by blade** (`handover`, from and to in metres and the width the near
// ring's blades wear): across it the close mesh's extra blades (CUSTOM1.z) narrow to nothing while
// the rest widen and straighten, until it draws exactly what the near mesh, which holds only those
// rest, draws beyond it; so a tile passing from one ring to the other changes nothing on screen.

#include "res://assets/shaders/noise.gdshaderinc"
#include "res://assets/shaders/wind.gdshaderinc"
#include "res://assets/shaders/blade.gdshaderinc"

group_uniforms ground;
uniform sampler2D heights : filter_linear_mipmap, repeat_disable;
uniform bool relief = false;
uniform ivec2 grid = ivec2(1, 1);
uniform vec2 corner = vec2(0.0);
uniform float pixel = 1.0;
uniform sampler2D ground_map : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform float life_from : hint_range(0.0, 1.0) = 0.12;
uniform float life_full : hint_range(0.0, 1.0) = 0.75;
uniform float life_most = 2.0;
uniform float rock_from : hint_range(0.0, 1.0) = 0.25;
uniform float damp_most : hint_range(0.0, 1.0) = 0.55;
uniform float sea_level = -11.0;
uniform float root_sink = 0.04;
uniform bool masked = false;
uniform sampler2D growth_mask : filter_linear, repeat_disable, hint_default_black;
uniform vec4 mask_area = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 regions = vec2(-1.0, 2.0);

group_uniforms field;
uniform float clump_size = 1.6;
uniform float height_swing : hint_range(0.0, 1.0) = 0.45;
uniform float lean = 0.35;
uniform float drift_size = 9.0;
uniform float blend : hint_range(0.0, 1.0) = 0.0;
uniform vec3 handover = vec3(1000.0, 1001.0, 1.0);
group_uniforms;

varying float along;
varying float away_from_eye;
varying float tint_shift;
varying float dryness;
varying float bowed;

// Where a spot on the map falls on the heightmap and the ground map, which share one grid.
vec2 map_uv(vec2 at) {
	return ((at - corner) / pixel + 0.5) / vec2(grid);
}

// How much grass a spot of the map carries, 0 to 1: as the mask says, or as alive as the ground
// map says without one; none on rock or wet ground.
float richness(vec2 at, vec4 laid) {
	float grows = laid.b * smoothstep(regions.x - 0.12, regions.x + 0.12, laid.a)
			* (1.0 - smoothstep(regions.y - 0.12, regions.y + 0.12, laid.a));
	if (masked) {
		vec2 uv = (at - mask_area.xy) / mask_area.zw;
		grows = uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0
				? textureLod(growth_mask, uv, 0.0).r : 0.0;
	}
	return smoothstep(life_from, life_full, grows)
			* (1.0 - smoothstep(life_most - 0.03, life_most, masked ? 0.0 : laid.b))
			* (1.0 - smoothstep(rock_from - 0.1, rock_from, laid.r))
			* (1.0 - smoothstep(damp_most - 0.1, damp_most, laid.g));
}

// How the grass stands at a spot, from two slow noises: how tall its clump grows (x, 0 to 1),
// which way it leans (yz, down the slope of that height, so each swell of grass leans out from its
// crown) and its tint (w, -1 to 1). Cheaper than a Voronoi of clumps, which cost every blade nine
// cells a vertex, and it reads the same from the camera.
vec4 clump_of(vec2 at) {
	vec3 rise = noise_slope(at / clump_size + 7.7);
	vec2 out_way = length(rise.yz) > 0.0001 ? -normalize(rise.yz) : vec2(1.0, 0.0);
	return vec4(rise.x, out_way, noise_slope(at / (clump_size * 0.7) + 3.1).x * 2.0 - 1.0);
}

void vertex() {
	vec2 at = MODEL_MATRIX[3].xz + CUSTOM0.xy;
	float band = smoothstep(handover.x, handover.y, distance(at, CAMERA_POSITION_WORLD.xz));
	bool extra = CUSTOM1.z > 0.5;
	vec4 laid = vec4(0.0);
	float rich = 0.0;
	if (relief && !(extra && band >= 1.0)) {
		laid = textureLod(ground_map, map_uv(at), 0.0);
		rich = richness(at, laid);
	}
	float luck = hash21(at * 7.31 + 1.7);
	bool grows = luck < rich;
	float ground = sea_level - 100.0;
	if (grows) {
		ground = textureLod(heights, map_uv(at), 0.0).r;
	}
	vec3 root = vec3(at.x, ground - root_sink, at.y);
	away_from_eye = distance(root, CAMERA_POSITION_WORLD);
	along = UV.y;
	if (!grows || ground < sea_level + 0.1) {
		VERTEX = vec3(at.x, ground, at.y);
		NORMAL = vec3(0.0, 1.0, 0.0);
		bowed = 0.0;
		tint_shift = 0.0;
		dryness = 0.0;
	} else {
		vec4 clump = clump_of(at);
		float drift = noise_slope(at / drift_size + 4.2).x;
		float tall = blade_height * CUSTOM0.w * (1.0 + (clump.x - 0.5) * height_swing * 2.0)
				* mix(0.55, 1.15, drift) * mix(0.6, 1.0, smoothstep(0.0, 0.5, rich));
		float wide = blade_width * CUSTOM1.x * (extra ? 1.0 - band : mix(1.0, handover.z, band));
		float turn = CUSTOM0.z;
		vec3 side = vec3(cos(turn), 0.0, sin(turn));
		vec3 ahead = vec3(-side.z, 0.0, side.x);
		vec3 bent = (ahead * CUSTOM1.y + vec3(clump.y, 0.0, clump.z) * lean) * tall;
		vec4 push = blade_push(root, side, vec3(0.0), tall, luck);
		vec3 facing;
		VERTEX = blade_point(root, side, bent, push.xyz, tall, wide, UV.y, UV.x - 0.5, band,
				facing);
		NORMAL = normalize(mix(facing, vec3(0.0, 1.0, 0.0), blend));
		bowed = push.w;
		float tone = noise_slope(at / (drift_size * 1.7) + 8.3).x;
		float shift = clump.w * 0.6 + (tone - 0.5) * 0.8 + (CUSTOM1.w - 0.5) * 0.3;
		tint_shift = mix(shift, (clump.w * 0.5 + 0.5) * 0.2 + tone * 0.2, blend);
		dryness = (smoothstep(0.6, 1.0, CUSTOM1.w) * 0.6 + (1.0 - smoothstep(0.1, 0.5, rich))
				* 0.4) * (1.0 - blend * 0.8);
	}
}

void fragment() {
	if (blade_hidden(away_from_eye, FRAGCOORD.xy)) {
		discard;
	}
	vec3 colour = blade_colour(along, tint_shift * (1.0 - along * blend), dryness, bowed);
	ALBEDO = colour;
	if (!FRONT_FACING && blend < 0.5) {
		NORMAL = -NORMAL;
	}
	AO = mix(blade_occlusion(along), 1.0, smoothstep(0.0, 0.5, blend));
	AO_LIGHT_AFFECT = 0.8;
	ROUGHNESS = mix(0.6, 0.85, blend);
	SPECULAR = mix(0.2, 0.08, blend);
	BACKLIGHT = colour * glow_through;
}
