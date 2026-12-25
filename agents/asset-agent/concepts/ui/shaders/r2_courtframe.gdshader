// ROUND-2 CONCEPT (stylized A) — "COURT OF WINGS": full-illustrated gilded
// screen furniture in the rylm1 reference's language — a heavy carved gold
// frame band with scrollwork arcs running ALONG the band, WINGED ethereal
// figures seated at the top corners (wings sweep inward toward the
// emblem, feathers = stacked arcs), a central celestial emblem on the top
// band, star studs. Transparent center window lets the world show through.
// Budget: 3 loops, no fbm.
shader_type canvas_item;

uniform vec4 gold : source_color = vec4(0.79, 0.66, 0.35, 1.0);
uniform vec4 gold_bright : source_color = vec4(0.95, 0.86, 0.58, 1.0);
uniform vec4 gold_dim : source_color = vec4(0.42, 0.33, 0.19, 1.0);
uniform float frame_w : hint_range(0.01, 0.10) = 0.05;
uniform float wings : hint_range(0.0, 1.0) = 1.0;

float hash(vec2 c) {
	return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float px = 900.0; // pixel-space scale
	vec2 sp = uv * vec2(1600.0, 900.0); // screen-space px
	vec2 corner_d = min(uv, 1.0 - uv);
	float d = min(corner_d.x * 1600.0, corner_d.y * 900.0);
	float fw = frame_w * 900.0;
	vec3 col = vec3(0.0);
	float mask = 0.0;
	// ---- Winged figures at the top corners: drawn FIRST so they are
	// never clipped by the band mask. Each figure sits ON the frame band
	// (its center inside the band) and the wing sweeps INWARD toward the
	// screen center, over the transparent window.
	float wing_m = 0.0;
	if (wings > 0.5) {
		for (int wi = 0; wi < 2; wi++) {
			float fwi = float(wi);
			// The figure sits just inside the top band, low enough that
			// the wing fans stay ON screen.
			vec2 wc = vec2(mix(70.0, 1530.0, fwi), 105.0);
			vec2 rel = sp - wc;
			rel.x *= (1.0 - 2.0 * fwi); // mirror: wings sweep toward center
			// Hooded body: head + robe silhouette in dark gold, centered
			// on the figure; rel.x >= 0 is the inward side.
			float body = smoothstep(18.0, 13.0, length(rel - vec2(4.0, 8.0)))
				* step(rel.x, 24.0) * step(0.0, rel.x);
			// Wing: 6 stacked feather arcs fanning UP and INWARD. Arc
			// centers march diagonally; radii shrink so each feather is
			// a shorter sweep than the last. Keep only the arc portion
			// that lies between this feather and the next (feathery ladder).
			for (int f = 0; f < 6; f++) {
				float ff = float(f);
				vec2 fc = vec2(20.0 + ff * 13.0, 4.0 - ff * 13.0);
				float fr = 30.0 - ff * 2.0;
				float fd = length(rel - fc);
				float feather = smoothstep(2.4, 1.0, abs(fd - fr));
				// Keep the outward-facing half of each arc (the wing edge
				// facing away from the body) — reads as layered plumes.
				float side = smoothstep(0.0, 14.0, rel.x - fc.x);
				float fmask = feather * side;
				col += mix(gold_dim.rgb, gold_bright.rgb, 0.25 + 0.11 * ff)
					* fmask * 0.85;
				wing_m = max(wing_m, fmask);
			}
			// Halo ring above the figure's head (ethereal touch).
			float hd = length(rel - vec2(4.0, -18.0));
			float halo = smoothstep(2.2, 0.9, abs(hd - 8.0)) * 0.55;
			col += gold_bright.rgb * halo;
			wing_m = max(wing_m, halo);
			col = mix(col, gold_dim.rgb, body * 0.9);
			wing_m = max(wing_m, body);
		}
	}
	// ---- Frame band: carved dark stone under gold, with scrollwork ----
	if (d < fw * 1.25) {
		float band = 1.0 - smoothstep(fw * 0.80, fw, d);
		float t = clamp(d / fw, 0.0, 1.0); // 0 = screen edge, 1 = inner edge
		vec3 stone = mix(vec3(0.085, 0.068, 0.046), vec3(0.05, 0.04, 0.03),
			abs(t - 0.5) * 2.0);
		float grain = 0.9 + 0.1 * hash(floor(sp * 0.5));
		col = mix(col, stone * grain, band);
		mask = max(mask, band);
		// Stepped gold border lines (outer bold, mid, inner hairline).
		float l1 = smoothstep(2.6, 1.1, abs(d - fw * 0.94));
		float l2 = smoothstep(2.2, 0.9, abs(d - fw * 0.62)) * 0.85;
		float l3 = smoothstep(1.8, 0.7, abs(d - fw * 0.30)) * 0.5;
		col = mix(col, gold.rgb, clamp(l1 + l2 + l3, 0.0, 1.0));
		// Scrollwork: repeating laurel arcs carved along the band.
		// Along-band coordinate: which edge are we near?
		float along = 0.0;
		if (corner_d.y < corner_d.x) {
			along = sp.x + step(0.5, uv.y) * 0.0;
			if (uv.y > 0.5) { along = 1600.0 - along; }
		} else {
			along = sp.y;
			if (uv.x > 0.5) { along = 900.0 - along; }
		}
		float mid_band = smoothstep(0.06, 0.26, t) * (1.0 - smoothstep(0.78, 0.94, t));
		// Flowing carved ribbons: two interlacing sine curves running
		// along the band — organic scrollwork, not a checker.
		float w1 = 0.20 * sin(along * 0.045);
		float w2 = 0.20 * sin(along * 0.045 + 2.6);
		float rib1 = smoothstep(0.045, 0.012, abs(t - 0.50 - w1)) * mid_band;
		float rib2 = smoothstep(0.038, 0.010, abs(t - 0.34 - w2)) * mid_band;
		col = mix(col, gold_dim.rgb, clamp(rib1 + rib2, 0.0, 1.0) * 0.9);
		col += gold.rgb * rib1 * 0.35 + gold.rgb * rib2 * 0.30;
		// Small diamond studs at the ribbon crossing points.
		float cross = smoothstep(0.10, 0.0, abs(w1 - w2)) * mid_band;
		col = mix(col, gold_bright.rgb, cross * 0.7);
		// ---- Central celestial emblem on the top band ----
		vec2 em = sp - vec2(800.0, fw * 0.52);
		float er = length(em);
		float ring1 = smoothstep(2.6, 1.0, abs(er - fw * 0.62));
		float ring2 = smoothstep(2.0, 0.8, abs(er - fw * 0.40)) * 0.85;
		float diag = smoothstep(2.4, 0.6, abs(abs(em.x) - abs(em.y)))
			* step(er, fw * 0.56) * 0.8;
		float star4 = smoothstep(fw * 0.16, 0.5,
			abs(em.x * em.y) * 0.5) * step(er, fw * 0.30);
		col = mix(col, gold_bright.rgb, clamp(ring1 + ring2 + diag, 0.0, 1.0));
		col += gold_bright.rgb * star4;
		// ---- Corner star studs ----
		vec2 cs = abs(abs(sp - vec2(800.0, 450.0)) - vec2(fw * 0.94, fw * 0.94));
		float stud = smoothstep(10.0, 3.0, cs.x + cs.y);
		col = mix(col, gold_bright.rgb, stud);
		// Diamond sparkle studs along the top band, hash-jittered.
		float su = floor(sp.x / 130.0);
		float j = hash(vec2(su, 4.2));
		if (j > 0.9) {
			vec2 spos = vec2((su + 0.5) * 130.0, fw * (0.30 + j * 0.10));
			float sd = length(sp - spos);
			col += gold_bright.rgb * smoothstep(5.0, 1.5, sd) * 0.85;
		}
	}
	mask = max(mask, wing_m);
	COLOR = vec4(col, clamp(mask, 0.0, 1.0));
}
