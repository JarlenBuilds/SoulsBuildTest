// Reality Tear — a shimmering multi-hued slit into a shifting starry
// expanse. No collision; sways like smoke (vertex sway scales up as the
// player walks through/past).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform float sway_amt : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	// Smoke-like sway, strongest toward the top of the tear.
	float lift = clamp(UV.y, 0.0, 1.0);
	float wave = sin(TIME * 0.9 + UV.y * 5.0) * 0.06
		+ sin(TIME * 1.7 + UV.y * 11.0) * 0.03;
	VERTEX.x += (wave + sway_amt * sin(TIME * 2.4 + UV.y * 8.0) * 0.12) * lift;
}

float hash(vec2 c) {
	return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = UV - vec2(0.5);
	float yn = p.y * 2.0;
	// Vertical lens/teardrop: wide middle, pointed tips.
	float half_w = 0.45 * sqrt(max(1.0 - yn * yn, 0.0));
	float edge_dist = (half_w - abs(p.x)) / max(half_w, 0.0001);
	float mask = smoothstep(0.0, 0.12, edge_dist);

	// Shifting starfield inside the tear.
	vec2 suv = UV * vec2(6.0, 10.0);
	vec2 cell = floor(suv);
	float h = hash(cell);
	vec2 sp = vec2(fract(h * 93.9898), fract(h * 47.4321));
	float star = step(0.90, h);
	float d = length(suv - (cell + sp));
	float tw = 0.6 + 0.4 * sin(TIME * (1.0 + h * 2.0) + h * 40.0);
	vec3 col = vec3(0.015, 0.02, 0.06);
	col += star * smoothstep(0.35, 0.0, d) * tw * vec3(0.9, 0.95, 1.1);

	// Multi-hued iridescent shimmer along the rim.
	float rim = 1.0 - smoothstep(0.0, 0.45, edge_dist);
	vec3 irid = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + UV.y * 7.0 + TIME * 0.6);
	col += rim * irid * 0.8;

	// Soft inner glow toward the core.
	col += smoothstep(0.3, 1.0, edge_dist) * vec3(0.05, 0.06, 0.12);

	ALBEDO = col;
	EMISSION = col;
	ALPHA = mask * (0.75 + 0.25 * sin(TIME * 1.3 + UV.y * 3.0));
}
