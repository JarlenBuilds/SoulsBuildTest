// CONCEPT (UI direction A) — Ornate stone frame: heavier stepped gold
// border, arch lift on the top edge, quarter-arc corner flourishes,
// constellation dot band along the top. Direction-A counterpart of
// ui_panel.gdshader; drop-in upgrade for UIStyle.backdrop().
shader_type canvas_item;

uniform vec4 stone_top : source_color = vec4(0.16, 0.125, 0.085, 1.0);
uniform vec4 stone_bottom : source_color = vec4(0.10, 0.075, 0.05, 1.0);
uniform vec4 gold : source_color = vec4(0.79, 0.66, 0.35, 1.0);
uniform vec4 gold_bright : source_color = vec4(0.93, 0.82, 0.55, 1.0);
uniform vec4 gold_dim : source_color = vec4(0.45, 0.36, 0.21, 1.0);
uniform float arch : hint_range(0.0, 0.2) = 0.06;
uniform float constellation : hint_range(0.0, 1.0) = 1.0;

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

float seg_line(vec2 p, vec2 a_pt, vec2 b_pt) {
	vec2 pa = p - a_pt;
	vec2 ba = b_pt - a_pt;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

void fragment() {
	vec2 uv = UV;
	vec3 col = mix(stone_top.rgb, stone_bottom.rgb, uv.y);
	float grain = vnoise(uv * vec2(340.0, 340.0)) * 0.6
		+ vnoise(uv * vec2(90.0, 90.0)) * 0.4;
	col *= 0.94 + grain * 0.12;

	vec2 asp = vec2(1.6, 1.0);
	vec2 e = vec2(min(uv.x, 1.0 - uv.x) * asp.x, min(uv.y, 1.0 - uv.y) * asp.y);
	// Arch lift: top edge distance is pushed up near the center.
	float top_d = (1.0 - uv.y) * asp.y - arch * asp.y
		* (1.0 - smoothstep(0.12, 0.5, abs(uv.x - 0.5)));
	float d = min(min(e.x, e.y), top_d);
	// Stepped double border: bold outer line, deep-set hairline.
	float px = 0.0016;
	float line1 = smoothstep(3.0 * px, 1.6 * px, abs(d - 3.2 * px));
	float line2 = smoothstep(2.0 * px, 1.2 * px, abs(d - 9.0 * px)) * 0.5;
	// Inner wash band between the two lines (the "frame" reading).
	float band = smoothstep(9.6 * px, 8.4 * px, d) * (1.0 - smoothstep(3.6 * px, 2.6 * px, d));
	col = mix(col, gold_dim.rgb, band * 0.35);
	col = mix(col, gold.rgb, line1);
	col = mix(col, gold_dim.rgb, line2 * 0.8);
	// Corner flourishes: quarter arcs + tick, top corners only.
	float flour = 0.0;
	for (int i = 0; i < 2; i++) {
		float fx = float(i);
		vec2 cpos = vec2(mix(0.5, 1.0 - 0.5, fx), 0.5);
		vec2 rel = (uv - cpos) * asp;
		float radial = length(rel);
		float arc = smoothstep(2.0 * px, 1.0 * px, abs(radial - 0.10));
		arc *= step(abs(rel.y), 0.10) * step(rel.x * (1.0 - 2.0 * fx), 0.0);
		flour += arc * 0.6;
	}
	// Diagonal ticks at the two bottom corners.
	for (int i = 0; i < 2; i++) {
		float fx = float(i);
		vec2 cpos = vec2(mix(0.02, 0.98, fx), 0.985);
		vec2 rel = (uv - cpos) * asp;
		float diag = abs(rel.x + rel.y * (1.0 - 2.0 * fx)) * 0.7071;
		float tick = smoothstep(2.4 * px, 1.2 * px, diag) * step(length(rel), 0.045);
		flour += tick * 0.5;
	}
	col = mix(col, gold.rgb, flour);
	// Constellation band along the top: 7 dots + connecting hairlines,
	// jittered by a hash so each panel's sky differs.
	float stars = 0.0;
	vec2 prev = vec2(0.0);
	for (int i = 0; i < 7; i++) {
		float fi = float(i);
		float h1 = hash(vec2(fi, 3.7));
		float h2 = hash(vec2(fi, 9.1));
		vec2 pos = vec2(0.08 + fi * 0.14 + (h1 - 0.5) * 0.05, 0.045 + h2 * 0.05);
		float dot_ = smoothstep(4.5 * px, 2.0 * px, length((uv - pos) * asp));
		stars = max(stars, dot_);
		if (i > 0) {
			float ln = smoothstep(1.4 * px, 0.6 * px, seg_line((uv) * asp, prev * asp, pos * asp));
			stars = max(stars, ln * 0.35);
		}
		prev = pos;
	}
	col = mix(col, gold_bright.rgb, stars * 0.8 * constellation);
	COLOR = vec4(col, 1.0);
}
