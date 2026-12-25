// RYLM TITLE (A4 "VOID ASTROLABE", picked by Jarlen) — near-black astral void
// background: faint indigo/cyan nebula wash (2-octave fbm), dense twinkling
// star field, gold-dust motes, and a mapped 7-star gold constellation with
// hairline connectors. Full-screen replacement for title_bg. Budget-safe
// under llvmpipe: 2 fbm octaves, 1 small loop.
shader_type canvas_item;

uniform vec4 void_col : source_color = vec4(0.010, 0.008, 0.016, 1.0);
uniform vec4 neb_a : source_color = vec4(0.10, 0.05, 0.30, 1.0);
uniform vec4 neb_b : source_color = vec4(0.05, 0.16, 0.34, 1.0);
uniform vec4 gold : source_color = vec4(0.79, 0.66, 0.35, 1.0);
uniform vec4 gold_bright : source_color = vec4(0.95, 0.86, 0.58, 1.0);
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
float fbm(vec2 c) {
	return vnoise(c) * 0.65 + vnoise(c * 2.6) * 0.35;
}
float seg_line(vec2 p, vec2 a_pt, vec2 b_pt) {
	vec2 pa = p - a_pt;
	vec2 ba = b_pt - a_pt;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * 0.15;
	// Void base + faint nebula wash, brighter toward the top.
	vec3 col = void_col.rgb;
	float neb = fbm(uv * vec2(2.4, 3.0) + vec2(t * 0.02, 0.0));
	float wash = smoothstep(0.35, 0.95, neb) * smoothstep(0.10, 0.75, uv.y);
	col += mix(neb_a.rgb, neb_b.rgb, vnoise(uv * 3.0 + 4.0)) * wash * 0.35;
	// Dense star field, twinkle.
	vec2 sc = uv * vec2(230.0, 130.0);
	float h = hash(floor(sc));
	float star = step(0.982, h) * (0.35 + 0.65 * smoothstep(0.2, 0.8, uv.y));
	float tw = 0.55 + 0.45 * sin(t * 4.0 + h * 50.0);
	col += vec3(0.85, 0.9, 1.05) * star * tw;
	// Gold-dust motes drifting (the "spirit" layer).
	float mote = step(0.988, vnoise(vec2(uv.x * 90.0 + t * 0.8, uv.y * 90.0)));
	col += gold.rgb * mote * 0.35;
	// ---- The constellation: 7 hashed gold stars + connecting hairlines ----
	if (constellation > 0.5) {
		vec2 prev = vec2(0.0);
		float px = 1.0 / 900.0;
		for (int i = 0; i < 7; i++) {
			float fi = float(i);
			float h1 = hash(vec2(fi, 3.3));
			float h2 = hash(vec2(fi, 7.9));
			vec2 pos = vec2(0.10 + fi * 0.135 + (h1 - 0.5) * 0.06,
				0.62 + h2 * 0.24);
			float d = length((uv - pos) * vec2(1600.0, 900.0));
			float st = smoothstep(4.0, 1.4, d);
			// Four-point sparkle: bright core + thin cross rays.
			vec2 rel = (uv - pos) * vec2(1600.0, 900.0);
			float rays = smoothstep(1.2, 0.3, abs(rel.x)) * smoothstep(11.0, 3.0, abs(rel.y))
				+ smoothstep(1.2, 0.3, abs(rel.y)) * smoothstep(11.0, 3.0, abs(rel.x));
			col = mix(col, gold_bright.rgb, clamp(st + rays * 0.5, 0.0, 1.0));
			if (i > 0) {
				float ln = smoothstep(1.3 * px * 900.0, 0.5 * px * 900.0,
					seg_line(uv * vec2(1600.0, 900.0), prev * vec2(1600.0, 900.0),
						pos * vec2(1600.0, 900.0)));
				col = mix(col, gold.rgb, ln * 0.28);
			}
			prev = pos;
		}
	}
	// Gentle vignette.
	float vig = 1.0 - length((uv - vec2(0.5)) * vec2(1.1, 1.3));
	col *= clamp(vig * 1.45, 0.0, 1.0);
	COLOR = vec4(col, 1.0);
}
