// Rylm menu panel backdrop — warm charcoal-stone with the reference's
// clean gold linework: one crisp gold border plus a fainter inner
// hairline, and a small diamond stud in each corner. No crosses, no
// clutter — stone, grain, gold.
shader_type canvas_item;

uniform vec4 stone_top : source_color = vec4(0.16, 0.125, 0.085, 1.0);
uniform vec4 stone_bottom : source_color = vec4(0.10, 0.075, 0.05, 1.0);
uniform vec4 gold : source_color = vec4(0.79, 0.66, 0.35, 1.0);
uniform vec4 gold_dim : source_color = vec4(0.45, 0.36, 0.21, 1.0);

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
	vec2 uv = UV;
	// Warm stone with a vertical falloff and fine grain.
	vec3 col = mix(stone_top.rgb, stone_bottom.rgb, uv.y);
	float grain = vnoise(uv * vec2(340.0, 340.0)) * 0.6
		+ vnoise(uv * vec2(90.0, 90.0)) * 0.4;
	col *= 0.94 + grain * 0.12;
	// Gentle center lift so panels read lit from within.
	float center = 1.0 - length(uv - vec2(0.5)) * 0.9;
	col *= 0.92 + 0.14 * clamp(center, 0.0, 1.0);

	// Aspect-corrected edge distance so the border is the same pixel
	// width on all four sides (typical panel aspect ~1.6).
	vec2 asp = vec2(1.6, 1.0);
	float d = min(min(uv.x, 1.0 - uv.x) * asp.x,
		min(uv.y, 1.0 - uv.y) * asp.y);
	// Crisp outer gold line + fainter inner hairline (double border).
	float px = 0.0016;
	float line1 = smoothstep(2.2 * px, 1.4 * px, abs(d - 2.6 * px));
	float line2 = smoothstep(2.6 * px, 1.6 * px, abs(d - 6.8 * px));
	float border = line1 + line2 * 0.45;

	// Small diamond studs at the four corners of the outer border.
	float studs = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 c = vec2(float(i / 2), float(i % 2));
		vec2 cp = (uv - mix(vec2(2.6 * px / asp.x), vec2(1.0) - vec2(2.6 * px / asp.x), c)) * asp;
		float diamond = abs(cp.x) + abs(cp.y);
		studs += smoothstep(5.5 * px, 3.0 * px, diamond);
	}

	col = mix(col, gold.rgb, clamp(border, 0.0, 1.0));
	col = mix(col, gold_dim.rgb, line2 * 0.35);
	col = mix(col, gold.rgb * 1.15, studs * 0.9);
	COLOR = vec4(col, 1.0);
}
