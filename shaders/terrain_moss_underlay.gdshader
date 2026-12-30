// TERRAIN BASE UNDERLAY — Moss Carpet (Jarlen-approved corrected-after
// brightness, Dec 25 2026 — see agents/DESIGN.md "TERRAIN DIRECTION").
//
// ROLE: this is the BASE layer of the forest floor. It sits at the
// LIGHTER, in-game-readable level Jarlen approved in the
// corrected_after_*.png verification pair. The dark forest mood does NOT
// come from here — it comes from EXTERNAL layers stacked on top (scene
// lighting control, fog, canopy shadows, texture/detail overlays).
// Never crush this shader's own brightness to chase darkness; raise or
// lower the scene instead.
//
// Extracted verbatim from terrain_concept.gdshader variant 2 (the exact
// look Jarlen approved) minus the concept multi-variant scaffolding, so
// the production material cannot drift from the approved reference.
// World-space value noise only (no UV.x-dependent output — llvmpipe
// trap). Displacement is mesh-side; probe_terrain_base.gd mirrors these
// constants.
shader_type spatial;

uniform vec3 moss_tint : source_color = vec3(0.30, 0.42, 0.20);

uniform bool forest_wear = false;
uniform bool forest_detail = true;
varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = world_pos.xz;
	// Two-octave breakup (llvmpipe budget).
	float n = vnoise(wp * 0.35) * 0.6 + vnoise(wp * 1.3) * 0.4;

	// Moss carpet at the approved readable band (0.30/0.42/0.20 albedo,
	// cf. ground_mud 0.14-0.25 which reads fine in playtests).
	vec3 col = moss_tint * (0.62 + 0.78 * n);
	// Damp hollows: FEWER (high threshold), moderate darkening + hue
	// shift + wet sheen so they glint in moonlight instead of reading
	// as empty black patches (the Dec 25 black-area complaint).
	float hollow = smoothstep(0.68, 0.9, vnoise(wp * 0.09 + vec2(21.0, 3.0)));
	col = mix(col, vec3(0.17, 0.24, 0.14), hollow * 0.55);
	// Moss fuzz.
	float fuzz = vnoise(wp * 9.0) * 0.5 + vnoise(wp * 18.0) * 0.5;
	col *= 0.8 + 0.45 * fuzz;
	// Sparse peeping stones.
	float stone = smoothstep(0.74, 0.82, vnoise(wp * 0.22 + vec2(11.0, 4.0)));
	col = mix(col, vec3(0.28, 0.27, 0.26) * (0.8 + 0.4 * n), stone);

	float rough = mix(0.98, 0.45, hollow * 0.6);
	float spec = hollow * 0.35;
	// Optional map overlay: vertex red carries path wear, green local relief.
	if (forest_wear) {
		float wear = clamp(COLOR.r + COLOR.r * (1.0 - COLOR.r) * (fuzz - 0.5) * 2.4, 0.0, 1.0);
		vec3 loam = mix(vec3(0.18, 0.115, 0.08), vec3(0.42, 0.32, 0.21), n);
		col = mix(col, loam * (0.6 + 0.8 * fuzz), wear * (1.0 - stone * 0.65));
		rough = mix(rough, 0.42 + 0.5 * COLOR.g, wear);
		spec = mix(spec, 0.24, wear);
		if (forest_detail) {
			// Irregular patches of rusty duff on the shoulders, cool silty
			// washes on low ground. Rotate away from the base noise grid.
			vec2 q = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * wp;
			float patchiness = vnoise(q * vec2(0.58, 1.15) + vec2(n, COLOR.g) * 1.7);
			float edge = 4.0 * wear * (1.0 - wear);
			float duff = smoothstep(0.57, 0.83, patchiness + (fuzz - 0.5) * 0.68);
			col = mix(col, vec3(0.39, 0.205, 0.085) * (0.48 + fuzz), duff * (0.32 + 0.54 * edge));
			float silt = wear * (1.0 - smoothstep(0.22, 0.52, patchiness + 0.36 * COLOR.g + 0.25 * (fuzz - 0.5)));
			col = mix(col, vec3(0.18, 0.16, 0.14) * (0.76 + 0.44 * n), silt);
			rough = mix(rough, 0.28, silt);
			// Filter out grit before it can shimmer at grazing angles.
			float near_weight = 1.0 - smoothstep(0.018, 0.075, length(fwidth(wp)));
			float grit = vnoise(q * 32.7 + vec2(fuzz, n));
			float chips = smoothstep(0.73, 0.87, grit) * smoothstep(0.36, 0.68, patchiness);
			col *= 1.0 + near_weight * (grit - 0.5) * 0.62;
			col = mix(col, vec3(0.49, 0.425, 0.33), chips * near_weight * 0.83);
		}
	}

	// Readability floor: gameplay ambient is very low (0.10 @ energy
	// 1.0), so a pure-lit albedo crushes to <RGB 30 no matter how bright
	// the pigment. A dim self-lit term (35% of albedo) keeps
	// fuzz/relief/hollow variation readable in deep shade WITHOUT
	// touching scene lighting — the mood stays night.
	// If this ever reads glowy on Jarlen's screen, THIS 0.35 is the knob.
	EMISSION = col * 0.35;

	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
