// Overcast night sky for the forest — heavy green-grey cloud cover with
// a faint cold nebula bleeding through the gaps (the concept art's
// oppressive sky). sky shader.
shader_type sky;

uniform vec4 cloud_dark : source_color = vec4(0.055, 0.075, 0.08, 1.0);
uniform vec4 cloud_lit : source_color = vec4(0.13, 0.16, 0.17, 1.0);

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

float fbm(vec2 c) {
	return vnoise(c) * 0.55 + vnoise(c * 2.3) * 0.3 + vnoise(c * 5.1) * 0.15;
}

void sky() {
	vec3 dir = EYEDIR;
	float t = TIME;
	// Project the direction into a scrolling cloud plane.
	vec2 cuv = vec2(dir.x / max(abs(dir.y) + 0.35, 0.2), dir.z / max(abs(dir.y) + 0.35, 0.2));
	float n = fbm(cuv * 1.4 + vec2(t * 0.006, t * 0.004));
	float n2 = fbm(cuv * 3.1 - vec2(t * 0.009, 0.0));
	float clouds = n * 0.7 + n2 * 0.3;
	vec3 col = mix(cloud_dark.rgb, cloud_lit.rgb, smoothstep(0.3, 0.8, clouds));
	// Horizon glow: cold pale light where the forest mist gathers.
	float horizon = 1.0 - abs(dir.y);
	col += vec3(0.10, 0.13, 0.13) * pow(horizon, 3.0) * 0.6;
	// A faint nebula bleeding through the cloud gaps, high in the sky.
	float gap = smoothstep(0.55, 0.85, n2);
	col += gap * vec3(0.10, 0.06, 0.16) * smoothstep(0.1, 0.7, dir.y) * 0.8;
	// Sparse stars visible only through the thinnest gaps.
	vec2 sc = dir.xz / max(dir.y, 0.15) * 40.0;
	float h = hash(floor(sc));
	float star = step(0.985, h) * gap * smoothstep(0.15, 0.6, dir.y);
	col += star * vec3(0.8, 0.85, 1.0) * 0.5;
	COLOR = col;
}
