// CONCEPT (UI direction A/C) — Astrolabe emblem: concentric gold rings,
// eight spokes, star studs along the outer ring, faint rotating arc
// segment, pale nebula core. Transparent outside the emblem so it can
// sit behind the RYLM logotype or a menu header.
// Runtime plan: single ColorRect behind the logo, same as backdrop().
shader_type canvas_item;

uniform vec4 gold : source_color = vec4(0.79, 0.66, 0.35, 1.0);
uniform vec4 gold_bright : source_color = vec4(0.93, 0.82, 0.55, 1.0);
uniform vec4 gold_dim : source_color = vec4(0.45, 0.36, 0.21, 1.0);
uniform vec4 core_color : source_color = vec4(0.95, 0.88, 0.6, 0.22);
uniform float ring_gap : hint_range(0.0, 0.08) = 0.02;

float ringLine(float r, float target, float px) {
	return smoothstep(2.0 * px, 0.8 * px, abs(r - target));
}

void fragment() {
	vec2 p = UV - vec2(0.5);
	// Square-ish safe zone so the emblem is circular on any aspect.
	if (max(abs(p.x), abs(p.y)) > 0.5) {
		COLOR = vec4(0.0);
	} else {
		float r = length(p);
		float a = atan(p.y, p.x);
		float px = 0.003;
		vec3 col = vec3(0.0);
		float mask = 0.0;
		// Three rings: outer 0.46, mid 0.34, inner 0.15.
		float ring = ringLine(r, 0.46, px) + ringLine(r, 0.34, px) * 0.7
			+ ringLine(r, 0.15, px) * 0.5;
		// Dashed outer ring: alternate 24 sectors on/off.
		float sector = step(0.5, fract(a / TAU * 24.0));
		ring += ringLine(r, 0.40, px * 0.8) * sector * 0.6;
		col += gold.rgb * ring;
		mask = clamp(ring, 0.0, 1.0);
		// Eight spokes between mid and outer ring, with a stud dot each.
		float spoke = step(0.9, abs(cos(a * 4.0)));
		float span = step(0.34, r) * step(r, 0.46);
		col += gold_dim.rgb * spoke * span * 0.55;
		mask = max(mask, spoke * span * 0.55);
		float stud_r = 0.40;
		float stud_ang = round(a / (TAU / 8.0)) * (TAU / 8.0);
		vec2 sp = vec2(cos(stud_ang), sin(stud_ang)) * stud_r;
		float stud = smoothstep(0.022, 0.008, length(p - sp));
		col += gold_bright.rgb * stud;
		mask = max(mask, stud);
		// Slowly sweeping bright arc on the outer ring (alive at runtime).
		float sweep = fract(a / TAU - TIME * 0.03);
		float arc_glow = smoothstep(0.22, 0.0, sweep) * ringLine(r, 0.46, px * 1.6);
		col += gold_bright.rgb * arc_glow * 0.8;
		mask = max(mask, arc_glow * 0.8);
		// Nebula core glow.
		float core = (1.0 - smoothstep(0.0, 0.34, r)) * core_color.a;
		col += core_color.rgb * core;
		mask = max(mask, core);
		COLOR = vec4(col, clamp(mask, 0.0, 1.0));
	}
}
