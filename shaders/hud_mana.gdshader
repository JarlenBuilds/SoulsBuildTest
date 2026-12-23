// Mana gauge — four pie slices (5 mana each) inside the health ring.
// fill0..fill3 = fill fraction of each bar, clockwise from the top.
// Each slice drains from the outer rim toward the center.
shader_type canvas_item;

uniform vec4 mana_color : source_color = vec4(0.25, 0.5, 0.95, 1.0);
uniform vec4 empty_color : source_color = vec4(0.02, 0.03, 0.08, 0.45);
uniform float fill0 : hint_range(0.0, 1.0) = 1.0;
uniform float fill1 : hint_range(0.0, 1.0) = 1.0;
uniform float fill2 : hint_range(0.0, 1.0) = 1.0;
uniform float fill3 : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p);
	// Sits inside the health ring's inner radius (~0.30 of the rect).
	float disc = 1.0 - smoothstep(0.265, 0.29, r);
	// Angle clockwise from the top, normalized 0..1 across four slices.
	float a = atan(p.x, -p.y);
	if (a < 0.0) {
		a += TAU;
	}
	a /= TAU;
	float f;
	if (a < 0.25) {
		f = fill0;
	} else if (a < 0.5) {
		f = fill1;
	} else if (a < 0.75) {
		f = fill2;
	} else {
		f = fill3;
	}
	// Radial fill: full slice reaches the rim, depleted shrinks to center.
	float filled = 1.0 - smoothstep(f * 0.28 - 0.012, f * 0.28 + 0.012, r);
	vec4 col = mix(empty_color, mana_color, filled);
	// Faint divider spokes between slices.
	float spoke = 4.0 * abs(fract(a * 4.0 + 0.5) - 0.5) / fwidth(a * 4.0);
	col = mix(vec4(0.0, 0.0, 0.0, 0.6), col, clamp(spoke, 0.0, 1.0));
	COLOR = vec4(col.rgb, col.a * disc);
}
