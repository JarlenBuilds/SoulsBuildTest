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
	// Thinner teardrop: narrow slit, pointed tips.
	float half_w = 0.20 * sqrt(max(1.0 - yn * yn, 0.0));
	float edge_dist = (half_w - abs(p.x)) / max(half_w, 0.0001);
	float t = TIME;

	// ---- Starry expanse interior (opaque — no see-through) ----
	vec2 duv = UV * vec2(4.0, 9.0);
	duv += vec2(t * 0.02, -t * 0.05);  // slow parallax drift
	vec3 col = vec3(0.01, 0.015, 0.05);
	// Two starfield layers for depth.
	for (int layer = 0; layer < 2; layer++) {
		float speed = 0.03 + float(layer) * 0.05;
		vec2 s = duv * (1.0 + float(layer) * 0.8) + vec2(t * speed, -t * speed * 0.5);
		vec2 cell = floor(s);
		float h = hash(cell + float(layer) * 17.0);
		vec2 sp = vec2(fract(h * 93.9898), fract(h * 47.4321));
		float star = step(0.88, h);
		float d = length(s - (cell + sp));
		float tw = 0.5 + 0.5 * sin(t * (1.0 + h * 3.0) + h * 40.0);
		col += star * smoothstep(0.4, 0.0, d) * tw * (0.7 + float(layer) * 0.5)
			* vec3(0.85, 0.9, 1.1);
	}
	// Faint nebula hue shift — the expanse slowly changes color.
	vec3 neb = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + t * 0.15 + UV.y * 2.0);
	col += neb * vec3(0.05, 0.04, 0.10) * (1.0 - abs(yn));

	// ---- Fire-like rim: flickering tongues of flame along the edge ----
	float flame_noise = sin(UV.y * 22.0 + t * 4.0) * 0.5
		+ sin(UV.y * 47.0 - t * 6.5) * 0.3
		+ sin(UV.y * 13.0 + t * 2.0) * 0.2;
	float rim = 1.0 - smoothstep(0.0, 0.35 + flame_noise * 0.08, edge_dist);
	vec3 fire = mix(vec3(1.0, 0.45, 0.15), vec3(0.9, 0.2, 1.0),
		0.5 + 0.5 * sin(UV.y * 3.0 + t * 0.7));
	col += rim * fire * (1.1 + flame_noise * 0.4);
	// Hot white edge line.
	col += (1.0 - smoothstep(0.0, 0.08, edge_dist)) * vec3(1.2, 1.1, 1.0);

	// ---- Alpha: opaque inside, soft flame edge; player pass-through ----
	// makes the whole tear translucent (sway_amt drives it).
	float inside = smoothstep(-0.05, 0.15, edge_dist);
	float alpha = inside + rim * 0.6;
	alpha *= 1.0 - sway_amt * 0.65;
	ALBEDO = col;
	EMISSION = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
