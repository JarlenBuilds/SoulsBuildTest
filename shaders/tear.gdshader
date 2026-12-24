// Reality Tear — a thin, fire-like slit hanging in the air. The wound
// glows and flickers like flame; through it you see ONLY a shifting
// starry expanse (opaque interior — the world does not show through).
// Curved vertices give it a lens-like 3D presence. It sways like smoke
// and turns translucent when the player walks through it.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform float sway_amt : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 c) {
	return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	// Curved lens: push the middle of the slit forward in Z.
	VERTEX.z += (1.0 - abs(UV.x - 0.5) * 2.0) * 0.25;
	// Smoke sway, strongest toward the top; player proximity whips it.
	float lift = clamp(UV.y, 0.0, 1.0);
	float wave = sin(TIME * 0.8 + UV.y * 4.0) * 0.05
		+ sin(TIME * 1.6 + UV.y * 9.0) * 0.025;
	VERTEX.x += (wave + sway_amt * sin(TIME * 3.0 + UV.y * 7.0) * 0.16) * lift;
	VERTEX.z += sway_amt * sin(TIME * 2.2 + UV.y * 5.0) * 0.1 * lift;
}

void fragment() {
	vec2 p = UV - vec2(0.5);
	float yn = p.y * 2.0;
	float t = TIME;

	// Organic wobbled teardrop edge — layered sines, thinner slit.
	float wobble = 0.12 * sin(yn * 9.0 + t * 1.7)
		+ 0.07 * sin(yn * 17.0 - t * 2.6)
		+ 0.05 * sin(yn * 4.0 + t * 0.8);
	float half_w = (0.19 + 0.03 * wobble) * sqrt(max(1.0 - yn * yn, 0.0));
	float edge_dist = (half_w - abs(p.x)) / max(half_w, 0.0001);

	// ---- Starry expanse interior (opaque — no see-through) ----
	// Coordinates swirl slowly around the tear's heart.
	vec2 suv = p * vec2(6.0, 3.2);
	float ang = t * 0.08;
	mat2 rot = mat2(vec2(cos(ang), -sin(ang)), vec2(sin(ang), cos(ang)));
	suv = rot * suv + vec2(t * 0.02, -t * 0.03);
	vec3 col = vec3(0.008, 0.012, 0.04);
	// Nebula haze: hue slowly cycling through the expanse.
	vec3 neb = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + t * 0.12 + suv.y * 1.5);
	col += neb * vec3(0.06, 0.05, 0.11) * (1.0 - abs(yn) * 0.6);
	// Two starfield layers, twinkle and drift with the swirl.
	for (int layer = 0; layer < 2; layer++) {
		vec2 s = suv * (1.0 + float(layer) * 0.7) + vec2(float(layer) * 3.1, t * 0.015);
		vec2 cell = floor(s);
		float h = hash(cell + float(layer) * 17.0);
		vec2 sp = vec2(fract(h * 93.9898), fract(h * 47.4321));
		float star = step(0.87, h);
		float d = length(s - (cell + sp));
		float tw = 0.5 + 0.5 * sin(t * (1.0 + h * 3.0) + h * 40.0);
		col += star * smoothstep(0.35, 0.0, d) * tw * (0.8 + float(layer) * 0.6)
			* vec3(0.85, 0.9, 1.15);
	}

	// ---- Fire-like rim: flickering flame tongues licking the edge ----
	float flame_noise = sin(yn * 12.0 + t * 4.5) * 0.45
		+ sin(yn * 23.0 - t * 6.0) * 0.3
		+ sin(yn * 5.0 + t * 2.2) * 0.25;
	float rim = 1.0 - smoothstep(0.0, 0.30 + flame_noise * 0.07, edge_dist);
	vec3 fire = mix(vec3(1.0, 0.5, 0.18), vec3(0.85, 0.25, 1.0),
		0.5 + 0.5 * sin(yn * 1.5 + t * 0.6));
	col += rim * fire * (1.0 + flame_noise * 0.5);
	// Rising smoke-streak highlights just inside the rim.
	float streak = sin(yn * 30.0 + t * 3.0) * 0.5 + 0.5;
	col += rim * streak * vec3(0.10, 0.08, 0.14);
	// Hot white edge line at the very lip of the tear.
	col += (1.0 - smoothstep(0.0, 0.07, edge_dist)) * vec3(1.3, 1.15, 1.0);

	// ---- Frayed edges: torn threads of reality trailing off the slit ----
	float fray_zone = (abs(p.x) - half_w) / max(half_w, 0.0001);
	float threads = sin(yn * 34.0 + t * 1.5) * sin(yn * 6.0 - t * 0.9);
	float fray = (1.0 - smoothstep(0.0, 1.1, fray_zone))
		* step(0.45, threads) * (1.0 - abs(yn)) * 0.5;

	// ---- Alpha: opaque inside, flame rim, frayed wisps at the border;
	// pass-through transparency. Nothing renders beyond the fray. ----
	float inside = smoothstep(-0.04, 0.13, edge_dist);
	float alpha = inside + rim * 0.65 + fray * (0.4 + 0.3 * flame_noise);
	alpha *= 1.0 - sway_amt * 0.6;
	ALBEDO = col + vec3(0.2, 0.1, 0.25) * fray;
	EMISSION = col * 1.15;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
