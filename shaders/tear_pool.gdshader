// Tear pool — the glowing liquid pool beneath a Reality Tear (Rylm2):
// galaxy-tinted light pooling on the stone, nebula colors swirling,
// pulse rings expanding outward, and a bright core where the ribbon of
// light lands.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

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
	vec2 p = UV - vec2(0.5);
	float r = length(p) * 2.0; // 0 center .. 1 rim
	float t = TIME;
	float a = atan(p.y, p.x);

	// Pool mask: soft circular edge, wet-stone bleed.
	float pool = smoothstep(1.0, 0.55, r);
	// Swirling nebula tint: pink/magenta + indigo/cyan.
	float spin = a + log(max(r, 0.05)) * 1.8 + t * 0.22;
	float neb = vnoise(vec2(spin * 2.0, r * 4.0 - t * 0.12)) * 0.65
		+ vnoise(vec2(spin * 4.0, r * 7.0 + t * 0.08)) * 0.35;
	float swirl = sin(spin * 2.0) * 0.5 + 0.5;
	vec3 col = mix(vec3(0.55, 0.15, 0.65), vec3(0.15, 0.35, 0.85), swirl)
		* neb * 0.5;
	// Bright core where the light ribbon lands.
	col += vec3(0.95, 0.9, 1.0) * exp(-r * 4.5) * 1.1;
	// Expanding pulse rings.
	float rings = sin(r * 14.0 - t * 1.8) * 0.5 + 0.5;
	col += rings * pool * vec3(0.5, 0.25, 0.8) * 0.35;
	// Faint star specks reflected in the liquid.
	float speck = step(0.93, hash(floor(p * 24.0) + 3.0));
	col += speck * pool * vec3(0.9, 0.9, 1.1) * 0.5;

	ALBEDO = col;
	EMISSION = col * 1.15;
	ALPHA = clamp(pool * (0.28 + neb * 0.25 + exp(-r * 4.5) * 0.5), 0.0, 0.95);
}
