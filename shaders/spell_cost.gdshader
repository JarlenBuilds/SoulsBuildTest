// Spell cost display — two full mana bars as a semicircular band around
// the TOP of the spell artwork. The pair represents a 2-bar capacity:
// fill sweeps left to right proportionally to the spell's mana cost
// (1 bar = first bar full, second empty; a quarter-bar spell fills a
// quarter of the first bar). Static decoration — never player mana.
shader_type canvas_item;

uniform float cost_bars = 0.0;  // 0..2
uniform vec4 bar_fill : source_color = vec4(0.25, 0.5, 0.95, 1.0);
uniform vec4 bar_empty : source_color = vec4(0.04, 0.05, 0.12, 0.85);

void fragment() {
	// Square the UV around the top of the box so the band is circular.
	vec2 p = UV - vec2(0.5, 1.0);
	float r = length(p);
	float band = smoothstep(0.40, 0.43, r) * (1.0 - smoothstep(0.52, 0.55, r));
	// Only the top semicircle (y above the box's vertical midline).
	float top = step(0.0, p.y + 0.5) * step(UV.y, 0.62);
	// Angle: -90 (left) .. +90 (right) mapped to 0..1 across the arc.
	float ang = atan(p.x, p.y);  // -PI/2..PI/2 in the top half
	float t = (ang / 1.5707963 + 1.0) * 0.5;  // 0..1
	// Two bars across the semicircle: bar units = t * 2.
	float units = t * 2.0;
	float filled = smoothstep(units - 0.03, units + 0.03, cost_bars);
	vec3 col = mix(bar_empty.rgb, bar_fill.rgb, filled);
	float a = band * top;
	// Midpoint tick between the two bars.
	float tick = smoothstep(0.006, 0.0, abs(t - 0.5)) * band * top;
	col = mix(col, vec3(0.9), tick * 0.6);
	COLOR = vec4(col, a * 0.95);
}
