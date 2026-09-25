shader_type spatial;
render_mode cull_back;

// Rock standing on the ground as meshes, such as the boulders strewn round the formations
// (Boulders): the same stone as the formations' cliffs (rock.gdshaderinc), laid on in the world so
// a boulder and the cliff it fell from match, its patches and varnish continuing across it. Its
// own flat faces give it its hard edges; the shading adds the joints, the chips and the grit, the
// joints' tilt only as far as `facet_share` says, since a mesh with flat faces of its own already
// has the planes the joints would draw. It is lit in the same soft painted values as the ground
// (paint.gdshaderinc).

#include "res://assets/shaders/noise.gdshaderinc"
#include "res://assets/shaders/rock.gdshaderinc"
#include "res://assets/shaders/paint.gdshaderinc"

uniform float facet_share : hint_range(0.0, 1.0) = 0.8;
uniform float paint_bands : hint_range(0.0, 1.0) = 0.2;
uniform float soft_wrap : hint_range(0.0, 1.0) = 0.12;

varying vec3 world_spot;
varying vec3 world_facing;

void vertex() {
	world_spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float footprint = max(length(dFdx(world_spot)), length(dFdy(world_spot)));
	float grain = rock_grain(world_spot, world_facing);
	vec4 fractures = rock_fractures(world_spot, world_facing, footprint);
	vec4 grit = rock_grit_detail(world_spot, world_facing, footprint);
	float proud = (grain - 0.5) * 0.6;
	ALBEDO = rock_colour(world_spot, world_facing, grain, fractures.w * facet_share, proud,
			grit.w);
	vec3 detailed = normalize(world_facing - rock_bumps(world_spot, world_facing, footprint)
			* 0.8 - fractures.xyz * facet_share - grit.xyz);
	NORMAL = normalize((VIEW_MATRIX * vec4(detailed, 0.0)).xyz);
	ROUGHNESS = rock_roughness;
}

void light() {
	float wrapped = clamp((dot(NORMAL, LIGHT) + soft_wrap) / (1.0 + soft_wrap), 0.0, 1.0);
	float shade = brush_shadow(ATTENUATION, 0.0);
	DIFFUSE_LIGHT += brush_light(wrapped * shade, 0.0, paint_bands) * LIGHT_COLOR / PI;
}
