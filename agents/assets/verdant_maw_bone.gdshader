shader_type spatial;

uniform int surface_mode = 0; // 0=mossy skull bone, 1=cliff rock, 2=road, 3=bloodfalls
uniform float moss_amount = 0.65;
uniform float blood_stain_y = -6.0;
uniform vec3 fog_color : source_color = vec3(0.09, 0.25, 0.21);
uniform float fog_density = 0.0045;
uniform float mist_height = -14.0;
uniform float mist_strength = 0.72;
uniform float bone_warmth = 0.45;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec3 x = vec3(1.0, 0.0, 0.0);
	vec3 y = vec3(0.0, 1.0, 0.0);
	vec3 z = vec3(0.0, 0.0, 1.0);
	return mix(
		mix(mix(hash3(i), hash3(i + x), f.x), mix(hash3(i + y), hash3(i + x + y), f.x), f.y),
		mix(mix(hash3(i + z), hash3(i + x + z), f.x), mix(hash3(i + y + z), hash3(i + x + y + z), f.x), f.y),
		f.z
	);
}

void fragment() {
	float up = clamp(wnrm.y, -1.0, 1.0);
	float n_big = noise3(wpos * 0.075);
	float n_med = noise3(wpos * 0.34);
	float n_fine = noise3(wpos * 1.45);
	float strata = noise3(vec3(wpos.x * 0.09, wpos.y * 0.46 + n_big * 1.5, wpos.z * 0.09));
	float crack = 1.0 - smoothstep(0.008, 0.055, abs(strata - 0.5));
	float micro_crack = 1.0 - smoothstep(0.008, 0.04, abs(n_med - 0.5));

	vec3 col = vec3(0.45);
	float rough = 0.88;
	vec3 emis = vec3(0.0);
	float fog_scale = 1.0;
	float relief = n_big * 0.24 + n_med * 0.07 + n_fine * 0.02 - crack * 0.14 - micro_crack * 0.04;

	if (surface_mode == 0) {
		// Ancient weathered skull bone (high-contrast ivory/ochre) + lush emerald-olive moss carpet
		vec3 bone_pale = mix(vec3(0.74, 0.72, 0.65), vec3(0.82, 0.73, 0.59), bone_warmth);
		vec3 bone_dark = vec3(0.22, 0.22, 0.20);
		vec3 bone = mix(bone_dark, bone_pale, clamp(0.50 + 0.36 * n_big + 0.18 * n_med - 0.38 * crack - 0.16 * micro_crack, 0.0, 1.0));
		float streak = noise3(vec3(wpos.x * 0.38, wpos.y * 0.055, wpos.z * 0.38));
		bone *= 0.78 + 0.30 * streak;

		// Lush emerald-olive moss on upward-facing shelves and pockets
		float moss_mask = smoothstep(0.32, 0.70, up + (n_big - 0.46) * 0.55 + (n_med - 0.5) * 0.28 + (moss_amount - 0.58));
		vec3 moss_deep = vec3(0.07, 0.19, 0.09);
		vec3 moss_bright = vec3(0.27, 0.45, 0.18);
		vec3 moss = mix(moss_deep, moss_bright, clamp(n_med * 0.68 + n_fine * 0.45, 0.0, 1.0));

		col = mix(bone, moss, moss_mask);

		// Deep arterial blood staining around the teeth and jaw
		float stain_band = (1.0 - smoothstep(blood_stain_y - 7.0, blood_stain_y + 4.5, wpos.y)) * smoothstep(0.34, 0.70, streak);
		col = mix(col, vec3(0.34, 0.025, 0.028), stain_band * 0.78);
		rough = mix(0.76, 0.96, moss_mask) - stain_band * 0.40;
	} else if (surface_mode == 1) {
		// Dark wet basalt/slate mountain cliffs + mossy ledges
		vec3 rock_a = vec3(0.11, 0.15, 0.16);
		vec3 rock_b = vec3(0.24, 0.27, 0.24);
		vec3 rock = mix(rock_a, rock_b, strata) * (0.70 + 0.38 * n_med - 0.34 * crack);
		float moss_mask = smoothstep(0.42, 0.76, up + (n_big - 0.48) * 0.50 + (moss_amount - 0.60) * 0.5);
		vec3 moss = mix(vec3(0.07, 0.18, 0.09), vec3(0.22, 0.36, 0.15), n_med);
		col = mix(rock, moss, moss_mask);
		rough = 0.86;
	} else if (surface_mode == 2) {
		// Winding mountainside arrival road: readable worn stone & damp ochre earth track + mossy shoulders
		vec3 earth = vec3(0.28, 0.25, 0.20);
		vec3 flagstone = vec3(0.48, 0.46, 0.40);
		float cobble = smoothstep(0.38, 0.72, n_med * 0.65 + n_fine * 0.55);
		col = mix(earth, flagstone, cobble) * (0.85 + 0.25 * n_big - 0.22 * micro_crack);
		float edge_moss = smoothstep(0.58, 0.88, n_big + (1.0 - cobble) * 0.35);
		col = mix(col, vec3(0.16, 0.29, 0.13), edge_moss * 0.42);
		rough = 0.68;
	} else {
		// Bloodfalls: bold cascading arterial crimson ribbons with bright wet scarlet foam threads
		float flow = noise3(vec3(wpos.x * 0.48, wpos.y * 0.11, wpos.z * 0.48));
		float thread = noise3(vec3(wpos.x * 1.45, wpos.y * 0.22, wpos.z * 1.45));
		vec3 blood_deep = vec3(0.38, 0.015, 0.020);
		vec3 blood_bright = vec3(0.88, 0.065, 0.055);
		vec3 foam_rose = vec3(0.98, 0.32, 0.26);
		col = mix(blood_deep, blood_bright, smoothstep(0.20, 0.75, flow));
		float crest = smoothstep(0.60, 0.86, thread * 0.65 + flow * 0.55);
		col = mix(col, foam_rose, crest * 0.62);
		emis = mix(vec3(0.24, 0.012, 0.016), vec3(0.62, 0.075, 0.065), crest);
		rough = 0.18;
		fog_scale = 0.28;
		relief = flow * 0.08 + thread * 0.025;
	}

	// Procedural bump normal
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy, NORMAL);
	vec3 b = cross(NORMAL, dx);
	float det = dot(dx, a);
	NORMAL = normalize(NORMAL - sign(det) * (a * dFdx(relief) + b * dFdy(relief)) / max(abs(det), 0.0000001));

	// World-space emerald atmospheric perspective + low chasm mist
	float dist = length(CAMERA_POSITION_WORLD - wpos);
	float dist_fog = 1.0 - exp(-dist * fog_density);
	float low_mist = (1.0 - smoothstep(mist_height - 14.0, mist_height + 20.0, wpos.y)) * mist_strength * smoothstep(16.0, 95.0, dist);
	float total_fog = clamp(max(dist_fog * 0.78, low_mist), 0.0, 0.86) * fog_scale;

	ALBEDO = mix(col, fog_color * 1.15, total_fog * 0.52);
	EMISSION = emis + fog_color * total_fog * 0.62;
	ROUGHNESS = clamp(rough, 0.15, 0.98);
}
