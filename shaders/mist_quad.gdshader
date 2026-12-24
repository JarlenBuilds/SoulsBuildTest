// Soft drifting mist billboard — a wide translucent quad of layered
// noise fog for the forest's thick air.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 mist : source_color = vec4(0.62, 0.68, 0.70, 1.0);
uniform float drift = 0.0;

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
	float t = TIME * 0.05 + drift;
	float n = vnoise(vec2(uv.x * 3.0 + t, uv.y * 2.0 - t * 0.6)) * 0.65
		+ vnoise(vec2(uv.x * 7.0 - t * 1.4, uv.y * 4.0)) * 0.35;
	// Soft rounded mask so the quad edge vanishes.
	float mask = smoothstep(1.0, 0.25, length((uv - vec2(0.5)) * vec2(1.0, 1.6)) * 2.0);
	float a = mask * n * 0.22;
	ALBEDO = mist.rgb;
	ALPHA = clamp(a, 0.0, 0.35);
}
