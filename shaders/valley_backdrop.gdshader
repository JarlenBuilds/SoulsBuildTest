// Valley backdrop — the pale misty SKY half of the cliff vista
// (gradient + horizon glow only; the valley ridges below are REAL
// geometry — cone-silhouette rows added by forest_map._build_cliff).
// NOTE: keep this shader's math UV.y-only. UV.x-dependent expressions
// black the whole quad out under the compatibility renderer.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, fog_disabled;

void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y); // y: 0 bottom .. 1 top
	// Pale misty sky; bright horizon glow at uv 0.5.
	vec3 col = mix(vec3(0.14, 0.17, 0.18), vec3(0.42, 0.46, 0.47),
		smoothstep(0.2, 0.5, uv.y));
	col += vec3(0.55, 0.60, 0.62) * exp(-abs(uv.y - 0.5) * 12.0) * 1.1;
	// Faint nebula hint up high (uv.y only — a soft vertical wash).
	col += smoothstep(0.65, 1.0, uv.y) * vec3(0.10, 0.05, 0.14);
	ALBEDO = col;
	EMISSION = col * 0.6;
	ALPHA = 1.0;
}
