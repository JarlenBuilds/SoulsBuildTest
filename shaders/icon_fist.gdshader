// Fist icon — a simple knuckled silhouette for the weapon slot.
shader_type canvas_item;

uniform vec4 icon_color : source_color = vec4(0.9, 0.87, 0.8, 1.0);

float box(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(1.0, 1.0);
	// Palm: rounded box in the lower half.
	float palm = box(p - vec2(0.0, 0.08), vec2(0.21, 0.24));
	// Knuckles: four bumps across the top.
	float knuckles = 0.0;
	for (int k = 0; k < 4; k++) {
		float x = -0.15 + 0.1 * float(k);
		knuckles = min(knuckles, length(p - vec2(x, -0.20)) - 0.055);
	}
	// Thumb: bump on the right side.
	float thumb = length(p - vec2(0.22, 0.05)) - 0.07;
	float d = min(min(palm, knuckles), thumb);
	float m = smoothstep(0.01, -0.01, d);
	// Wrist line detail.
	float line = smoothstep(0.012, 0.0, abs(p.y - 0.02)) * step(abs(p.x), 0.18);
	vec3 col = icon_color.rgb;
	col *= 1.0 - line * 0.4;
	COLOR = vec4(col, m);
}
