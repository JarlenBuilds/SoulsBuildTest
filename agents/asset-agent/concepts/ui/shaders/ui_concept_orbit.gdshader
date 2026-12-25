// CONCEPT (UI direction C) — Celestial card: dark stone base, two faint
// elliptical orbit lines, a teal comet streak on one orbit, scattered
// star specks. Direction-C counterpart of ui_panel.gdshader for the
// floating-card menu family.
shader_type canvas_item;

uniform vec4 stone_top : source_color = vec4(0.13, 0.10, 0.09, 1.0);
uniform vec4 stone_bottom : source_color = vec4(0.07, 0.055, 0.05, 1.0);
uniform vec4 gold : source_color = vec4(0.79, 0.66, 0.35, 1.0);
uniform vec4 gold_dim : source_color = vec4(0.45, 0.36, 0.21, 1.0);
uniform vec4 teal : source_color = vec4(0.44, 0.84, 0.88, 1.0);
uniform float comet : hint_range(0.0, 1.0) = 1.0;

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

void fragment() {
	vec2 uv = UV;
	vec3 col = mix(stone_top.rgb, stone_bottom.rgb, uv.y);
	float grain = vnoise(uv * vec2(340.0, 340.0)) * 0.6
		+ vnoise(uv * vec2(90.0, 90.0)) * 0.4;
	col *= 0.94 + grain * 0.10;

	vec2 asp = vec2(1.6, 1.0);
	float px = 0.0016;
	// Thin single border (card-like, lighter than direction A).
	float d = min(min(uv.x, 1.0 - uv.x) * asp.x, min(uv.y, 1.0 - uv.y) * asp.y);
	float line = smoothstep(2.0 * px, 0.9 * px, abs(d - 2.2 * px));
	col = mix(col, gold.rgb, line);
	// Star-speck field (cell hash, cheap).
	float specks = 0.0;
	for (int i = 0; i < 2; i++) {
		vec2 cell_uv = uv * vec2(12.0, 8.0) + vec2(float(i) * 7.3, 0.0);
		vec2 cell = floor(cell_uv);
		vec2 in_cell = fract(cell_uv);
		float h1 = hash(cell);
		float h2 = hash(cell + 11.0);
		vec2 star_pos = vec2(h1, h2);
		float star = smoothstep(0.035, 0.008, length(in_cell - star_pos)) * step(0.75, h1);
		specks = max(specks, star);
	}
	col += gold.rgb * specks * 0.5;
	// Two orbit ellipses through the card, tilted.
	vec2 p = (uv - vec2(0.5, 0.62)) * asp;
	float c_rot = cos(0.35);
	float s_rot = sin(0.35);
	p = vec2(p.x * c_rot - p.y * s_rot, p.x * s_rot + p.y * c_rot);
	float o1 = abs(length(p * vec2(1.0, 2.6)) - 0.30);
	float o2 = abs(length(p * vec2(1.0, 1.9)) - 0.46);
	float orbits = smoothstep(2.2 * px, 0.9 * px, o1) * 0.35
		+ smoothstep(2.0 * px, 0.9 * px, o2) * 0.25;
	col = mix(col, gold_dim.rgb, orbits);
	// Teal comet head on the outer orbit with a fading tail.
	float ang = atan(p.y, p.x);
	float comet_t = fract(ang / TAU - TIME * 0.02);
	float head = smoothstep(0.05, 0.0, comet_t);
	float tail = smoothstep(0.45, 0.0, comet_t) * 0.35;
	float on_orbit = smoothstep(2.6 * px, 1.2 * px, o2);
	col = mix(col, teal.rgb, on_orbit * (head + tail) * comet);
	col += vec3(0.3) * on_orbit * head * comet;
	COLOR = vec4(col, 1.0);
}
