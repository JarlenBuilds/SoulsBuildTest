// Knight silhouette — a simple armored figure for the inventory panel.
shader_type canvas_item;

uniform vec4 steel : source_color = vec4(0.35, 0.38, 0.45, 1.0);
uniform vec4 trim : source_color = vec4(0.78, 0.68, 0.42, 1.0);

float sdBox(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

void fragment() {
	// Canvas UVs are y-down; flip so the knight stands upright, and zoom
	// so the figure FILLS the representation box.
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) / 0.62;
	vec3 col = vec3(0.0);
	float a = 0.0;
	// Helm.
	float head = length(p - vec2(0.0, 0.36)) - 0.085;
	// Torso (tapered breastplate).
	float torso = sdBox(p - vec2(0.0, 0.12), vec2(0.13, 0.17));
	// Shoulders/pauldrons.
	float pauld_l = length(p - vec2(-0.16, 0.24)) - 0.055;
	float pauld_r = length(p - vec2(0.16, 0.24)) - 0.055;
	// Legs.
	float leg_l = sdBox(p - vec2(-0.05, -0.19), vec2(0.045, 0.16));
	float leg_r = sdBox(p - vec2(0.05, -0.19), vec2(0.045, 0.16));
	float body = min(min(min(head, torso), min(pauld_l, pauld_r)), min(leg_l, leg_r));
	// Sword hilt over the back.
	float sword = sdBox(vec2(abs(p.x - 0.19), p.y) - vec2(0.012, 0.2), vec2(0.0));
	float d = min(body, sword);
	a = smoothstep(0.005, -0.005, d);
	col = steel.rgb;
	// Gold trim: chest line + belt.
	float belt = smoothstep(0.008, 0.0, abs(p.y + 0.02)) * step(abs(p.x), 0.13) * a;
	float crest = smoothstep(0.008, 0.0, abs(p.x)) * step(abs(p.y - 0.42), 0.05) * a;
	col = mix(col, trim.rgb, clamp(belt + crest, 0.0, 1.0));
	// Sword is trim-colored.
	float sw = smoothstep(0.005, -0.005, sword);
	col = mix(col, trim.rgb, sw * 0.8);
	COLOR = vec4(col, a * 0.95);
}
