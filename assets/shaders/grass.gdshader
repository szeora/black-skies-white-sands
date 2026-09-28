shader_type spatial;
render_mode cull_disabled, world_vertex_coords, depth_draw_opaque;

// The plants Vegetation scatters in patches (Flora): weed on the river's bed and seagrass on the
// sea's shelf. Every blade is built by blade.gdshaderinc from a few numbers the patch's mesh
// carries: where it stands in its patch, which way it faces, how tall and wide it is and how far
// it leans. The patch carries its clump's numbers, so the blades of a clump share a height, a
// lean (the way the water carries them) and a tint. The blue tints are the desert's own, like the
// Tower's grass; outside it (the land's region, dressing.gdshaderinc) a blade takes its wild,
// green tints instead.

#include "res://assets/shaders/noise.gdshaderinc"
#include "res://assets/shaders/wind.gdshaderinc"
#include "res://assets/shaders/blade.gdshaderinc"
#include "res://assets/shaders/dressing.gdshaderinc"

uniform vec4 wild_root_tint : source_color = vec4(0.05, 0.12, 0.06, 1.0);
uniform vec4 wild_tip_tint : source_color = vec4(0.3, 0.52, 0.24, 1.0);
uniform vec4 wild_dry_tint : source_color = vec4(0.55, 0.62, 0.35, 1.0);

varying float along;
varying float away_from_eye;
varying float tint_shift;
varying float dryness;
varying float bowed;
varying float desert_share;

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(CUSTOM0.x, 0.0, CUSTOM0.y, 1.0)).xyz;
	away_from_eye = distance(root, CAMERA_POSITION_WORLD);
	float turn = CUSTOM0.z + atan(MODEL_MATRIX[0].z, MODEL_MATRIX[0].x);
	float tall = blade_height * CUSTOM0.w * INSTANCE_CUSTOM.x;
	float wide = blade_width * CUSTOM1.x;
	float luck = CUSTOM1.w;
	vec3 side = vec3(cos(turn), 0.0, sin(turn));
	vec3 ahead = vec3(-side.z, 0.0, side.x);
	vec3 carried = vec3(INSTANCE_CUSTOM.y, 0.0, INSTANCE_CUSTOM.z);
	vec3 lean = (ahead * CUSTOM1.y + carried) * tall * lean_kept();
	vec4 push = blade_push(root, side, carried, tall, luck);
	vec3 facing;
	VERTEX = blade_point(root, side, lean, push.xyz, tall, wide, UV.y, UV.x - 0.5, 0.0,
			facing);
	NORMAL = facing;
	along = UV.y;
	bowed = push.w;
	tint_shift = INSTANCE_CUSTOM.w + (luck - 0.5) * 0.3;
	dryness = smoothstep(0.55, 1.0, luck) * 0.6;
	desert_share = smoothstep(0.56, 0.94, land_laid(root.xz).a);
}

void fragment() {
	if (blade_hidden(away_from_eye, FRAGCOORD.xy)) {
		discard;
	}
	vec3 colour = mix(blade_colour_of(along, tint_shift, dryness, bowed, wild_root_tint.rgb,
			wild_tip_tint.rgb, wild_dry_tint.rgb), blade_colour(along, tint_shift, dryness, bowed),
			desert_share);
	ALBEDO = colour;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	AO = blade_occlusion(along);
	AO_LIGHT_AFFECT = 0.8;
	ROUGHNESS = 0.6;
	SPECULAR = 0.2;
	BACKLIGHT = colour * glow_through;
}
