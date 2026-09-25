// Brushwork: the sand looks as if the god of the land had swept the dunes into shape with a
// brush. The dunes keep their own shape (the terrain's); what the brush leaves is on their
// surface, the way a stiff brush drawn through fine sand leaves it: its bristles' marks, fine
// parallel grooves gathered in bundles, running along each sweep. A sweep follows the form it
// shaped (along a dune's contours, or the wind's ripples on the flat), overlaps the sweeps round
// it and softly takes over from them, and breaks up where the brush ran dry. There is no paint and
// no body of paint: only grooves in the sand, drawn by the light that rakes across them, so feet
// press into them like any sand. The light on the sand falls in a few soft values, and shadows'
// edges are broken by the marks. It is all scaled by `brushwork`, a global the look toggle sets,
// 0 for plain sand and 1 for brushed.
// Needs noise.gdshaderinc.

global uniform float brushwork;

// One sweep's bristle marks at a spot of it: `across` metres from its middle line, `along` it (-1
// where the brush came down to 1 where it lifted), its `luck`, the marks `spacing` metres apart:
// how deep a groove the spot lies in (x, -1 to 1) and how fast that depth changes across the sweep
// (y, per metre). The grooves wander a little along the sweep, gather in bundles, fade toward its
// ends and break up where the brush ran dry, more toward its end; finer than a pixel (`fine`, 0 to
// 1) only the bundles' broad streaks are left.
vec2 bristle_groove(float across, float along, float luck, float spacing, float fine) {
	float wander = sin(along * 2.3 + luck * 17.0) * spacing * 1.5;
	float place = (across + wander) / spacing;
	float bundle = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(place / 6.7 + luck * 13.0), 1.5);
	float streak = noise_slope(vec2(place / 3.0 + luck * 21.0, along * 1.6 + luck * 5.0)).x;
	float thirst = 0.25 + 0.45 * smoothstep(-0.2, 1.0, along);
	float dry = smoothstep(thirst, thirst + 0.25, streak);
	float strength = bundle * dry;
	float fine_groove = sin(place * TAU) * fine;
	float broad = sin(place / 6.7 * TAU + luck * 3.0);
	float depth = (fine_groove * 0.7 + broad * 0.3) * strength;
	float rate = (cos(place * TAU) * TAU * fine * 0.7 + cos(place / 6.7 * TAU + luck * 3.0)
			* TAU / 6.7 * 0.3) * strength / spacing;
	return vec2(depth, rate);
}

// The brush's marks over a plane: sweeps `size` metres long by wide, one to each cell of a grid
// half a sweep long, off its middle by its luck, laid along `way` (a unit on the plane, the form's
// way there) turned a little their own way, overlapping; the last laid takes over from those under
// it softly across its edges and ends. Each sweep's bristles are their own distance apart, between
// `spacing.x` and `spacing.y` metres. What the marks say at a spot: how deep a groove it lies in
// (x, -1 to 1) and the slope of the grooves across the plane (yz, per metre); the fine grooves
// fade where they would be finer than a pixel, leaving the sweeps' broad streaks.
vec3 brush_marks(vec2 at, vec2 way, vec2 size, vec2 spacing, float footprint) {
	if (brushwork <= 0.0) {
		return vec3(0.0);
	}
	float span = size.x * 0.5;
	vec2 half_size = size * 0.5;
	vec2 cell = floor(at / span);
	vec2 side = vec2(-way.y, way.x);
	vec3 marks = vec3(0.0);
	float left = 1.0;
	float taken = 2.0;
	for (int layer = 0; layer < 2; layer++) {
		float best = -1.0;
		vec4 found = vec4(0.0);
		vec2 found_side = side;
		for (int row = -1; row <= 1; row++) {
			for (int column = -1; column <= 1; column++) {
				vec2 id = cell + vec2(float(column), float(row));
				vec2 more = hash22(id + 4.1);
				if (more.y <= best || more.y >= taken) {
					continue;
				}
				vec2 luck = hash22(id + 17.3);
				vec2 off = at - (id + 0.5 + (luck - 0.5) * 0.7) * span;
				vec2 heading = normalize(way + side * (more.x - 0.5) * 0.35);
				float along = dot(off, heading) / half_size.x;
				if (abs(along) >= 1.0) {
					continue;
				}
				vec2 across_way = vec2(-heading.y, heading.x);
				float across = dot(off, across_way);
				float reach = half_size.y * mix(0.45, 1.0, sqrt(1.0 - along * along));
				if (abs(across) >= reach) {
					continue;
				}
				float cover = (1.0 - smoothstep(0.55, 1.0, abs(across) / reach))
						* (1.0 - smoothstep(0.6, 1.0, abs(along)));
				best = more.y;
				found = vec4(across, along, luck.x, cover);
				found_side = across_way;
			}
		}
		if (best < 0.0) {
			break;
		}
		float gap = mix(spacing.x, spacing.y, fract(found.z * 7.13));
		float fine = 1.0 - smoothstep(gap * 0.25, gap * 0.6, footprint);
		vec2 groove = bristle_groove(found.x, found.y, found.z, gap, fine);
		float broad_fine = 1.0 - smoothstep(gap * 1.5, gap * 4.0, footprint);
		float weight = found.w * left * broad_fine;
		marks += vec3(groove.x, found_side * groove.y) * weight;
		left *= 1.0 - found.w;
		taken = best;
		if (left < 0.05) {
			break;
		}
	}
	return marks;
}

// A warp for reading a map of what covers the ground, in metres: laid over the map before it is
// read, it turns the edge between one cover and the next into the ragged edge of a brushed patch
// (after the painterly terrain a Godot user shared, whose splat map is read through noise).
vec2 brush_warp(vec2 at, float reach) {
	return (vec2(noise_slope(at / 1.7 + 3.3).x, noise_slope(at / 1.7 + 8.1).x) - 0.5) * 2.0
			* reach * brushwork;
}

// How much light a painted surface takes, from the light it would take smoothly (0 to 1): the
// light stepped into a few soft values, the edges between them broken by the marks (`broken`, -1
// to 1), mixed over the smooth light as far as `bands` and the brushwork say.
float brush_light(float lit, float broken, float bands) {
	float shifted = lit + broken * 0.07;
	float stepped = smoothstep(0.12, 0.22, shifted) * 0.42 + smoothstep(0.48, 0.6, shifted)
			* 0.58;
	return mix(lit, stepped, bands * brushwork);
}

// A shadow's edge broken by the marks: the light a spot keeps under a shadow (the renderer's
// attenuation, 0 to 1), pushed to all or nothing along a ragged line.
float brush_shadow(float attenuation, float broken) {
	float ragged = smoothstep(0.38, 0.62, attenuation + broken * 0.22);
	return mix(attenuation, ragged, brushwork);
}
