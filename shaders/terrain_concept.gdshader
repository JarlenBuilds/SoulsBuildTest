// Terrain concept boards (QUEUE item 3) — one shader, four candidate
// ground treatments for the deep-forest floor. World-space value noise
// only (no UV.x-dependent output — compat/llvmpipe trap). Displacement
// is mesh-side (probe_terrain_concepts.gd mirrors these constants).
//
// variant 0 = A: wet mire + rust leaf litter + dark water pools
// variant 1 = B: mud with grey-blue rock outcrops + root streaks
// variant 2 = C: deep green-black moss carpet + peeping stones
// variant 3 = D: cart-rut track — mud road, grass verges, water ruts
shader_type spatial;

uniform int variant = 0;
uniform vec3 base_color : source_color = vec3(0.13, 0.09, 0.05);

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

// Cart-rut track centerline x as a function of world z (must mirror GDScript).
float track_x(float z) {
	return 6.0 * sin(z * 0.05) + 2.5 * sin(z * 0.13 + 1.7);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = world_pos.xz;
	// Two-octave breakup (llvmpipe budget).
	float n = vnoise(wp * 0.35) * 0.6 + vnoise(wp * 1.3) * 0.4;
	vec3 col = base_color * (0.6 + 0.55 * n);
	float rough = 0.95;
	float spec = 0.0;

	if (variant == 0) {
		// A — mire + leaf litter: rust/ochre speckle, pooled black water.
		float litter = vnoise(wp * 3.1) * 0.6 + vnoise(wp * 7.7) * 0.4;
		col = mix(col, vec3(0.38, 0.22, 0.07), smoothstep(0.52, 0.75, litter));
		col = mix(col, vec3(0.20, 0.10, 0.035), smoothstep(0.42, 0.30, litter) * 0.5);
		float pool = smoothstep(0.55, 0.75, vnoise(wp * 0.07 + vec2(13.0, 7.0)));
		col = mix(col, col * 0.35 + vec3(0.02, 0.03, 0.045), pool);
		rough = mix(0.95, 0.25, pool);
		spec = pool * 0.4;
	} else if (variant == 1) {
		// B — rock & root: grey-blue stone shelves, brown root ridges.
		float rock = vnoise(wp * 0.13 + vec2(5.0, 9.0));
		col = mix(col, vec3(0.13, 0.17, 0.25) * (0.8 + 0.5 * n), smoothstep(0.45, 0.62, rock));
		float rn = vnoise(wp * vec2(0.5, 0.12) + vec2(3.0, 0.0));
		float root = 1.0 - smoothstep(0.02, 0.07, abs(rn - 0.5));
		col = mix(col, vec3(0.17, 0.11, 0.06), root * 0.9);
		rough = mix(rough, 0.9, smoothstep(0.62, 0.72, rock));
	} else if (variant == 2) {
		// C — moss carpet: green-black fuzz, damp hollows, sparse stones.
		// VERIFICATION FIX (Dec 25): the board's broad black areas were NOT
		// missing coverage — this albedo floor (0.055 * 0.65) plus the near-
		// black hollow mix (0.03) crushed to <RGB 30 across ~77% of the
		// concept frame and 100% under real gameplay lighting (ambient
		// 0.10@1.0 + moon 0.35). Raised the moss into the in-game-readable
		// band (cf. ground_mud 0.14-0.25 albedo, which reads fine in
		// playtests) while keeping the hue green-black and the hollows a
		// DARKENING + hue shift instead of a near-black floor.
		col = vec3(0.30, 0.42, 0.20) * (0.62 + 0.78 * n);
		// Damp hollows: the Dec 25 black-area complaint traced to these —
		// they were ~11 m-wide near-black patches. Now fewer (higher
		// threshold), only a moderate darkening + hue shift, and they get
		// a wet sheen (rough drop + specular) so they glint in moonlight
		// instead of reading as empty black.
		float hollow = smoothstep(0.68, 0.9, vnoise(wp * 0.09 + vec2(21.0, 3.0)));
		col = mix(col, vec3(0.17, 0.24, 0.14), hollow * 0.55);
		float fuzz = vnoise(wp * 9.0) * 0.5 + vnoise(wp * 18.0) * 0.5;
		col *= 0.8 + 0.45 * fuzz;
		float stone = smoothstep(0.74, 0.82, vnoise(wp * 0.22 + vec2(11.0, 4.0)));
		col = mix(col, vec3(0.28, 0.27, 0.26) * (0.8 + 0.4 * n), stone);
		rough = mix(0.98, 0.45, hollow * 0.6);
		spec = hollow * 0.35;
		// Shader-side readability floor: gameplay ambient is very low
		// (0.10 @ energy 1.0), so a pure-lit albedo crushes to <RGB 30 no
		// matter how bright the pigment. A dim self-lit term (35% of
		// albedo) keeps fuzz/relief/hollow variation readable in deep
		// shade WITHOUT touching scene lighting — the mood stays night.
		EMISSION = col * 0.35;
	} else {
		// D — cart-rut track: grass verges, twin water-filled ruts.
		float dx = wp.x - track_x(wp.y);
		float verge = smoothstep(2.2, 3.8, abs(dx));
		vec3 grass = vec3(0.075, 0.16, 0.05) * (0.6 + 0.7 * n);
		col = mix(col, grass, verge);
		// worn, paler mud on the crown between the ruts
		col = mix(col, vec3(0.26, 0.19, 0.12), (1.0 - smoothstep(0.9, 2.0, abs(dx))) * 0.65);
		float rut_l = 1.0 - smoothstep(0.3, 0.75, abs(dx + 1.35));
		float rut_r = 1.0 - smoothstep(0.3, 0.75, abs(dx - 1.35));
		float rut = max(rut_l, rut_r);
		float wet = smoothstep(0.4, 0.8, vnoise(wp * 0.5 + vec2(7.0, 2.0)));
		col = mix(col, vec3(0.06, 0.11, 0.17), rut * (0.4 + 0.6 * wet));
		rough = mix(rough, 0.15, rut);
		spec = rut * 0.8;
	}

	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
