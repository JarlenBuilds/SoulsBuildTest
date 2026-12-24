// Reality Tear — the Rylm2 reference: a tall jagged shard torn out of
// the air, its rim burning molten gold-orange, its interior a swirling
// spiral galaxy (indigo/pink/cyan nebula, bright core, stars). A ribbon
// of light pours from the shard's lower point toward the pool on the
// floor below (tear_pool.gdshader draws the pool). It sways like smoke
// and turns translucent when the player walks through it.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform float sway_amt : hint_range(0.0, 1.0) = 0.0;
// Fragments dim their galactic core so they don't read as flashbulbs.
uniform float core_amt : hint_range(0.0, 1.0) = 1.0;

float hash(vec2 c) {
	return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
}

float vnoise(vec2 c) {
	vec2 i = floor(c);
	vec2 f = fract(c);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	// Curved lens: push the middle of the shard forward in Z.
	VERTEX.z += (1.0 - abs(UV.x - 0.5) * 2.0) * 0.3;
	// Smoke sway, strongest toward the top; player proximity whips it.
	float lift = clamp(UV.y, 0.0, 1.0);
	float wave = sin(TIME * 0.8 + UV.y * 4.0) * 0.05
		+ sin(TIME * 1.6 + UV.y * 9.0) * 0.025;
	VERTEX.x += (wave + sway_amt * sin(TIME * 3.0 + UV.y * 7.0) * 0.16) * lift;
	VERTEX.z += sway_amt * sin(TIME * 2.2 + UV.y * 5.0) * 0.1 * lift;
}

void fragment() {
	vec2 p = UV - vec2(0.5);
	float t = TIME;
	// Height-unit space: x scaled by mesh aspect (2.4 x 4.0).
	vec2 q = vec2(p.x * 0.6, p.y * 2.0);
	float r = length(q);
	float ang = atan(q.y, q.x);
	float yn = p.y * 2.0; // -1 bottom .. 1 top

	// ---- Shard silhouette: tall kite + starburst spikes ----
	// Kite: vertical diamond, half-width 0.26, half-height 0.92.
	float kite = 1.0 / (abs(q.x) / 0.26 + abs(q.y) / 0.92);
	// Spikes: a fixed ring of sharp angular pulses.
	float spikes = 0.0;
	for (int i = 0; i < 6; i++) {
		float fi = float(i);
		float a = fi * 1.047 + 0.35 + fi * 0.13; // irregular spacing
		float n = 14.0 + fi * 3.0;              // spike sharpness
		float amp = 0.30 + 0.28 * hash(vec2(fi, 7.0));
		float pulse = pow(max(cos((ang - a) * n * 0.5), 0.0), 10.0);
		spikes += amp * pulse;
	}
	// Jagged crawl along the edge so it never sits still.
	float jag = 0.05 * sin(ang * 9.0 + t * 1.9)
		+ 0.03 * sin(ang * 23.0 - t * 3.1)
		+ 0.04 * vnoise(vec2(ang * 4.0, t * 0.4));
	float r_max = kite * (1.0 + spikes) + jag;
	float edge = (r_max - r) / max(r_max, 0.0001); // >0 inside

	// ---- Interior: swirling spiral galaxy ----
	float spin = ang + log(max(r, 0.03)) * 2.6 + t * 0.13;
	float arms = sin(spin * 2.0) * 0.5 + 0.5;
	float neb = vnoise(vec2(spin * 2.2, r * 5.0 - t * 0.10)) * 0.7
		+ vnoise(vec2(spin * 5.0, r * 9.0 + t * 0.06)) * 0.3;
	vec3 col = vec3(0.035, 0.02, 0.10);
	// Spiral arms: magenta-pink and indigo-cyan interleaved. The galaxy
	// must fill the WHOLE shard, not just the core (reference rylm2).
	vec3 arm_col = mix(vec3(0.62, 0.22, 0.80), vec3(0.18, 0.46, 0.92), arms);
	col += arm_col * (0.35 + neb * 0.85) * max(0.55 - r * 0.28, 0.18);
	// Bright white-gold galactic core.
	col += vec3(1.0, 0.92, 0.78) * exp(-r * 8.5) * 1.15 * core_amt;
	// Starfield specks, twinkling — fine cells so stars stay specks
	// (coarse polar cells balloon into flashbulb blobs near the core).
	for (int layer = 0; layer < 2; layer++) {
		vec2 s = vec2(spin * 14.0 + float(layer) * 9.1, r * 26.0 + float(layer) * 4.3);
		vec2 cell = floor(s);
		float h = hash(cell + float(layer) * 31.0);
		vec2 sp = vec2(fract(h * 93.9898), fract(h * 47.4321));
		float star = step(0.93, h);
		float d = length(s - (cell + sp));
		float tw = 0.5 + 0.5 * sin(t * (1.0 + h * 3.0) + h * 40.0);
		col += star * smoothstep(0.12, 0.0, d) * tw * 0.7 * vec3(0.85, 0.9, 1.15);
	}

	// ---- Molten rim: white-hot lip -> gold -> orange -> deep red ----
	float flick = sin(ang * 11.0 + t * 4.5) * 0.35
		+ sin(ang * 27.0 - t * 6.0) * 0.25
		+ vnoise(vec2(ang * 6.0, t * 1.2)) * 0.4;
	// Band around the silhouette edge: peaks at edge==0, fades BOTH
	// inward and outward (abs(edge)) — without abs() every texel
	// outside the shard reads as rim and paints the whole quad fire.
	float rim_band = (1.0 - smoothstep(0.0, 0.55 + flick * 0.08, abs(edge)))
		* (0.75 + 0.25 * flick);
	vec3 fire = mix(vec3(1.3, 0.60, 0.14), vec3(1.25, 0.92, 0.42),
		1.0 - rim_band * 0.6);
	// White-hot at the very lip only (|edge| near 0).
	float lip = 1.0 - smoothstep(0.0, 0.06, abs(edge));
	fire = mix(fire, vec3(1.25, 1.1, 0.95), lip * 0.8);
	// Fire tint applies mainly INSIDE the silhouette; outside, only the
	// narrow burning band shows (guarded by alpha below).
	float inside = smoothstep(-0.05, 0.12, edge);
	col = mix(col, fire, clamp(rim_band * 1.6, 0.0, 1.0) * inside);
	// Embers: tiny sparks hugging the lip (|edge| < 0.10) — anything
	// looser lights the whole galaxy face like flashbulbs.
	float ember_cell = hash(floor(vec2(ang * 60.0, t * 3.0)) + 5.0);
	float ember = step(0.88, ember_cell)
		* (1.0 - smoothstep(0.0, 0.10, abs(edge)));
	col += ember * vec3(1.25, 0.6, 0.16) * 0.9;

	// ---- Light ribbon: pours from the shard's lower point downward ----
	float ribbon_w = 0.055 + 0.02 * sin(t * 2.0 + yn * 3.0);
	float ribbon = smoothstep(ribbon_w, 0.0, abs(q.x))
		* smoothstep(-0.95, -1.15, q.y)   // BELOW the shard's tip only
		* (0.85 + 0.15 * sin(t * 3.0 + q.y * 8.0));
	col += ribbon * vec3(0.65, 0.85, 1.1) * 0.9;

	// ---- Alpha: opaque shard, molten rim band, ribbon; pass-through
	// when the player is walking through ----
	float alpha = max(inside, rim_band * 0.85);
	alpha = max(alpha, ribbon);
	// Faint frayed wisps just outside the silhouette.
	float fray = (1.0 - smoothstep(0.0, 0.5, -edge))
		* step(0.5, sin(ang * 30.0 + t * 1.5)) * 0.18;
	alpha = max(alpha, fray * inside * 0.0 + fray);
	alpha *= 1.0 - sway_amt * 0.6;
	// Outside the silhouette, the narrow band still burns (the rim's
	// outer half) — without this the burning edge renders dark.
	col += fire * clamp(rim_band * 1.1, 0.0, 1.0) * (1.0 - inside)
		* step(-0.45, edge);
	ALBEDO = col;
	EMISSION = col * 1.2;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
