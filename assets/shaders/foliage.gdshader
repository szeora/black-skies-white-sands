shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, world_vertex_coords;

// Everything alive the Scatter strews over the land, and the wood and roots it leaves on the
// ground: one surface of a model (assets/models/nature), drawn as a leaf, as bark or as petals. A
// leaf is cut out of its texture's alpha and tinted with its kind's colour (`tint`, swung by each
// instance's own tone), so a kit tree drawn in autumn red grows as a dark Mediterranean green
// here; its texture's own colour is ignored, and the model's vertex colour (dark inside a crown or
// at a fern's root) shades it. Petals keep their texture's colour, and bark keeps it half washed
// out (`bark_saturation`), so no trunk reads red at night. The wind bends the whole plant by how
// high each vertex stands (its crown most, its foot not at all), in the gusts of the one wind
// every shader shares (wind.gdshaderinc), and leaves flutter on top of that. It is lit through
// from behind a little, and dithered away where it would hide the party or stand on a fight's
// stage, past its kind's reach or while its cell fades in, and a tree's crown thinned between the
// camera and the party (`crowned`, dressing.gdshaderinc). Every value is a placeholder, set per kind by the Scatter.

#include "res://assets/shaders/noise.gdshaderinc"
#include "res://assets/shaders/wind.gdshaderinc"
#include "res://assets/shaders/dressing.gdshaderinc"

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic,
		hint_default_white;
uniform int surface_kind = 1;
uniform vec4 tint : source_color = vec4(0.16, 0.24, 0.12, 1.0);
uniform vec4 bark_tint : source_color = vec4(1.0);
uniform float tint_swing : hint_range(0.0, 1.0) = 0.15;
uniform float bark_saturation : hint_range(0.0, 1.0) = 0.5;
uniform float model_height = 7.0;
uniform float sway = 0.25;
uniform float flutter = 0.04;
uniform float cut : hint_range(0.0, 1.0) = 0.5;
uniform float backlight : hint_range(0.0, 1.0) = 0.3;
uniform float leaf_roughness : hint_range(0.0, 1.0) = 0.75;
uniform float bark_roughness : hint_range(0.0, 1.0) = 0.9;
uniform bool crowned = false;
uniform float cut_margin = 5.0;
uniform float cut_crown = 2.2;
uniform float cut_share : hint_range(0.0, 1.0) = 0.8;

varying vec3 world_spot;
varying float tone;
varying float shade;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	if (on_stage(origin, 1.0)) {
		VERTEX = origin;
	} else {
		float grown = length(MODEL_MATRIX[1].xyz);
		float rise = clamp((VERTEX.y - origin.y) / max(model_height * grown, 0.01), 0.0, 1.4);
		float gust = wind_gust(origin.xz, TIME);
		float luck = INSTANCE_CUSTOM.x;
		float swing = 0.75 + 0.25 * sin(TIME * (0.8 + luck * 0.4) + luck * 6.28);
		vec2 way = wind_way();
		vec3 push = vec3(way.x, -0.15 * rise, way.y) * rise * rise * sway * grown * gust * swing;
		if (surface_kind != 0) {
			vec3 at = VERTEX * 1.7;
			push += vec3(sin(TIME * 3.1 + at.x + at.y), sin(TIME * 2.7 + at.z),
					cos(TIME * 3.3 + at.z + at.x)) * flutter * rise * (0.4 + gust * 0.6);
		}
		VERTEX += push;
	}
	world_spot = VERTEX;
	tone = INSTANCE_CUSTOM.y;
	shade = COLOR.r;
}

void fragment() {
	if (faded_out(world_spot, FRAGCOORD.xy) || in_sight_cone(world_spot, FRAGCOORD.xy)
			|| (crowned && in_near_cut(world_spot, FRAGCOORD.xy, cut_margin, cut_crown,
			cut_share))) {
		discard;
	}
	vec4 laid = texture(albedo_texture, UV);
	if (surface_kind == 1) {
		ALPHA = laid.a;
		ALPHA_SCISSOR_THRESHOLD = cut;
		float detail = 0.85 + 0.3 * clamp(dot(laid.rgb, vec3(0.33)) * 2.0, 0.0, 1.0);
		vec3 colour = tint.rgb * (1.0 + tone * tint_swing) * detail;
		ALBEDO = colour * mix(0.55, 1.0, shade);
		ROUGHNESS = leaf_roughness;
		BACKLIGHT = colour * backlight;
	} else if (surface_kind == 2) {
		ALPHA = laid.a;
		ALPHA_SCISSOR_THRESHOLD = cut;
		ALBEDO = laid.rgb * 0.8;
		ROUGHNESS = leaf_roughness;
		BACKLIGHT = laid.rgb * backlight;
	} else {
		vec3 bark = mix(vec3(dot(laid.rgb, vec3(0.3, 0.59, 0.11))), laid.rgb, bark_saturation);
		ALBEDO = bark * bark_tint.rgb * mix(0.65, 1.0, shade);
		ROUGHNESS = bark_roughness;
	}
}
