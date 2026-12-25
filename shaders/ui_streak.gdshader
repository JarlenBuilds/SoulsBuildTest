// Teal highlight streak — the glow underline beneath a selected menu
// entry (Rylm1's CONTINUE). A bright core with soft cyan falloff and a
// slow shimmering pulse.
shader_type canvas_item;

uniform vec4 streak : source_color = vec4(0.44, 0.84, 0.88, 1.0);

void fragment() {
	vec2 p = UV - vec2(0.5);
	// Horizontal band: bright core line, soft glow above/below.
	float core = smoothstep(0.06, 0.0, abs(p.y));
	float glow = smoothstep(0.5, 0.0, abs(p.y)) * 0.4;
	// Tapered ends + shimmer along the length.
	float len_fade = smoothstep(0.0, 0.25, p.x + 0.5) * (1.0 - smoothstep(0.75, 1.0, p.x + 0.5));
	float shimmer = 0.75 + 0.25 * sin(TIME * 3.0 + p.x * 20.0);
	vec3 col = streak.rgb * (core * 1.4 + glow) * len_fade * shimmer;
	// Opaque core: with <1.0 alpha the streak blended with the background
	// behind it, so it read dimmer the darker the backdrop got lower in
	// the UI (Jarlen, Dec 25). Core line now clamps to full alpha —
	// every selection streak is equally bright at any position.
	COLOR = vec4(col, clamp(core * 1.6 + glow * 0.5, 0.0, 1.0) * len_fade * shimmer);
}
