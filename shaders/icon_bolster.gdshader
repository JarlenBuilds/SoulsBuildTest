// Bolster status icon — a small status box with a lightning bolt
// striking through it. Rank (roman numerals) is drawn by the caller.
shader_type canvas_item;

uniform vec4 box_color : source_color = vec4(0.1, 0.12, 0.2, 1.0);
uniform vec4 bolt_color : source_color = vec4(0.95, 0.85, 0.35, 1.0);
uniform vec4 border_color : source_color = vec4(0.8, 0.7, 0.44, 1.0);

float sdBox(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

// Box centered at `c`, rotated by `ang`.
float rot_box(vec2 p, vec2 c, float ang, vec2 b) {
	vec2 q = p - c;
	float co = cos(ang), si = sin(ang);
	q = vec2(co * q.x - si * q.y, si * q.x + co * q.y);
	return sdBox(q, b);
}

void fragment() {
	vec2 p = UV - vec2(0.5);
	// Status box.
	float box = sdBox(p, vec2(0.36, 0.36));
	float m = smoothstep(0.006, -0.006, box);
	vec3 col = box_color.rgb;
	// Border.
	float brd = smoothstep(-0.05, -0.02, box) * smoothstep(0.01, -0.02, box);
	col = mix(col, border_color.rgb, brd);
	// Lightning bolt: a zig-zag of two rotated bars breaking out of the
	// top of the box and striking through it.
	float s1 = rot_box(p, vec2(-0.04, 0.26), 0.6, vec2(0.035, 0.16));
	float s2 = rot_box(p, vec2(0.06, 0.02), -0.55, vec2(0.035, 0.20));
	float s3 = rot_box(p, vec2(-0.05, -0.22), 0.7, vec2(0.03, 0.14));
	float bolt_d = min(min(s1, s2), s3);
	float bm = smoothstep(0.008, -0.008, bolt_d);
	col = mix(col, bolt_color.rgb, bm);
	COLOR = vec4(col, m);
}
