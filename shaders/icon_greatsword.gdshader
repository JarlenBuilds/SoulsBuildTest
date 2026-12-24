// Broken Greatsword icon — horizontal blade with a snapped end (3x1 bag item).
shader_type canvas_item;

uniform vec4 blade_color : source_color = vec4(0.62, 0.64, 0.7, 1.0);
uniform vec4 grip_color : source_color = vec4(0.28, 0.2, 0.12, 1.0);
uniform vec4 guard_color : source_color = vec4(0.55, 0.5, 0.4, 1.0);

float sdBox(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

void fragment() {
	vec2 p = UV - vec2(0.5);
	vec3 col = vec3(0.0);
	float a = 0.0;
	// Grip on the left.
	float grip = sdBox(p - vec2(-0.36, 0.0), vec2(0.10, 0.045));
	// Pommel + crossguard.
	float pommel = length(p - vec2(-0.44, 0.0)) - 0.045;
	float guard = sdBox(p - vec2(-0.24, 0.0), vec2(0.03, 0.14));
	// Main blade heading right.
	float blade = sdBox(p - vec2(0.05, 0.0), vec2(0.28, 0.035));
	// The snapped tip: a jagged offset chunk further right.
	float snap1 = sdBox(p - vec2(0.36, 0.012), vec2(0.06, 0.02));
	float snap2 = sdBox(p - vec2(0.38, -0.015), vec2(0.04, 0.018));
	float d = min(min(min(grip, pommel), min(guard, blade)), min(snap1, snap2));
	a = smoothstep(0.006, -0.006, d);
	col = blade_color.rgb;
	col = mix(col, grip_color.rgb, smoothstep(0.006, -0.006, grip));
	col = mix(col, grip_color.rgb, smoothstep(0.006, -0.006, pommel));
	col = mix(col, guard_color.rgb, smoothstep(0.006, -0.006, guard));
	// Break line: darker at the snap.
	float break_line = smoothstep(0.02, 0.0, abs(p.x - 0.32)) * step(abs(p.y), 0.05);
	col = mix(col, vec3(0.1), break_line * 0.6);
	// Fuller groove down the blade.
	float groove = smoothstep(0.008, 0.0, abs(p.y)) * step(abs(p.x - 0.05), 0.24);
	col = mix(col, vec3(0.35), groove * 0.5);
	COLOR = vec4(col, a);
}
