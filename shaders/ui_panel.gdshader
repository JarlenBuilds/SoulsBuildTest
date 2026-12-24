// Rylm menu panel backdrop — stone grain with the signature gold
// linework: double border, corner star studs, and a constellation arc
// across the top. Drawn in-shader so no texture assets are needed.
shader_type canvas_item;

uniform vec4 stone : source_color = vec4(0.125, 0.10, 0.08, 0.96);
uniform vec4 gold : source_color = vec4(0.79, 0.66, 0.35, 1.0);
uniform vec4 gold_dim : source_color = vec4(0.48, 0.38, 0.22, 1.0);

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

// Four-pointed star stud: two crossed thin bars + a diamond core.
float stud(vec2 p, float s) {
	float bar1 = min(abs(p.x), abs(p.y));
	float bar2 = length(abs(p) - abs(p).yx) * 0.7071;
	float core = length(p);
	return smoothstep(s * 0.12, 0.0, bar1) + smoothstep(s * 0.28, 0.0, bar2)
		+ smoothstep(s * 0.22, 0.0, core);
}

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * vec2(260.0, 260.0);
	// Stone grain: layered value noise, warm charcoal.
	float grain = vnoise(px * 0.09) * 0.6 + vnoise(px * 0.23) * 0.4;
	vec3 col = stone.rgb * (0.82 + grain * 0.4);
	// Softer vignette toward the center (edges slightly darker).
	float edge_dark = smoothstep(0.0, 0.35, min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y)));
	col *= 0.75 + 0.25 * edge_dark;

	// Double gold border: outer line + inner line.
	float bx = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y)); // distance to edge (uv units)
	float b1 = smoothstep(0.016, 0.012, bx);
	float b2 = smoothstep(0.030, 0.026, bx) * (1.0 - smoothstep(0.024, 0.020, bx));
	float border = max(b1 * 0.9, b2 * 0.55);

	// Corner star studs at the four corners of the inner border.
	float corners = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 c = vec2(float(i / 2), float(i % 2));
		corners += stud((uv - mix(vec2(0.045), vec2(0.955), c))
			* vec2(1.0, 1.0) * 260.0 / 22.0, 1.0);
	}
	// Constellation arc across the top band: a few brighter stars.
	float stars = 0.0;
	for (int k = 0; k < 5; k++) {
		float fk = float(k);
		vec2 sp = vec2(0.10 + 0.19 * fk, 0.94 - 0.05 * abs(sin(fk * 2.2)));
		float d = length((uv - sp) * vec2(1.0, 1.0));
		stars += smoothstep(0.012, 0.0, d) * (0.55 + 0.45 * sin(fk * 1.7));
	}
	float g = clamp(border + corners * 0.8, 0.0, 1.0);
	col = mix(col, gold.rgb, g);
	col = mix(col, gold_dim.rgb, b2 * 0.6);
	col = mix(col, vec3(1.0, 0.95, 0.8), stars * 0.35);
	COLOR = vec4(col, 1.0);
}
