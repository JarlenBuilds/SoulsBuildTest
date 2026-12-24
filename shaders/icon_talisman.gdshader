// Talisman icon — a badge/shield with an eye inside.
shader_type canvas_item;

uniform vec4 badge_color : source_color = vec4(0.72, 0.62, 0.34, 1.0);
uniform vec4 badge_dark : source_color = vec4(0.35, 0.28, 0.12, 1.0);
uniform vec4 eye_white : source_color = vec4(0.92, 0.9, 0.82, 1.0);
uniform vec4 pupil : source_color = vec4(0.05, 0.05, 0.08, 1.0);

float sdBox(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

void fragment() {
	vec2 p = UV - vec2(0.5);
	// Badge: a shield — wide box top tapering to a point at the bottom.
	vec2 bp = p;
	bp.y += 0.05;
	float taper = clamp((bp.y + 0.1) / 0.4, 0.0, 1.0);
	vec2 b = vec2(mix(0.30, 0.10, taper), 0.34);
	float badge = sdBox(bp, b);
	// Rounded shoulders: cut off the top corners.
	float cut = sdBox(bp - vec2(0.0, 0.45), vec2(0.4, 0.2));
	badge = max(badge, -cut);
	float m = smoothstep(0.008, -0.008, badge);
	vec3 col = badge_color.rgb;
	// Inner rim darkening.
	float rim = smoothstep(-0.03, 0.0, abs(badge));
	col = mix(col, badge_dark.rgb, rim * 0.8);
	// The eye: almond shape + pupil.
	float almond = abs(length(p * vec2(1.0, 1.9)) - 0.16) - 0.07;
	float eye = smoothstep(0.006, -0.006, almond);
	float iris = length(p) - 0.075;
	float pupil_m = smoothstep(0.005, -0.005, iris);
	col = mix(col, eye_white.rgb, eye * 0.95);
	col = mix(col, pupil.rgb, pupil_m);
	// Eyelid line above the eye.
	float lid = smoothstep(0.006, 0.0, abs(p.y + 0.20 + 0.02 * p.x * p.x)) * step(abs(p.x), 0.2);
	col = mix(col, badge_dark.rgb, lid);
	COLOR = vec4(col, m);
}
