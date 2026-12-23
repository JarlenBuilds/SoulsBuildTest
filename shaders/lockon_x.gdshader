// Lock-on X — unlit marker with the soft liquid masking of the stamina
// bar: edges feather out along the arm's thickness, gentle pulse.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 x_color : source_color = vec4(1.0, 0.9, 0.3, 1.0);

void fragment() {
	// Soft mask across the arm's short axis (like the stamina liquid line).
	float soft = smoothstep(0.0, 0.45, UV.y) * (1.0 - smoothstep(0.55, 1.0, UV.y));
	float pulse = 0.7 + 0.3 * sin(TIME * 3.0);
	ALBEDO = x_color.rgb;
	EMISSION = x_color.rgb * pulse;
	ALPHA = x_color.a * (0.2 + 0.8 * soft) * pulse;
}
