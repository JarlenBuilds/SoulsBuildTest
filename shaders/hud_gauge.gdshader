// HUD gauge — A4 "Void Astrolabe" restyle. One element, three resources,
// framed like the title-screen orrery: a gilded double ring with eight
// haloed gold studs orbits the gauge, gold hairlines separate the bands,
// and starlight twinkles in the drained regions.
//   - Health: deep-crimson band (outermost), gold-edged, drains CCW from
//     the bottom; the retreating frontier carries a white-gold starlit
//     tip; the empty region holds a slow starfield.
//   - Mana: segmented arcs just inside the ring, one arc per 5-mana bar
//     (bar_count sets the split; level-ups add arcs); Bolstered bars
//     crackle with purple lightning; empty segments hold starlight.
//   - Stamina: liquid ball in the innermost space, drains downwards;
//     the liquid color is tinted per the player's current Rylm, and the
//     empty headspace above the liquid carries the starfield.
// Uniform API is unchanged from the previous version (PhasingPoC wiring
// is untouched). Bands are flush against each other (no peek-through).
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

// A4 palette constants (gilded rings, starlight).
const vec3 GOLD = vec3(0.79, 0.66, 0.35);
const vec3 GOLD_BRIGHT = vec3(0.99, 0.90, 0.62);
const vec3 GOLD_DIM = vec3(0.36, 0.28, 0.15);
const vec3 STARLIGHT = vec3(1.0, 0.95, 0.78);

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

// Twinkling starlight speckle in a polar band [r0, r1]: `cells` stars on
// the ring circumference, each at a hashed radius, gently pulsing.
float starlight(float r, float ang, float r0, float r1, float cells, float seed) {
	float s = ang * cells / TAU;
	float i = floor(s);
	float f = fract(s) - 0.5;
	float n = fract(sin(i * 127.1 + seed) * 43758.5453);
	float target = mix(r0, r1, n);
	float arc = f * (TAU * mix(r0, r1, 0.5) / cells);  // round-space x offset
	float d = length(vec2(arc, (r - target) * 2.2));
	float tw = 0.45 + 0.55 * sin(TIME * (1.6 + n * 2.4) + n * 37.0);
	float core = 1.0 - smoothstep(0.004, 0.012, d);
	float glow = 1.0 - smoothstep(0.008, 0.03, d);
	return core + glow * 0.35 * tw * tw;
}

void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p);
	float ang = atan(p.x, -p.y);
	if (ang < 0.0) {
		ang += TAU;  // 0 at top, clockwise
	}
	vec4 col = vec4(0.0);
	float alpha = 0.0;

	// --- Gilded outer ring (the astrolabe's mount) -----------------------
	// A carved gold band hugging the gauge: stepped hairlines at both
	// edges, dim gold between, with eight haloed studs around it.
	float gold_band = (1.0 - smoothstep(0.494, 0.5, r)) * smoothstep(0.455, 0.462, r);
	if (gold_band > 0.0) {
		float edge_o = smoothstep(0.455, 0.462, r) * (1.0 - smoothstep(0.472, 0.478, r));
		float edge_i = smoothstep(0.486, 0.492, r) * (1.0 - smoothstep(0.494, 0.5, r));
		vec3 g = mix(GOLD_DIM, GOLD, 0.35 + 0.3 * sin(r * 90.0));
		g = mix(g, GOLD_BRIGHT, max(edge_o, edge_i));
		// Eight haloed studs (bright core + soft starlight halo).
		float sa = ang * 8.0 / TAU;
		float sf = fract(sa) - 0.5;
		vec2 sd2 = vec2(sf * 0.185, r - 0.4855);
		float sd = length(sd2);
		float stud = 1.0 - smoothstep(0.004, 0.009, sd);
		float halo = 1.0 - smoothstep(0.010, 0.032, sd);
		float pulse = 0.75 + 0.25 * sin(TIME * 2.0 + floor(sa) * 0.785);
		g = mix(g, GOLD_BRIGHT, halo * 0.45 * pulse);
		g = mix(g, STARLIGHT, stud);
		// Slow comet of light sweeping the ring (the orrery's drive).
		float sweep = fract(TIME * 0.02);
		float sw_a = abs(fract(ang / TAU - sweep + 0.5) - 0.5) * TAU;
		float comet = 1.0 - smoothstep(0.0, 0.22, sw_a);
		g += GOLD_BRIGHT * comet * 0.35;
		col = vec4(g, 1.0);
		alpha = gold_band;
	}

	// --- Health band (outermost resource) ---------------------------------
	// Deep crimson with gold-edged rims; drains as a single 360-degree
	// arc, sweeping counter-clockwise from the bottom of the ring.
	float ring = (1.0 - smoothstep(0.444, 0.45, r)) * smoothstep(0.352, 0.36, r);
	if (ring > 0.0) {
		float rel = fract(0.5 - ang / TAU);  // 0 at the bottom, increasing CCW
		float hf = 1.0 - smoothstep(health_fill - 0.005, health_fill + 0.005, rel);
		vec4 hcol = mix(health_empty, health_color, hf);
		// Richer crimson body: soft vertical sheen, no hard rims.
		float sheen = 0.85 + 0.35 * (1.0 - smoothstep(0.36, 0.44, r));
		hcol.rgb *= sheen;
		// Gilded rims top and bottom of the band.
		float rim_o = smoothstep(0.432, 0.44, r) * (1.0 - smoothstep(0.44, 0.45, r));
		float rim_i = smoothstep(0.352, 0.36, r) * (1.0 - smoothstep(0.36, 0.368, r));
		hcol.rgb = mix(hcol.rgb, GOLD, max(rim_o, rim_i) * 0.9);
		// Starfield in the drained region.
		float stars = starlight(r, ang, 0.365, 0.435, 10.0, 3.0);
		hcol.rgb += STARLIGHT * stars * (1.0 - hf) * 0.8;
		// White-gold starlit tip on the retreating frontier.
		float tip = smoothstep(rel - 0.006, rel - 0.001, health_fill)
			* (1.0 - smoothstep(rel + 0.001, rel + 0.006, health_fill));
		tip = max(tip, smoothstep(rel, rel + 0.004, health_fill)
			* (1.0 - smoothstep(rel + 0.004, rel + 0.03, health_fill)) * step(0.01, health_fill));
		hcol.rgb = mix(hcol.rgb, STARLIGHT * 1.2, tip);
		col = hcol;
		alpha = ring;
	}

	// --- Gold hairline between health and mana ----------------------------
	float sep1 = (1.0 - smoothstep(0.348, 0.352, r)) * smoothstep(0.338, 0.342, r);
	if (sep1 > 0.0) {
		col = vec4(mix(GOLD, GOLD_BRIGHT, 0.5), 1.0);
		alpha = sep1;
	}

	// --- Mana arcs (segmented band, flush inside the ring) -----------------
	// Each segment fills from its END backward, so all bars drain in the
	// same rotational direction and read as one linked chain.
	float arc = (1.0 - smoothstep(0.335, 0.338, r)) * smoothstep(0.262, 0.268, r);
	if (arc > 0.0) {
		float seg = ang / TAU * bar_count;
		float idx = floor(seg);
		float local = fract(seg);
		float gap = 0.16;  // fraction of each segment left empty
		float avail = 1.0 - gap;
		// Bolstered bars: the LAST glow_count bars (Bolster I = final
		// bar — a low-mana safety net that regenerates faster).
		bool glowing = idx >= bar_count - glow_count;
		if (local < avail) {
			float f = bar_frac(idx) * avail;
			float tail = avail - f;  // filled span is [tail, avail]
			float filled = smoothstep(tail - 0.01, tail + 0.01, local);
			vec4 mcol = mix(mana_empty, mana_color, filled);
			// Bright tip on the retreating fill frontier.
			float tip = smoothstep(tail, tail + 0.03, local)
				* (1.0 - smoothstep(tail + 0.03, tail + 0.06, local)) * step(0.02, f);
			mcol = mix(mcol, vec4(mana_color.rgb * 1.5, 1.0), tip);
			// Starlight in the drained part of the segment.
			float stars = starlight(r, ang, 0.272, 0.328, 14.0, 17.0);
			mcol.rgb += STARLIGHT * stars * (1.0 - filled) * 0.7;
			if (glowing) {
				// Purple lightning crackles INSIDE the bar — contained
				// to the band, no spill onto other stats.
				float t = floor(TIME * 16.0);
				float n1 = fract(sin((idx * 13.7 + t * 7.31)) * 43758.55);
				float center = tail + n1 * f;
				float jag = sin(r * 90.0 + t * 3.0) * 0.015;
				float d = abs(local - center - jag);
				// Bolt core widened (0.004->0.007, falloff 0.02->0.03) so
				// the crackle reads noticeably thicker in playtest.
				float bolt = (1.0 - smoothstep(0.007, 0.03, d)) * step(0.02, f);
				float flicker = 0.6 + 0.4 * sin(TIME * 40.0 + idx);
				mcol.rgb = mix(mcol.rgb, vec3(0.68, 0.3, 1.0), bolt * flicker);
				float n2 = fract(sin((idx * 29.1 + t * 3.7)) * 12543.7);
				float d2 = abs(local - (tail + n2 * f) + jag);
				// Secondary crackle widened in step with the main bolt.
				float bolt2 = (1.0 - smoothstep(0.005, 0.021, d2)) * step(0.05, f);
				mcol.rgb = mix(mcol.rgb, vec3(0.55, 0.2, 0.95), bolt2 * 0.5 * flicker);
			}
			col = mcol;
			alpha = arc;
		} else {
			// Segment gap: faint gold connector dot (the astrolabe's
			// chain pins) so the ring reads as one linked instrument.
			float pin_a = abs(local - avail - gap * 0.5);
			float pin = 1.0 - smoothstep(0.02, 0.05, pin_a);
			col = vec4(mix(GOLD_DIM, GOLD, pin * 0.6), 0.85);
			alpha = arc * (0.35 + 0.65 * pin);
		}
	}

	// --- Gold hairline between mana and the ball ---------------------------
	float sep2 = (1.0 - smoothstep(0.258, 0.262, r)) * smoothstep(0.248, 0.252, r);
	if (sep2 > 0.0) {
		col = vec4(mix(GOLD, GOLD_BRIGHT, 0.5), 1.0);
		alpha = sep2;
	}

	// --- Stamina ball (innermost disc) -------------------------------------
	// Liquid hangs from the top and drains downward; the empty headspace
	// carries the starfield, rimmed in gold like the orrery's core.
	float ball = 1.0 - smoothstep(0.245, 0.248, r);
	if (ball > 0.0) {
		float lv = (0.5 - stam_fill) * 0.48;
		float sf = smoothstep(lv - 0.006, lv + 0.006, p.y);
		vec4 scol = mix(stam_empty, stam_color, sf);
		scol.rgb *= 0.9 + 0.25 * (1.0 - smoothstep(0.1, 0.24, r));
		// Starfield above the liquid line.
		float stars = starlight(r, ang, 0.02, 0.23, 7.0, 43.0);
		scol.rgb += STARLIGHT * stars * (1.0 - sf) * 0.55;
		// Liquid surface: bright glint line where the liquid meets void.
		float surf = 1.0 - smoothstep(0.0, 0.004, abs(p.y - lv + 0.002));
		scol.rgb = mix(scol.rgb, STARLIGHT, surf * 0.35 * sf);
		// Gilded rim on the ball edge.
		float rim = smoothstep(0.232, 0.238, r) * (1.0 - smoothstep(0.238, 0.248, r));
		scol.rgb = mix(scol.rgb, GOLD, rim * 0.9);
		col = scol;
		alpha = ball;
	}

	// --- Soft starlight halo beyond the gold ring -------------------------
	float halo_out = smoothstep(0.5, 0.47, r) * (1.0 - smoothstep(0.45, 0.47, r));
	if (alpha < 0.01 && halo_out > 0.0) {
		COLOR = vec4(STARLIGHT * 0.25, halo_out * 0.35);
	} else {
		COLOR = vec4(col.rgb, col.a * alpha);
	}
}
