// Health orb — red circle that drains as damage accumulates.
// fill = 1.0 (full) .. 0.0 (empty), measured from the bottom of the disc.
shader_type canvas_item;

uniform vec4 orb_color : source_color = vec4(0.72, 0.06, 0.06, 1.0);
uniform vec4 empty_color : source_color = vec4(0.12, 0.01, 0.01, 0.55);
uniform float fill : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p);
	// Disc mask with soft edge.
	float disc = 1.0 - smoothstep(0.46, 0.5, r);
	// Drain level: filled below the line, empty above.
	float filled = 1.0 - smoothstep(fill - 0.505, fill - 0.495, p.y);
	vec4 col = mix(empty_color, orb_color, filled);
	// Bright rim ring.
	float rim = smoothstep(0.42, 0.46, r) * (1.0 - smoothstep(0.46, 0.5, r));
	col = mix(col, vec4(orb_color.rgb * 1.6 + vec3(0.15), 1.0), rim);
	COLOR = vec4(col.rgb, col.a * disc);
}
