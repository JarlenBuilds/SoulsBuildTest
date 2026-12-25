// Title backdrop — "realistic dark fantasy": layered storm clouds
// catching cold light, a ruined gothic skyline, a campfire's warm glow,
// a lone armored silhouette, mist — all under a faint nebula. An
// ornate gold frame with an astrolabe emblem borders the whole screen
// (canvas_item shader; UV-safe math only).
shader_type canvas_item;

uniform vec4 sky_top : source_color = vec4(0.015, 0.02, 0.045, 1.0);
uniform vec4 sky_low : source_color = vec4(0.06, 0.075, 0.11, 1.0);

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

void fragment() {
	vec2 uv = UV;
	float t = TIME * 0.4;
	// Sky base.
	vec3 col = mix(sky_low.rgb, sky_top.rgb, smoothstep(0.15, 0.0, uv.y));
	// ---- Storm clouds: two drifting fbm layers, lit from the upper
	// left with a cold rim ----
	vec2 cuv = uv * vec2(3.2, 4.6) + vec2(t * 0.01, t * 0.004);
	float cl = fbm(cuv);
	float cl2 = fbm(cuv * 2.1 + vec2(t * 0.02, 0.0));
	float clouds = cl * 0.65 + cl2 * 0.35;
	// Cloud shading: darker bellies, cold lit tops.
	float lit = smoothstep(0.35, 0.85, clouds + (0.5 - uv.y) * 0.35);
	col = mix(col, col * 0.55, smoothstep(0.55, 0.9, clouds));
	col += lit * vec3(0.30, 0.36, 0.44) * 0.55;
	// Nebula bleeding through the cloud gaps, upper right.
	float gap = smoothstep(0.62, 0.95, cl2);
	col += gap * smoothstep(0.35, 0.9, uv.y) * vec3(0.14, 0.07, 0.20) * 0.9;
	// Stars through thin cloud.
	vec2 sc = uv * vec2(180.0, 100.0);
	float h = hash(floor(sc));
	float star = step(0.972, h) * gap * smoothstep(0.3, 0.7, uv.y);
	float tw = 0.5 + 0.5 * sin(t * 3.0 + h * 40.0);
	col += star * tw * vec3(0.9, 0.93, 1.1);

	// ---- Distant ruined skyline: broken gothic arches + spires ----
	// Ground line rises toward the center-right (a terrace).
	float ground_y = 0.66 + 0.05 * vnoise(vec2(uv.x * 2.0, 7.0));
	float ruins = 0.0;
	// A cluster of broken arches: dark rectangles with arched notches.
	for (int a = 0; a < 3; a++) {
		float fa = float(a);
		float ax = 0.30 + fa * 0.11 + 0.02 * sin(fa * 2.7);
		float aw = 0.030 + 0.012 * hash(vec2(fa, 3.0));
		float ah = 0.10 + 0.07 * hash(vec2(fa, 9.0));
		// Pillar pair + arch: dark where inside the pillar band.
		float pillar = step(abs(uv.x - ax), aw) + step(abs(uv.x - ax - aw * 3.2), aw);
		float top = uv.y > ground_y - ah ? 1.0 : 0.0;
		// Arched notch cut: lighter inside the arch opening.
		vec2 arc_c = vec2(ax + aw * 1.6, ground_y - ah * 0.55);
		float in_arch = step(length((uv - arc_c) * vec2(1.0, 0.8)), aw * 1.15)
			* step(uv.y, arc_c.y + 0.02);
		float solid = clamp(pillar * top - in_arch * top, 0.0, 1.0);
		ruins = max(ruins, solid * step(uv.y, ground_y + ah * 0.2));
	}
	// Broken spire tips behind the arches.
	for (int s = 0; s < 2; s++) {
		float fs = float(s);
		float sx = 0.24 + fs * 0.155;
		float sh = 0.16 + 0.09 * hash(vec2(fs, 21.0));
		float sw = 0.012;
		float spike = step(abs(uv.x - sx), sw) * step(uv.y, ground_y + sh)
			* (1.0 - step(ground_y + sh + 0.02, uv.y));
		ruins = max(ruins, spike);
	}
	vec3 ruin_col = vec3(0.035, 0.042, 0.055);
	col = mix(col, ruin_col, ruins * 0.9);

	// ---- Pine treelines flanking the ruins ----
	float x1 = uv.x * 900.0 + 213.0;
	float cell1 = floor(x1 / 26.0);
	float fr1 = fract(x1 / 26.0);
	float tri1 = 1.0 - abs(fr1 * 2.0 - 1.0);
	float h1 = 0.70 - 0.05 * (0.35 + 0.65 * hash(vec2(cell1, 11.0)));
	float tree1 = smoothstep(h1 - 0.006, h1 + 0.004, uv.y - tri1 * h1 * 0.8);
	col = mix(col, vec3(0.012, 0.014, 0.018), tree1);

	// ---- Ground mist above the terrace ----
	float mist = smoothstep(0.80, 0.60, uv.y)
		* (0.5 + 0.5 * vnoise(vec2(uv.x * 5.0 + t * 0.05, uv.y * 9.0)));
	col += mist * vec3(0.14, 0.17, 0.20) * (1.0 - tree1);

	// ---- Campfire glow: warm pool of light mid-right on the terrace,
	// with rising ember sparks ----
	vec2 fire_c = vec2(0.66, ground_y - 0.015);
	float fd = length((uv - fire_c) * vec2(1.0, 2.4));
	float flick = 0.8 + 0.2 * sin(t * 7.0) * sin(t * 3.7);
	col += vec3(1.0, 0.55, 0.2) * exp(-fd * 9.0) * 0.5 * flick;
	col += vec3(1.0, 0.7, 0.3) * exp(-fd * 30.0) * 1.2 * flick;
	// Ember sparkles: noise-driven warm dots near the fire column.
	float espark = step(0.965, vnoise(vec2(uv.x * 260.0, uv.y * 90.0 + t * 2.0)))
		* smoothstep(0.10, 0.02, abs(uv.x - 0.66)) * smoothstep(0.30, 0.42, uv.y);
	col += espark * vec3(1.0, 0.55, 0.2);
	// ---- The lone knight silhouette, right of center, sword planted ----
	vec2 kn = vec2(0.76, ground_y - 0.004);
	float kx = uv.x - kn.x;
	float ky = kn.y - uv.y; // 0 at feet, up positive
	float body = step(abs(kx), 0.011) * step(ky, 0.075) * step(-0.004, ky);
	float helm = step(abs(kx), 0.008) * step(ky, 0.10) * step(0.075, ky);
	float cape = step(abs(kx + ky * 0.35), 0.02 + ky * 0.12) * step(ky, 0.07) * step(-0.004, ky) * step(kx, 0.0);
	float sword = step(abs(kx - 0.025), 0.0022) * step(ky, 0.105) * step(-0.004, ky);
	float knight = clamp(body + helm + cape * 0.8 + sword, 0.0, 1.0);
	col = mix(col, vec3(0.008, 0.008, 0.012), knight);

	// ---- Ornate gold frame around the whole screen ----
	float px = 1.0 / 900.0;
	float dx = min(uv.x, 1.0 - uv.x) * 1600.0;
	float dy = min(uv.y, 1.0 - uv.y) * 900.0;
	float d = min(dx, dy);
	float f1 = smoothstep(3.0 * px * 900.0, 1.6 * px * 900.0, abs(d - 22.0 * px * 900.0));
	float f2 = smoothstep(3.6 * px * 900.0, 2.0 * px * 900.0, abs(d - 34.0 * px * 900.0));
	float frame = clamp(f1 + f2 * 0.5, 0.0, 1.0);
	col = mix(col, vec3(0.79, 0.66, 0.35), frame);
	// Corner flourishes: small diamond studs on the frame.
	vec2 corners = abs(abs(uv - vec2(0.5)) * vec2(1600.0, 900.0) - vec2(22.0, 22.0));
	float stud = smoothstep(9.0, 3.0, corners.x + corners.y);
	col = mix(col, vec3(0.95, 0.85, 0.55), stud);
	// ---- Astrolabe emblem, top center: concentric gold rings + spokes ----
	vec2 em = (uv - vec2(0.5, 0.115)) * vec2(1600.0, 900.0);
	float er = length(em);
	float ring1 = smoothstep(2.5, 1.0, abs(er - 34.0));
	float ring2 = smoothstep(2.0, 0.8, abs(er - 24.0));
	float ring3 = smoothstep(2.5, 1.0, abs(er - 12.0));
	float spokes = smoothstep(1.2, 0.2, abs(em.x)) * step(er, 30.0)
		+ smoothstep(1.2, 0.2, abs(em.y)) * step(er, 30.0);
	float diag = smoothstep(2.0, 0.4, abs(abs(em.x) - abs(em.y))) * step(er, 28.0);
	float emblem = clamp(ring1 + ring2 + ring3 + spokes * 0.7 + diag * 0.7, 0.0, 1.0);
	// Dim the emblem slightly behind clouds mood.
	col = mix(col, vec3(0.88, 0.76, 0.45), emblem * 0.85);
	// Star sparkles on the emblem.
	col += vec3(1.0, 0.95, 0.8) * smoothstep(2.0, 0.0, er) * 0.8;

	// Vignette.
	float vig = 1.0 - length((uv - vec2(0.5)) * vec2(1.15, 1.35));
	col *= clamp(vig * 1.35, 0.0, 1.0);
	COLOR = vec4(col, 1.0);
}
