// Procedural mud — world-space value-noise breakup with darker wet
// patches, so large ground slabs stop looking like flat colored boxes.
shader_type spatial;

uniform vec3 base_color : source_color = vec3(0.21, 0.15, 0.09);
uniform float noise_scale = 0.35;
uniform float patch_scale = 0.07;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = world_pos.xz;
	float n = vnoise(wp * noise_scale) * 0.6 + vnoise(wp * noise_scale * 3.7) * 0.4;
	// Wet, darker patches pooled in the low-frequency noise.
	float patch = smoothstep(0.58, 0.75, vnoise(wp * patch_scale + vec2(13.0, 7.0)));
	vec3 col = base_color * (0.65 + 0.55 * n);
	col = mix(col, base_color * 0.45, patch);
	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.55, patch);
}
