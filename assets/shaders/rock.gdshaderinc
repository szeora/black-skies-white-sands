// Rock, shared by the ground's rock (sand.gdshader, where the slope or the ground map says so) and
// rock standing on it as meshes, such as the boulders strewn round the formations (rock.gdshader),
// so all of it is one stone: a light violet-grey rock in patches of a redder and a paler stone,
// gritty to the touch. It is split into blocks by joints that run mostly up and down on a sheer
// face, the way rock cracks into columns, each block tilted its own way so a face catches the
// light in planes rather than in blobs; only a few joints open into dark cracks. A paler cap sits
// where it faces the sky, darker varnish streaks down the sheer faces, a little lichen grows on
// the tops, and knuckles, chips and a fine grit cover it all. Everything is laid on the three
// planes and blended by the facing (triplanar), so a cliff never streaks, skipping a plane that
// barely counts, and every detail fades out where it would be finer than a pixel. No detail runs
// level across a face: strata read as stripes at this distance. The rock outside the desert is a
// second stone, the Amalfi coast's limestone: a photograph of a limestone cliff laid on the three
// planes (`rock_limestone_map` and its normal map, handed in by RockMaterial.lay_limestone()),
// desaturated and tinted a warm grey, streaked grey with weathering down its faces and greened on
// its ledges where scrub would cling, its own relief taking over from the joints; rock_colour_of()
// blends it in by how pale the rock there is, and limestone_facing() bends the facing by its
// normal map. Needs noise.gdshaderinc.

group_uniforms rock;
uniform vec4 rock_tint : source_color = vec4(0.64, 0.6, 0.68, 1.0);
uniform vec4 rock_deep : source_color = vec4(0.47, 0.43, 0.51, 1.0);
uniform vec4 rock_warm : source_color = vec4(0.66, 0.53, 0.6, 1.0);
uniform vec4 rock_cap : source_color = vec4(0.79, 0.76, 0.82, 1.0);
uniform vec4 rock_varnish : source_color = vec4(0.38, 0.35, 0.42, 1.0);
uniform vec4 rock_lichen : source_color = vec4(0.52, 0.62, 0.34, 1.0);
uniform float rock_from : hint_range(0.0, 1.0) = 0.34;
uniform float rock_full : hint_range(0.0, 1.0) = 0.48;
uniform float rock_roughness : hint_range(0.0, 1.0) = 0.8;
uniform float rock_chip = 1.4;
uniform float rock_bump : hint_range(0.0, 1.0) = 0.22;
uniform float rock_crease = 0.8;
uniform float rock_block = 1.1;
uniform float rock_facet : hint_range(0.0, 1.0) = 0.2;
uniform float rock_crack : hint_range(0.0, 1.0) = 0.35;
uniform float rock_open_joints : hint_range(0.0, 1.0) = 0.06;
uniform float rock_streaks : hint_range(0.0, 1.0) = 0.12;
uniform float rock_patches = 5.0;
uniform float rock_lichen_share : hint_range(0.0, 1.0) = 0.0;
uniform float rock_grit = 0.04;
uniform float rock_grit_depth : hint_range(0.0, 1.0) = 0.35;
group_uniforms limestone;
uniform sampler2D rock_limestone_map : source_color, filter_linear_mipmap_anisotropic,
		repeat_enable, hint_default_white;
uniform sampler2D rock_limestone_normal : hint_normal, filter_linear_mipmap_anisotropic,
		repeat_enable;
uniform bool rock_limestone_on = false;
uniform float rock_limestone_scale = 7.0;
uniform float rock_limestone_saturation : hint_range(0.0, 1.0) = 0.28;
uniform vec4 rock_limestone_tint : source_color = vec4(0.84, 0.82, 0.78, 1.0);
uniform vec4 rock_limestone_weather : source_color = vec4(0.46, 0.46, 0.44, 1.0);
uniform float rock_limestone_weather_share : hint_range(0.0, 1.0) = 0.5;
uniform vec4 rock_limestone_ledge : source_color = vec4(0.22, 0.29, 0.14, 1.0);
uniform float rock_limestone_ledge_share : hint_range(0.0, 1.0) = 0.55;
uniform float rock_limestone_bump : hint_range(0.0, 2.0) = 1.0;
group_uniforms;

// How much each of the three planes counts for a facing, summing to one.
vec3 rock_share(vec3 normal) {
	vec3 share = pow(abs(normal), vec3(4.0));
	return share / dot(share, vec3(1.0));
}

// Rock noise laid on all three planes and blended by the facing, so a cliff never streaks.
float rock_grain(vec3 spot, vec3 normal) {
	vec3 share = rock_share(normal);
	return (share.x > 0.04 ? fbm(spot.zy / 3.0 + 11.0) * share.x : 0.5 * share.x)
			+ (share.y > 0.04 ? fbm(spot.xz / 3.0 + 11.0) * share.y : 0.5 * share.y)
			+ (share.z > 0.04 ? fbm(spot.xy / 3.0 + 11.0) * share.z : 0.5 * share.z);
}

// How a rock face's knuckles and chips tilt its facing, in the world: three sizes of bump laid on
// all three planes, each fading out where it would be finer than a pixel.
vec3 rock_bumps(vec3 spot, vec3 normal, float footprint) {
	vec3 share = rock_share(normal);
	vec3 tilt = vec3(0.0);
	float span = rock_chip;
	for (int layer = 0; layer < 3; layer++) {
		float fade = 1.0 - smoothstep(span * 0.12, span * 0.4, footprint);
		float shift = float(layer) * 7.0;
		vec3 side = share.x > 0.04 ? noise_slope(spot.zy / span + 3.1 + shift) : vec3(0.0);
		vec3 top = share.y > 0.04 ? noise_slope(spot.xz / span + 5.3 + shift) : vec3(0.0);
		vec3 front = share.z > 0.04 ? noise_slope(spot.xy / span + 1.7 + shift) : vec3(0.0);
		tilt += (vec3(0.0, side.z, side.y) * share.x + vec3(top.y, 0.0, top.z) * share.y
				+ vec3(front.y, front.z, 0.0) * share.z) * fade;
		span *= 0.4;
	}
	return tilt * rock_bump;
}

// The blocks rock splits into on one plane: which cell a spot lies in and how near its edge, as
// the cell's luck (xy), how far inside it the spot lies (z, 0 on a joint) and the luck of the
// joint it lies nearest (w, the same from both blocks either side of it).
vec4 rock_blocks(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	float nearest = 8.0;
	float second = 8.0;
	vec2 nearest_id = cell;
	vec2 second_id = cell;
	for (int row = -1; row <= 1; row++) {
		for (int column = -1; column <= 1; column++) {
			vec2 offset = vec2(float(column), float(row));
			vec2 id = cell + offset;
			vec2 point = offset + hash22(id) - part;
			float gap = dot(point, point);
			if (gap < nearest) {
				second = nearest;
				second_id = nearest_id;
				nearest = gap;
				nearest_id = id;
			} else if (gap < second) {
				second = gap;
				second_id = id;
			}
		}
	}
	return vec4(hash22(nearest_id + 3.7), sqrt(second) - sqrt(nearest),
			hash21(nearest_id + second_id + 0.61));
}

// How dark a joint shows where a spot lies in its block: most joints stay shut and show only as
// the step between two blocks; the open ones are cracks, their width wandering along them.
float rock_joint(vec4 block, vec2 at) {
	float open = 1.0 - smoothstep(rock_open_joints - 0.1, rock_open_joints, block.w);
	float width = 0.025 + 0.05 * noise_slope(at * 3.0 + block.w * 17.0).x;
	return (1.0 - smoothstep(width * 0.4, width, block.z)) * open;
}

// The rock's fractures at a spot: how the block it lies in tilts the facing (xyz, in the world)
// and how dark a crack it lies in (w, 1 in the darkest), from blocks on the three planes blended
// by the facing; on the sheer faces the joints run mostly up and down, the way sandstone splits.
vec4 rock_fractures(vec3 spot, vec3 normal, float footprint) {
	vec3 share = rock_share(normal);
	vec2 stretch = vec2(1.0, 0.4);
	vec4 shut = vec4(0.5, 0.5, 1.0, 1.0);
	vec4 side = share.x > 0.04 ? rock_blocks(spot.zy * stretch / rock_block) : shut;
	vec4 top = share.y > 0.04 ? rock_blocks(spot.xz / (rock_block * 1.6)) : shut;
	vec4 front = share.z > 0.04 ? rock_blocks(spot.xy * stretch / rock_block) : shut;
	vec3 tilt = (vec3(0.0, side.y - 0.5, side.x - 0.5) * share.x
			+ vec3(top.x - 0.5, 0.0, top.y - 0.5) * share.y
			+ vec3(front.x - 0.5, front.y - 0.5, 0.0) * share.z) * rock_facet;
	float joint = rock_joint(side, spot.zy) * share.x + rock_joint(top, spot.xz) * share.y
			+ rock_joint(front, spot.xy) * share.z;
	float fine = 1.0 - smoothstep(rock_block * 0.05, rock_block * 0.2, footprint);
	return vec4(tilt * mix(0.4, 1.0, fine), joint * rock_crack * fine);
}

// The rock's grit at a spot: how the grains tilt its facing (xyz, in the world) and how much
// lighter or darker the grain there is (w, about -1 to 1), in two sizes on all three planes,
// fading out where a grain would be finer than a pixel.
vec4 rock_grit_detail(vec3 spot, vec3 normal, float footprint) {
	vec3 share = rock_share(normal);
	vec4 grit = vec4(0.0);
	float size = rock_grit;
	for (int layer = 0; layer < 2; layer++) {
		float fade = 1.0 - smoothstep(size * 0.3, size * 0.9, footprint);
		if (fade > 0.0) {
			vec3 side = share.x > 0.04 ? noise_slope(spot.zy / size + 6.2) : vec3(0.5, 0.0, 0.0);
			vec3 top = share.y > 0.04 ? noise_slope(spot.xz / size + 2.9) : vec3(0.5, 0.0, 0.0);
			vec3 front = share.z > 0.04 ? noise_slope(spot.xy / size + 8.4) : vec3(0.5, 0.0, 0.0);
			grit.xyz += (vec3(0.0, side.z, side.y) * share.x + vec3(top.y, 0.0, top.z) * share.y
					+ vec3(front.y, front.z, 0.0) * share.z) * size * fade;
			grit.w += ((side.x - 0.5) * share.x + (top.x - 0.5) * share.y
					+ (front.x - 0.5) * share.z) * 2.0 * fade * (layer == 0 ? 0.6 : 0.4);
		}
		size *= 3.0;
	}
	return vec4(grit.xyz * rock_grit_depth, grit.w);
}

// The rock's colour at a spot: patches of redder and paler stone, a paler cap where it faces the
// sky with a little lichen on it, darker faces streaked downward with varnish where it stands
// sheer, its grit speckling it, its cracks and hollows darker and its knuckles lighter (`proud`,
// above zero on crests).
vec3 rock_colour(vec3 spot, vec3 normal, float grain, float crack, float proud, float grit) {
	vec3 share = rock_share(normal);
	vec2 across = share.x > share.z ? spot.zy : spot.xy;
	vec2 plane = share.y > 0.5 ? spot.xz : across;
	float warmth = noise_slope(plane / rock_patches + 3.7).x * 0.65
			+ noise_slope(plane / (rock_patches * 0.3) + 9.1).x * 0.35;
	vec3 colour = mix(rock_deep.rgb, rock_tint.rgb, 0.35 + grain * 0.65);
	colour = mix(colour, rock_warm.rgb, smoothstep(0.5, 0.8, warmth) * 0.7);
	float sheer = 1.0 - smoothstep(0.35, 0.75, normal.y);
	float streak = noise_slope(vec2(across.x / 0.6, across.y / 9.0) + 4.4).x;
	colour = mix(colour, rock_varnish.rgb, smoothstep(0.55, 0.85, streak) * sheer * rock_streaks);
	float capped = smoothstep(0.7, 0.92, normal.y);
	colour = mix(colour, rock_cap.rgb, capped * 0.7);
	float lichen = smoothstep(0.62, 0.75, noise_slope(spot.xz / 0.7 + 5.5).x
			* 0.6 + noise_slope(spot.xz / 3.0 + 1.1).x * 0.4);
	colour = mix(colour, rock_lichen.rgb, lichen * capped * rock_lichen_share * 2.0);
	colour *= 1.0 + grit * 0.22;
	colour *= 1.0 - crack * 0.5;
	colour *= 1.0 + clamp(proud * rock_crease, -0.4, 0.35);
	return colour;
}

// How much each of the three planes counts for a facing, for textures laid on all three: sharper
// than rock_share(), so a photograph's pattern never shows doubled where two planes meet.
vec3 limestone_share(vec3 normal) {
	vec3 share = pow(abs(normal), vec3(8.0));
	return share / dot(share, vec3(1.0));
}

// The limestone photograph laid on all three planes at a spot, blended by the facing.
vec3 limestone_texture(vec3 spot, vec3 normal) {
	vec3 share = limestone_share(normal);
	vec3 at = spot / rock_limestone_scale;
	vec3 colour = vec3(0.0);
	if (share.x > 0.02) {
		colour += texture(rock_limestone_map, at.zy).rgb * share.x;
	}
	if (share.y > 0.02) {
		colour += texture(rock_limestone_map, at.xz).rgb * share.y;
	}
	if (share.z > 0.02) {
		colour += texture(rock_limestone_map, at.xy).rgb * share.z;
	}
	return colour / max(dot(share, vec3(step(0.02, share.x), step(0.02, share.y),
			step(0.02, share.z))), 0.001);
}

// The limestone's own relief at a spot, from its photograph's normal map on all three planes
// (a whiteout blend), turning a facing in the world.
vec3 limestone_facing(vec3 spot, vec3 normal) {
	if (!rock_limestone_on) {
		return normal;
	}
	vec3 share = limestone_share(normal);
	vec3 at = spot / rock_limestone_scale;
	vec3 bent_x = texture(rock_limestone_normal, at.zy).xyz * 2.0 - 1.0;
	vec3 bent_y = texture(rock_limestone_normal, at.xz).xyz * 2.0 - 1.0;
	vec3 bent_z = texture(rock_limestone_normal, at.xy).xyz * 2.0 - 1.0;
	bent_x.xy *= rock_limestone_bump;
	bent_y.xy *= rock_limestone_bump;
	bent_z.xy *= rock_limestone_bump;
	vec3 on_x = vec3(bent_x.xy + normal.zy, abs(bent_x.z) * normal.x);
	vec3 on_y = vec3(bent_y.xy + normal.xz, abs(bent_y.z) * normal.y);
	vec3 on_z = vec3(bent_z.xy + normal.xy, abs(bent_z.z) * normal.z);
	return normalize(on_x.zyx * share.x + on_y.xzy * share.y + on_z.xyz * share.z);
}

// The pale stone outside the desert, a limestone like the Amalfi coast's: the photograph's
// fractures and beds washed to a warm grey, weathered darker grey in broad patches and down the
// sheer faces, and green with scrub where a ledge faces the sky; the same cracks and knuckles as
// the dark stone on top.
vec3 pale_colour(vec3 spot, vec3 normal, float grain, float crack, float proud, float grit) {
	vec3 photo = rock_limestone_on ? limestone_texture(spot, normal) : vec3(0.78);
	float light = dot(photo, vec3(0.3, 0.59, 0.11));
	vec3 colour = mix(vec3(light), photo, rock_limestone_saturation) * rock_limestone_tint.rgb
			* 1.25;
	vec3 share = rock_share(normal);
	vec2 across = share.x > share.z ? spot.zy : spot.xy;
	vec2 plane = share.y > 0.5 ? spot.xz : across;
	float weathered = noise_slope(plane / 9.0 + 3.7).x * 0.65 + noise_slope(plane / 2.5 + 1.9).x
			* 0.35;
	float streaked = noise_slope(vec2(plane.x / 1.2, plane.y / 9.0) + 8.3).x
			* smoothstep(0.5, 0.2, abs(normal.y));
	float grey = smoothstep(0.45, 0.8, max(weathered, streaked * 0.9)) * rock_limestone_weather_share;
	colour = mix(colour, rock_limestone_weather.rgb * (0.8 + light * 0.4), grey);
	float ledge = smoothstep(0.55, 0.85, normal.y) * smoothstep(0.35, 0.65,
			noise_slope(spot.xz / 3.5 + 2.2).x * 0.7 + noise_slope(spot.xz / 0.9 + 6.1).x * 0.3);
	colour = mix(colour, rock_limestone_ledge.rgb * (0.85 + grain * 0.3),
			ledge * rock_limestone_ledge_share);
	colour *= 1.0 + grit * 0.08;
	colour *= 1.0 - crack * 0.4;
	colour *= 1.0 + clamp(proud * rock_crease, -0.25, 0.15);
	return colour;
}

// The rock's colour at a spot, the dark violet stone and the pale one blended by how pale it is
// there (0 dark, 1 pale), so each is worked out only where it shows.
vec3 rock_colour_of(vec3 spot, vec3 normal, float grain, float crack, float proud, float grit,
		float pale) {
	vec3 dark = pale < 1.0 ? rock_colour(spot, normal, grain, crack, proud, grit) : vec3(0.0);
	vec3 light = pale > 0.0 ? pale_colour(spot, normal, grain, crack, proud, grit) : vec3(0.0);
	return mix(dark, light, pale);
}
