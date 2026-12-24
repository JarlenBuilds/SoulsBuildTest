// HUD gauge — one element, three resources:
//   - Health: thick hollow red ring (outer), drains via a level line.
//   - Mana: segmented thick blue arcs just inside the ring, one arc per
//     5-mana bar (bar_count sets the split; level-ups add arcs).
//   - Stamina: liquid ball in the innermost space, drains downwards;
//     the liquid color is tinted per the player's current Rylm.
// Bands are flush against each other (no peek-through gaps).
shader_type canvas_item;

uniform vec4 health_color : source_color = vec4(0.72, 0.06, 0.06, 1.0);
uniform vec4 health_empty : source_color = vec4(0.12, 0.01, 0.01, 0.35);
uniform float health_fill : hint_range(0.0, 1.0) = 1.0;

uniform vec4 mana_color : source_color = vec4(0.25, 0.5, 0.95, 1.0);
uniform vec4 mana_empty : source_color = vec4(0.02, 0.03, 0.08, 0.4);
uniform float bar_count : hint_range(1.0, 7.0) = 4.0;
uniform float glow_count = 0.0;  // first N bars glow (Bolster ranks 1-5)
uniform float fill0 : hint_range(0.0, 1.0) = 1.0;
uniform float fill1 : hint_range(0.0, 1.0) = 1.0;
uniform float fill2 : hint_range(0.0, 1.0) = 1.0;
uniform float fill3 : hint_range(0.0, 1.0) = 1.0;
uniform float fill4 : hint_range(0.0, 1.0) = 1.0;
uniform float fill5 : hint_range(0.0, 1.0) = 1.0;
uniform float fill6 : hint_range(0.0, 1.0) = 1.0;

// Stamina liquid color — driven per Rylm by PhasingPoC.
uniform vec4 stam_color : source_color = vec4(0.75, 0.65, 0.25, 1.0);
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
	// Drains as a single 360-degree arc, sweeping counter-clockwise from
	// the bottom of the ring.
	float ring = (1.0 - smoothstep(0.455, 0.5, r)) * smoothstep(0.36, 0.385, r);
	float ha = atan(p.x, -p.y);
	if (ha < 0.0) {
		ha += TAU;
	}
	ha /= TAU;  // 0 at top, clockwise
	float rel = fract(0.5 - ha);  // 0 at the bottom, increasing CCW
	float hf = 1.0 - smoothstep(health_fill - 0.005, health_fill + 0.005, rel);
	vec4 hcol = mix(health_empty, health_color, hf);
	float rim_o = smoothstep(0.43, 0.46, r) * (1.0 - smoothstep(0.46, 0.5, r));
	float rim_i = smoothstep(0.355, 0.37, r) * (1.0 - smoothstep(0.37, 0.39, r));
	hcol = mix(hcol, vec4(health_color.rgb * 1.6 + vec3(0.15), 1.0), max(rim_o, rim_i));
	col = hcol;
	alpha = ring;

	// --- Mana arcs (segmented band, flush inside the ring) -----------------
	// Each segment fills from its END backward, so all bars drain in the
	// same rotational direction and read as one linked chain.
	float arc = (1.0 - smoothstep(0.355, 0.37, r)) * smoothstep(0.26, 0.275, r);
	if (arc > 0.0) {
		float a = atan(p.x, -p.y);
		if (a < 0.0) {
			a += TAU;
		}
		float seg = a / TAU * bar_count;
		float idx = floor(seg);
		float local = fract(seg);
		float gap = 0.16;  // fraction of each segment left empty
		float avail = 1.0 - gap;
		// Bolstered bars: the LAST glow_count bars (Bolster I = final
		// bar — a low-mana safety net that regenerates faster).
		bool glowing = idx >= bar_count - glow_count;
		if (arc > 0.0 && local < avail) {
			float f = bar_frac(idx) * avail;
			float tail = avail - f;  // filled span is [tail, avail]
			float filled = smoothstep(tail - 0.01, tail + 0.01, local);
			vec4 mcol = mix(mana_empty, mana_color, filled);
			// Bright tip on the retreating fill frontier.
			float tip = smoothstep(tail, tail + 0.03, local)
				* (1.0 - smoothstep(tail + 0.03, tail + 0.06, local)) * step(0.02, f);
			mcol = mix(mcol, vec4(mana_color.rgb * 1.5, 1.0), tip);
			if (glowing) {
				// Purple lightning crackles INSIDE the bar — contained
				// to the band, no spill onto other stats.
				float t = floor(TIME * 16.0);
				float n1 = fract(sin((idx * 13.7 + t * 7.31)) * 43758.55);
				float center = tail + n1 * f;
				float jag = sin(r * 90.0 + t * 3.0) * 0.015;
				float d = abs(local - center - jag);
				float bolt = (1.0 - smoothstep(0.004, 0.02, d)) * step(0.02, f);
				float flicker = 0.6 + 0.4 * sin(TIME * 40.0 + idx);
				mcol.rgb = mix(mcol.rgb, vec3(0.68, 0.3, 1.0), bolt * flicker);
				float n2 = fract(sin((idx * 29.1 + t * 3.7)) * 12543.7);
				float d2 = abs(local - (tail + n2 * f) + jag);
				float bolt2 = (1.0 - smoothstep(0.003, 0.014, d2)) * step(0.05, f);
				mcol.rgb = mix(mcol.rgb, vec3(0.55, 0.2, 0.95), bolt2 * 0.5 * flicker);
			}
			col = mcol;
			alpha = arc;
		}
	}

	// --- Stamina ball (innermost disc, flush with the mana band) -----------
	// Liquid hangs from the top and drains downward.
	float ball = 1.0 - smoothstep(0.25, 0.265, r);
	if (ball > 0.0 && alpha < ball) {
		float lv = (0.5 - stam_fill) * 0.52;
		float sf = smoothstep(lv - 0.006, lv + 0.006, p.y);
		vec4 scol = mix(stam_empty, stam_color, sf);
		float rim = smoothstep(0.235, 0.25, r) * (1.0 - smoothstep(0.25, 0.265, r));
		scol = mix(scol, vec4(stam_color.rgb * 1.5 + vec3(0.1), 1.0), rim);
		col = scol;
		alpha = ball;
	}

	COLOR = vec4(col.rgb, col.a * alpha);
}
