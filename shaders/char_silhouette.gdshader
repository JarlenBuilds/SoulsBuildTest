// Knight silhouette — a simple armored figure for the inventory panel.
// Coordinates span nearly the full box so the knight FILLS his window.
shader_type canvas_item;

uniform vec4 steel : source_color = vec4(0.35, 0.38, 0.45, 1.0);
uniform vec4 trim : source_color = vec4(0.78, 0.68, 0.42, 1.0);

float sdBox(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

void fragment() {
	// Canvas UVs are y-down; flip so the knight stands upright.
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y);
	vec3 col = vec3(0.0);
	float a = 0.0;
	// Helm near the top edge.
	float head = length(p - vec2(0.0, 0.40)) - 0.105;
	// Torso (tapered breastplate) filling the middle.
	float torso = sdBox(p - vec2(0.0, 0.10), vec2(0.17, 0.24));
	// Shoulders/pauldrons.
	float pauld_l = length(p - vec2(-0.21, 0.29)) - 0.07;
	float pauld_r = length(p - vec2(0.21, 0.29)) - 0.07;
	// Legs reaching the bottom edge.
	float leg_l = sdBox(p - vec2(-0.07, -0.31), vec2(0.06, 0.26));
	float leg_r = sdBox(p - vec2(0.07, -0.31), vec2(0.06, 0.26));
	float body = min(min(min(head, torso), min(pauld_l, pauld_r)), min(leg_l, leg_r));
	// Sword over the back.
	float sword = sdBox(vec2(abs(p.x - 0.26), p.y) - vec2(0.015, 0.30), vec2(0.0));
	float d = min(body, sword);
	a = smoothstep(0.005, -0.005, d);
	col = steel.rgb;
	// Gold trim: belt + helm crest.
	float belt = smoothstep(0.01, 0.0, abs(p.y + 0.02)) * step(abs(p.x), 0.17) * a;
	float crest = smoothstep(0.01, 0.0, abs(p.x)) * step(abs(p.y - 0.47), 0.07) * a;
	col = mix(col, trim.rgb, clamp(belt + crest, 0.0, 1.0));
	// Sword is trim-colored.
	float sw = smoothstep(0.005, -0.005, sword);
	col = mix(col, trim.rgb, sw * 0.8);
	COLOR = vec4(col, a * 0.95);
}
