// Dagger icon — vertical blade with guard and grip (1x2 bag item).
shader_type canvas_item;

uniform vec4 blade_color : source_color = vec4(0.75, 0.76, 0.8, 1.0);
uniform vec4 grip_color : source_color = vec4(0.3, 0.22, 0.12, 1.0);
uniform vec4 guard_color : source_color = vec4(0.7, 0.6, 0.35, 1.0);

float sdBox(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

void fragment() {
	vec2 p = UV - vec2(0.5);
	vec3 col = vec3(0.0);
	float a = 0.0;
	// Grip at the bottom.
	float grip = sdBox(p - vec2(0.0, 0.30), vec2(0.05, 0.12));
	// Crossguard.
	float guard = sdBox(p - vec2(0.0, 0.14), vec2(0.17, 0.035));
	// Blade: tapering triangle-ish box to a point.
	vec2 bp = p - vec2(0.0, -0.10);
	float taper = clamp((0.10 - bp.y) / 0.42, 0.0, 1.0);
	float blade = sdBox(bp, vec2(mix(0.055, 0.008, taper), 0.22));
	// Jagged teeth on one edge.
	float teeth = 0.5;
	for (int k = 0; k < 3; k++) {
		float y = 0.02 - 0.13 * float(k);
		teeth = min(teeth, sdBox(p - vec2(0.07, y), vec2(0.025, 0.03)));
	}
	float d = min(min(grip, guard), min(blade, teeth));
	a = smoothstep(0.006, -0.006, d);
	col = blade_color.rgb;
	col = mix(col, grip_color.rgb, smoothstep(0.006, -0.006, grip));
	col = mix(col, guard_color.rgb, smoothstep(0.006, -0.006, guard));
	// Edge glint.
	float glint = smoothstep(0.012, 0.0, abs(p.x + 0.02)) * step(p.y, -0.05) * step(p.y, -0.38);
	col = mix(col, vec3(1.0), glint * 0.5);
	COLOR = vec4(col, a);
}
