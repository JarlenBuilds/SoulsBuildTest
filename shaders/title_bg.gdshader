// Title screen backdrop — Rylm1: a nebula night sky over silhouetted
// pine ridges, ground mist, and a heavy vignette. Everything drawn
// in-shader; the game hides completely behind it.
shader_type canvas_item;

uniform vec4 sky_top : source_color = vec4(0.02, 0.03, 0.07, 1.0);
uniform vec4 sky_low : source_color = vec4(0.07, 0.09, 0.14, 1.0);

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

// Pine skyline: repeating triangular spires jittered by noise — real
// conifer silhouettes, not smooth hills.
float treeline(vec2 uv, float base_y, float spike_w, float h_var, float seed) {
	// Sawtooth spikes across x, each with its own height from noise.
	float x = uv.x * 320.0 + seed * 71.0;
	float cell = floor(x / spike_w);
	float fr = fract(x / spike_w);
	// Triangle: peak at cell center.
	float tri = 1.0 - abs(fr * 2.0 - 1.0);
	float h = base_y - h_var * (0.35 + 0.65 * hash(vec2(cell, seed)));
	return smoothstep(h - 0.006, h + 0.004, uv.y - tri * h_var * 0.85 + 0.0);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	// Sky gradient.
	vec3 col = mix(sky_low.rgb, sky_top.rgb, smoothstep(0.25, 0.0, uv.y));
	// Nebula band sweeping diagonally (the reference's milky way).
	float band = uv.y + uv.x * 0.35 - 0.28;
	float neb = vnoise(vec2(uv.x * 6.0, band * 9.0 + t * 0.01)) * 0.7
		+ vnoise(vec2(uv.x * 13.0, band * 18.0)) * 0.3;
	float neb_mask = exp(-abs(band) * 4.5);
	col += neb_mask * neb * vec3(0.44, 0.22, 0.50);
	col += neb_mask * vec3(0.12, 0.16, 0.32) * 0.7;
	// Stars: two layers, twinkle.
	for (int l = 0; l < 2; l++) {
		vec2 s = uv * vec2(220.0, 120.0) + float(l) * 37.0;
		vec2 cell = floor(s);
		float h = hash(cell + float(l) * 91.0);
		vec2 sp = vec2(fract(h * 93.9898), fract(h * 47.4321));
		float star = step(0.955 - float(l) * 0.02, h);
		float d = length(s - (cell + sp));
		float tw = 0.5 + 0.5 * sin(t * (0.6 + h * 2.0) + h * 50.0);
		col += star * smoothstep(0.35, 0.0, d) * tw * (0.8 + float(l) * 0.4)
			* vec3(0.9, 0.93, 1.1);
	}
	// Distant ridge (lighter, hazier) then near treeline (near-black).
	float far_tree = treeline(vec2(uv.x, uv.y), 0.56, 26.0, 0.10, 3.0);
	col = mix(col, vec3(0.045, 0.055, 0.07), far_tree * 0.85);
	float near_tree = treeline(vec2(uv.x, uv.y), 0.70, 14.0, 0.16, 11.0);
	col = mix(col, vec3(0.012, 0.014, 0.018), near_tree);
	// Ground mist drifting above the treeline.
	float mist = smoothstep(0.86, 0.62, uv.y)
		* (0.5 + 0.5 * vnoise(vec2(uv.x * 5.0 + t * 0.03, uv.y * 9.0)));
	col += mist * vec3(0.16, 0.19, 0.22) * (1.0 - near_tree);
	// Vignette.
	float vig = 1.0 - length((uv - vec2(0.5)) * vec2(1.15, 1.35));
	col *= clamp(vig * 1.35, 0.0, 1.0);
	COLOR = vec4(col, 1.0);
}
