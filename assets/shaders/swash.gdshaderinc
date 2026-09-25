// A wave running up a beach and draining back, shared by the water (how high it stands over a
// spot this instant) and the sand (how freshly a wave has left it), both timed by the sea's own
// clock (`tide_clock`, which WaterBody runs), so a script can time a splash to the same wave.
// Waves come every `period` seconds, a little sooner or later along the shore as `spread` shifts
// their timing, and some run further than others, so they arrive in sets. Needs
// noise.gdshaderinc.

global uniform float tide_clock;

const float SWASH_RISE = 0.18;
const float SWASH_DRAIN = 0.77;
const float SWASH_BELOW = 0.25;

// How many waves have come to a spot: the whole part counts them, the fraction is how far
// through the current one it is.
float swash_phase(vec2 at, float clock, float period, float spread) {
	return clock / period + noise_slope(at * spread).x * 2.0;
}

// How far up the current wave has run, from 0 drained to 1 at its highest: a quick run-up, then a
// slower drain back.
float swash_run(float phase) {
	float part = fract(phase);
	if (part < SWASH_RISE) {
		return smoothstep(0.0, SWASH_RISE, part);
	}
	return clamp(1.0 - (part - SWASH_RISE) / SWASH_DRAIN, 0.0, 1.0);
}

// How strongly the current wave comes in along this stretch of shore.
float swash_strength(vec2 at, float phase) {
	return 0.6 + 0.4 * noise_slope(at / 30.0 + vec2(floor(phase) * 7.31, 3.7)).x;
}

// Where the water stands over a spot this instant: a wave's height above its resting level at the
// top of the run, and a little under it once drained.
float swash_surface(vec2 at, float rest, float height, float phase) {
	return rest + height * (swash_strength(at, phase) * swash_run(phase) - SWASH_BELOW);
}

// How freshly a wave left a spot of sand above the water: 1 the moment it drained away, sinking
// toward 0 over `fade` seconds; 0 where the current wave never reached.
float swash_film(vec2 at, float ground, float rest, float height, float phase, float period,
		float fade) {
	float need = ((ground - rest) / height + SWASH_BELOW) / swash_strength(at, phase);
	if (need <= 0.0 || need >= 1.0) {
		return 0.0;
	}
	float left = SWASH_RISE + SWASH_DRAIN * (1.0 - need);
	float since = (fract(phase) - left) * period;
	return since > 0.0 ? exp(-since / fade) : 0.0;
}

// How a spot of sand above the water was last left by the waves: x how many seconds since the
// water drained off it (very many where no wave reached), y how near the top of that wave's run
// it lies, 0 low on the beach to 1 at the very line the water reached. The wave before the
// current one counts too, so sand the last wave wet stays wet while the next one gathers.
vec2 swash_left(vec2 at, float ground, float rest, float height, float phase, float period) {
	vec2 found = vec2(10000.0, 0.0);
	for (int back = 0; back < 2; back++) {
		float wave = phase - float(back);
		float need = ((ground - rest) / height + SWASH_BELOW) / swash_strength(at, wave);
		if (need <= 0.0 || need >= 1.0) {
			continue;
		}
		float left = SWASH_RISE + SWASH_DRAIN * (1.0 - need);
		float since = (fract(phase) + float(back) - left) * period;
		if (since > 0.0 && since < found.x) {
			found = vec2(since, need);
		}
	}
	return found;
}
