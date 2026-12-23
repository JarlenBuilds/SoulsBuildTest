// HUD gauge — one element, three resources:
//   - Health: thick hollow red ring (outer), drains via a level line.
//   - Mana: segmented thick blue arcs just inside the ring, one arc per
//     5-mana bar (bar_count sets the split; level-ups add arcs).
//   - Stamina: yellow ball in the innermost space, drains downwards.
shader_type canvas_item;

uniform vec4 health_color : source_color = vec4(0.72, 0.06, 0.06, 1.0);
uniform vec4 health_empty : source_color = vec4(0.12, 0.01, 0.01, 0.35);
uniform float health_fill : hint_range(0.0, 1.0) = 1.0;

uniform vec4 mana_color : source_color = vec4(0.25, 0.5, 0.95, 1.0);
uniform vec4 mana_empty : source_color = vec4(0.02, 0.03, 0.08, 0.4);
uniform float bar_count : hint_range(1.0, 7.0) = 4.0;
uniform float fill0 : hint_range(0.0, 1.0) = 1.0;
uniform float fill1 : hint_range(0.0, 1.0) = 1.0;
uniform float fill2 : hint_range(0.0, 1.0) = 1.0;
uniform float fill3 : hint_range(0.0, 1.0) = 1.0;
uniform float fill4 : hint_range(0.0, 1.0) = 1.0;
uniform float fill5 : hint_range(0.0, 1.0) = 1.0;
uniform float fill6 : hint_range(0.0, 1.0) = 1.0;

uniform vec4 stam_color : source_color = vec4(0.95, 0.85, 0.2, 1.0);
uniform vec4 stam_empty : source_color = vec4(0.1, 0.09, 0.02, 0.4);
uniform float stam_fill : hint_range(0.0, 1.0) = 1.0;

float bar_frac(float idx) {
	if (idx < 0.5) { return fill0; }
	else if (idx < 1.5) { return fill1; }
	else if (idx < 2.5) { return fill2; }
	else if (idx < 3.5) { return fill3; }
	else if (idx < 4.5) { return fill4; }
	else if (idx < 5.5) { return fill5; }
	else if (idx < 6.5) { return fill6; }
	return fill0;
}

void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p);
	vec4 col = vec4(0.0);
	float alpha = 0.0;

	// --- Health ring (outer band) -----------------------------------------
	float ring = (1.0 - smoothstep(0.455, 0.5, r)) * smoothstep(0.355, 0.39, r);
	float hf = 1.0 - smoothstep(health_fill - 0.505, health_fill - 0.495, p.y);
	vec4 hcol = mix(health_empty, health_color, hf);
	float rim_o = smoothstep(0.43, 0.46, r) * (1.0 - smoothstep(0.46, 0.5, r));
	float rim_i = smoothstep(0.35, 0.37, r) * (1.0 - smoothstep(0.37, 0.4, r));
	hcol = mix(hcol, vec4(health_color.rgb * 1.6 + vec3(0.15), 1.0), max(rim_o, rim_i));
	col = hcol;
	alpha = ring;

	// --- Mana arcs (segmented band inside the ring) ------------------------
	float arc = (1.0 - smoothstep(0.315, 0.34, r)) * smoothstep(0.25, 0.275, r);
	if (arc > 0.0) {
		float a = atan(p.x, -p.y);
		if (a < 0.0) {
			a += TAU;
		}
		float seg = a / TAU * bar_count;
		float idx = floor(seg);
		float local = fract(seg);
		float gap = 0.16;  // fraction of each segment left empty
		if (local < (1.0 - gap)) {
			float f = bar_frac(idx) * (1.0 - gap);
			float filled = 1.0 - smoothstep(f - 0.01, f + 0.01, local);
			vec4 mcol = mix(mana_empty, mana_color, filled);
			// Bright tips on the filled span.
			float tip = (1.0 - smoothstep(f - 0.03, f, local)) * step(0.02, f);
			mcol = mix(mcol, vec4(mana_color.rgb * 1.5, 1.0), tip);
			col = mcol;
			alpha = arc;
		}
	}

	// --- Stamina ball (innermost disc) ------------------------------------
	float ball = 1.0 - smoothstep(0.195, 0.22, r);
	if (ball > 0.0 && alpha < ball) {
		float lv = (stam_fill - 0.5) * 0.4;
		float sf = 1.0 - smoothstep(lv - 0.006, lv + 0.006, p.y);
		vec4 scol = mix(stam_empty, stam_color, sf);
		float rim = smoothstep(0.16, 0.18, r) * (1.0 - smoothstep(0.18, 0.2, r));
		scol = mix(scol, vec4(stam_color.rgb * 1.6 + vec3(0.1), 1.0), rim);
		col = scol;
		alpha = ball;
	}

	COLOR = vec4(col.rgb, col.a * alpha);
}
