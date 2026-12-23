// Slash arc — a crescent of light sweeping with the attack.
// progress: 0..1 drives the sweep; fades out at the end.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 slash_color : source_color = vec4(0.95, 0.92, 0.8, 1.0);

void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p);
	// Crescent band.
	float band = (1.0 - smoothstep(0.30, 0.36, r)) * smoothstep(0.16, 0.22, r);
	// Sweep angle: arc travels counter-clockwise with progress.
	float ang = atan(p.y, p.x);
	float a01 = fract(ang / TAU + 0.75);
	float head = progress * 1.3;
	float tail = max(head - 0.5, 0.0);
	float arc = step(a01, head) * step(tail, a01);
	float soft = smoothstep(tail, tail + 0.06, a01) * (1.0 - smoothstep(head - 0.06, head, a01));
	float fade = 1.0 - smoothstep(0.75, 1.0, progress);
	vec3 col = slash_color.rgb * (1.2 + soft * 0.8);
	ALPHA = band * clamp(soft + arc * 0.4, 0.0, 1.0) * fade;
	ALBEDO = col;
	EMISSION = col;
}
