// ROUND-2 CONCEPT (stylized A) — "GALAXY CAGE": the astrolabe interior
// becomes a swirling Realm-Tear galaxy (indigo/magenta/cyan arms with a
// white-gold core, per references/rylm2.webp), with the gold rings
// rendered as BRIGHT glowing arcs floating in front of / behind the
// swirl. Budget: 1 loop, 2 noise octaves.
shader_type canvas_item;

uniform vec4 gold : source_color = vec4(0.79, 0.66, 0.35, 1.0);
uniform vec4 gold_bright : source_color = vec4(0.97, 0.88, 0.60, 1.0);
uniform vec4 indigo : source_color = vec4(0.10, 0.043, 0.30, 1.0);
uniform vec4 magenta : source_color = vec4(0.55, 0.20, 0.72, 1.0);
uniform vec4 cyan : source_color = vec4(0.16, 0.42, 0.85, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.92, 0.67, 1.0);
uniform float swirl_speed : hint_range(0.0, 1.0) = 0.25;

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
	vec2 p = UV - vec2(0.5);
	if (max(abs(p.x), abs(p.y)) > 0.5) {
		COLOR = vec4(0.0);
	} else {
		float r = length(p);
		float a = atan(p.y, p.x);
		float t = TIME * swirl_speed;
		// Spiral arms: sin of angle + log-radius twist, 2 arms.
		float twist = a + log(max(r, 0.001)) * 3.4 + t;
		float arm = pow(abs(sin(twist)), 3.0);
		float arm2 = pow(abs(sin(twist + PI * 0.5)), 5.0);
		float wisp = vnoise(vec2(a * 9.0, r * 34.0 - t * 2.0)) * 0.6
			+ vnoise(vec2(a * 22.0 + 5.0, r * 60.0)) * 0.4;
		float disk = (1.0 - smoothstep(0.10, 0.48, r));
		float density = disk * (arm * 0.85 + 0.35) * (0.55 + wisp * 0.7);
		// Galaxy color: magenta-cyan arms over indigo, gold-white core.
		vec3 col = indigo.rgb * disk * 0.9;
		col += magenta.rgb * density * 0.8;
		col += cyan.rgb * arm2 * disk * 0.6;
		float core = (1.0 - smoothstep(0.0, 0.13, r));
		col += core_color.rgb * core * core * 1.6;
		// Star specks in the disk.
		float star = step(0.985, hash(floor(vec2(a * 60.0, r * 160.0))))
			* disk * (0.6 + 0.4 * sin(t * 6.0 + r * 40.0));
		col += vec3(0.9, 0.95, 1.1) * star;
		float mask = clamp(disk * 0.85 + core, 0.0, 1.0);
		// --- Gold cage rings floating over the galaxy ---
		// Two plain circles + one tilted ellipse, each with a glow.
		float px = 0.003;
		float g1 = smoothstep(2.2 * px, 0.7 * px, abs(r - 0.46));
		float g2 = smoothstep(2.0 * px, 0.7 * px, abs(r - 0.30)) * 0.8;
		vec2 q = p;
		q.y /= 0.55;
		float er = length(q);
		float g3 = smoothstep(2.0 * px, 0.7 * px, abs(er - 0.36)) * 0.9;
		// Halo around each ring line.
		float h1 = smoothstep(0.020, 0.003, abs(r - 0.46)) * 0.25;
		float h3 = smoothstep(0.024, 0.003, abs(er - 0.36)) * 0.25;
		vec3 rings = gold_bright.rgb * (g1 + g2 * 0.8 + g3)
			+ gold.rgb * (h1 + h3);
		col += rings;
		mask = max(mask, clamp(g1 + g2 + g3, 0.0, 1.0));
		// Bright studs at the 4 ellipse extremes of the tilted ring.
		for (int s = 0; s < 4; s++) {
			float fs = float(s);
			float sa = fs * PI * 0.5 + 0.3;
			vec2 sp = vec2(cos(sa), sin(sa) * 0.55) * 0.36;
			float d = length(p - sp);
			col += gold_bright.rgb * smoothstep(0.016, 0.005, d);
			mask = max(mask, smoothstep(0.016, 0.005, d));
		}
		COLOR = vec4(col, clamp(mask, 0.0, 1.0));
	}
}
