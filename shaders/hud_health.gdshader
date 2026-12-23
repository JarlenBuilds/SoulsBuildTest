// Health ring — thick hollow circle that drains as damage accumulates.
// fill = 1.0 (full) .. 0.0 (empty); band above the fill line goes dim.
shader_type canvas_item;

uniform vec4 orb_color : source_color = vec4(0.72, 0.06, 0.06, 1.0);
uniform vec4 empty_color : source_color = vec4(0.12, 0.01, 0.01, 0.35);
uniform float fill : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p);
	// Hollow ring band (inner ~0.30, outer 0.5 of the rect).
	float ring = (1.0 - smoothstep(0.46, 0.5, r)) * smoothstep(0.30, 0.34, r);
	// Drain level: band below the line is filled, above it is empty.
	float filled = 1.0 - smoothstep(fill - 0.505, fill - 0.495, p.y);
	vec4 col = mix(empty_color, orb_color, filled);
	// Bright rims on both edges of the band.
	float rim_o = smoothstep(0.44, 0.47, r) * (1.0 - smoothstep(0.47, 0.5, r));
	float rim_i = smoothstep(0.29, 0.32, r) * (1.0 - smoothstep(0.32, 0.35, r));
	col = mix(col, vec4(orb_color.rgb * 1.6 + vec3(0.15), 1.0), max(rim_o, rim_i));
	COLOR = vec4(col.rgb, col.a * ring);
}
