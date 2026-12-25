// RYLM UI FRAME — A3's gilded border as approved for ALL in-game UI surfaces
// (pause, inventory, settings), per Jarlen's trim: the corner WINGED FIGURES,
// the CENTRAL EMBLEM between them, and the curved corner edges are DROPPED.
// Kept: the carved stone band, the three stepped gold border lines, the
// flowing interlaced scrollwork ribbons with diamond crossing studs, corner
// star studs, and hash-jittered diamond sparkles along the top band.
// Full-screen overlay with a TRANSPARENT center window — place above the
// dim rect, below nothing (mouse must pass through). Budget: 1 loop, no fbm.
shader_type canvas_item;

uniform vec4 gold : source_color = vec4(0.79, 0.66, 0.35, 1.0);
uniform vec4 gold_bright : source_color = vec4(0.95, 0.86, 0.58, 1.0);
uniform vec4 gold_dim : source_color = vec4(0.42, 0.33, 0.19, 1.0);
uniform float frame_w : hint_range(0.01, 0.10) = 0.055;

float hash(vec2 c) {
	return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec2 sp = uv * vec2(1600.0, 900.0); // screen-space px (design res)
	vec2 corner_d = min(uv, 1.0 - uv);
	float d = min(corner_d.x * 1600.0, corner_d.y * 900.0);
	float fw = frame_w * 900.0;
	vec3 col = vec3(0.0);
	float mask = 0.0;
	if (d < fw) {
		float band = 1.0 - smoothstep(fw * 0.80, fw, d);
		float t = clamp(d / fw, 0.0, 1.0); // 0 = screen edge, 1 = inner edge
		// Carved dark stone under the gold, with fine grain.
		vec3 stone = mix(vec3(0.085, 0.068, 0.046), vec3(0.05, 0.04, 0.03),
			abs(t - 0.5) * 2.0);
		float grain = 0.9 + 0.1 * hash(floor(sp * 0.5));
		col = stone * grain;
		mask = band;
		// Stepped gold border lines (outer bold, mid, inner hairline).
		float l1 = smoothstep(2.6, 1.1, abs(d - fw * 0.94));
		float l2 = smoothstep(2.2, 0.9, abs(d - fw * 0.62)) * 0.85;
		float l3 = smoothstep(1.8, 0.7, abs(d - fw * 0.30)) * 0.5;
		col = mix(col, gold.rgb, clamp(l1 + l2 + l3, 0.0, 1.0));
		// Along-band coordinate for the scrollwork.
		float along = 0.0;
		if (corner_d.y < corner_d.x) {
			along = sp.x;
			if (uv.y > 0.5) { along = 1600.0 - along; }
		} else {
			along = sp.y;
			if (uv.x > 0.5) { along = 900.0 - along; }
		}
		float mid_band = smoothstep(0.06, 0.26, t) * (1.0 - smoothstep(0.78, 0.94, t));
		// Two interlacing carved ribbons running along the band.
		float w1 = 0.20 * sin(along * 0.045);
		float w2 = 0.20 * sin(along * 0.045 + 2.6);
		float rib1 = smoothstep(0.045, 0.012, abs(t - 0.50 - w1)) * mid_band;
		float rib2 = smoothstep(0.038, 0.010, abs(t - 0.34 - w2)) * mid_band;
		col = mix(col, gold_dim.rgb, clamp(rib1 + rib2, 0.0, 1.0) * 0.9);
		col += gold.rgb * rib1 * 0.35 + gold.rgb * rib2 * 0.30;
		// Diamond studs at the ribbon crossings.
		float cross = smoothstep(0.10, 0.0, abs(w1 - w2)) * mid_band;
		col = mix(col, gold_bright.rgb, cross * 0.7);
		// Corner star studs.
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
	COLOR = vec4(col, clamp(mask, 0.0, 1.0));
}
