shader_type spatial;
render_mode cull_disabled;

// Rock standing on the ground as meshes: the formations and crags (Outcrops) and the boulders
// strewn round them (Scatter), the same stone as the ground's own rock (rock.gdshaderinc), laid on
// in the world so a boulder and the cliff it stands by match, its patches and varnish continuing
// across it. Its own faces give it its hard edges; the shading adds the joints, the chips and the
// grit, the joints' tilt only as far as `facet_share` says, since a mesh with flat faces of its
// own already has the planes the joints would draw. A scanned mesh brings the normal map it was
// baked with (`surface_normal`), which carries the detail its decimation took off, where the mesh
// carries the tangents to read it by (a mesh without them would shade black). `pale` says which
// stone it is: the desert's violet at 0, the Amalfi limestone of the mountains, the coast and the
// forest at 1; on the volcano, where the lava map says (lava.gdshaderinc), it is black basalt,
// and the lava's glow lights it.
// It is drawn from both sides, its back faces lit as if they faced out, since a scan is an open
// shell. It merges into the land it stands on: toward its foot (within `foot_reach` of the ground
// under it) it takes on the ground's own colour, sand, earth or the forest's green by the region
// there, and the faces turned to the sky carry a little of it too, as dust settles. It is lit in
// the same soft painted values as the ground (paint.gdshaderinc), and like every piece of dressing
// it folds away off a fight's stage and, strewn by the Scatter, fades in and out at the edge of
// what is drawn (dressing.gdshaderinc). It is never seen through: the camera comes in on its arm
// rather than look through stone (WorldCamera).

#include "res://assets/shaders/noise.gdshaderinc"
#include "res://assets/shaders/rock.gdshaderinc"
#include "res://assets/shaders/paint.gdshaderinc"
#include "res://assets/shaders/dressing.gdshaderinc"
#include "res://assets/shaders/moon_shade.gdshaderinc"
#include "res://assets/shaders/lava.gdshaderinc"

uniform float facet_share : hint_range(0.0, 1.0) = 0.35;
uniform float paint_bands : hint_range(0.0, 1.0) = 0.2;
uniform float soft_wrap : hint_range(0.0, 1.0) = 0.3;
uniform float pale : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D surface_normal : hint_normal, filter_linear_mipmap;
uniform bool surface_on = false;
uniform float surface_share : hint_range(0.0, 2.0) = 1.0;
uniform float mesh_lift = 1.2;
uniform float foot_reach = 1.4;
uniform float foot_share : hint_range(0.0, 1.0) = 0.85;
uniform float dust_share : hint_range(0.0, 1.0) = 0.3;
uniform vec4 foot_sand : source_color = vec4(0.88, 0.88, 0.9, 1.0);
uniform vec4 foot_earth : source_color = vec4(0.26, 0.3, 0.17, 1.0);
uniform vec4 foot_woods : source_color = vec4(0.28, 0.38, 0.16, 1.0);

varying vec3 world_spot;
varying vec3 world_facing;
varying vec3 world_tangent;
varying vec3 world_binormal;

void vertex() {
	if (on_stage(MODEL_MATRIX[3].xyz, 0.5)) {
		VERTEX = vec3(0.0);
	}
	world_spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	world_tangent = (MODEL_MATRIX * vec4(TANGENT, 0.0)).xyz;
	world_binormal = (MODEL_MATRIX * vec4(BINORMAL, 0.0)).xyz;
}

void fragment() {
	if (faded_out(world_spot, FRAGCOORD.xy)) {
		discard;
	}
	float footprint = max(length(dFdx(world_spot)), length(dFdy(world_spot)));
	vec3 facing = normalize(world_facing) * (FRONT_FACING ? 1.0 : -1.0);
	if (surface_on && dot(world_tangent, world_tangent) > 0.0001
			&& dot(world_binormal, world_binormal) > 0.0001) {
		vec3 bent = texture(surface_normal, UV).xyz * 2.0 - 1.0;
		bent.xy *= surface_share;
		facing = normalize(normalize(world_tangent) * bent.x
				+ normalize(world_binormal) * bent.y + facing * bent.z);
	}
	float grain = rock_grain(world_spot, facing);
	vec4 fractures = rock_fractures(world_spot, facing, footprint);
	vec4 grit = rock_grit_detail(world_spot, facing, footprint);
	float proud = (grain - 0.5) * 0.6;
	ALBEDO = rock_colour_of(world_spot, facing, grain, fractures.w * facet_share, proud, grit.w,
			pale) * mesh_lift;
	vec4 laid = land_laid(world_spot.xz);
	float desert = smoothstep(0.56, 0.94, laid.a);
	float woods = 1.0 - smoothstep(0.06, 0.44, laid.a);
	vec3 ground = mix(mix(foot_earth.rgb, foot_woods.rgb, woods), foot_sand.rgb, desert);
	vec4 lava = lava_laid(world_spot.xz, 0.0);
	ALBEDO = mix(ALBEDO, volcanic_ground(world_spot.xz + world_spot.y * 0.7, 1.0) * mesh_lift
			* (0.7 + 0.6 * grain), lava.b);
	ground = mix(ground, volcanic_ground(world_spot.xz, 0.0), lava.b);
	float above = world_spot.y - land_height(world_spot.xz)
			+ (noise_slope(world_spot.xz * 1.3 + world_spot.y).x - 0.5) * 0.6;
	float foot = (1.0 - smoothstep(0.0, foot_reach, above)) * foot_share;
	float dusted = smoothstep(0.6, 0.92, facing.y) * dust_share;
	ALBEDO = mix(ALBEDO, ground, max(foot, dusted));
	vec3 detailed = normalize(facing - (rock_bumps(world_spot, facing, footprint)
			* 0.8 + fractures.xyz * facet_share + grit.xyz) * (1.0 - pale * 0.7));
	detailed = normalize(mix(detailed, limestone_facing(world_spot, detailed), pale));
	NORMAL = normalize((VIEW_MATRIX * vec4(detailed, 0.0)).xyz);
	ROUGHNESS = mix(rock_roughness, 0.6, lava.b);
	EMISSION = ALBEDO * lava_colour(0.45) * lava.g * lava.g * LAVA_GLOW;
}

void light() {
	float wrapped = clamp((dot(NORMAL, LIGHT) + soft_wrap) / (1.0 + soft_wrap), 0.0, 1.0);
	float shade = brush_shadow(with_moon_shade(ATTENUATION, LIGHT,
			normalize((VIEW_MATRIX * vec4(moon_way, 0.0)).xyz), LIGHT_IS_DIRECTIONAL, world_spot,
			INV_VIEW_MATRIX[3].xyz), 0.0);
	DIFFUSE_LIGHT += brush_light(wrapped * shade, 0.0, paint_bands) * LIGHT_COLOR / PI;
}
