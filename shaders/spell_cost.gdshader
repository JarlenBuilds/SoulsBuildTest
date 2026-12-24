// Spell cost display — two full mana bars as a semicircular band hugging
// the TOP of the spell artwork window. The pair is a 2-bar capacity:
// the "liquid" level fills left to right proportionally to the spell's
// mana cost (1 bar = first bar full, second empty; a quarter-bar spell
// fills a quarter of the first). Static decoration — never player mana.
shader_type canvas_item;

uniform float cost_bars = 0.0;  // 0..2
uniform vec4 bar_fill : source_color = vec4(0.25, 0.5, 0.95, 1.0);
uniform vec4 bar_empty : source_color = vec4(0.04, 0.05, 0.12, 0.85);

void fragment() {
	// Band ATTACHED to the top edge: circle centered high in the window.
	vec2 p = UV - vec2(0.5, 0.12);
	float r = length(p);
	float band = smoothstep(0.18, 0.21, r) * (1.0 - smoothstep(0.29, 0.32, r));
	// Angle across the top arc: -PI/2 (left) .. +PI/2 (right) -> 0..1.
	float ang = atan(p.x, p.y);
	float t = (ang / 1.5707963 + 1.0) * 0.5;
	// Two bars across the arc: bar units = t * 2.
	float units = t * 2.0;
	// Liquid: filled below the cost level, with a bright meniscus line
	// at the level itself so the amount reads clearly.
	float filled = smoothstep(units - 0.02, units + 0.02, cost_bars);
	vec3 col = mix(bar_empty.rgb, bar_fill.rgb, filled);
	float meniscus = smoothstep(0.015, 0.0, abs(units - cost_bars))
		* step(0.001, cost_bars);
	col = mix(col, vec3(0.7, 0.85, 1.0), meniscus);
	// Midpoint tick between the two bars.
	float tick = smoothstep(0.006, 0.0, abs(t - 0.5)) * band;
	col = mix(col, vec3(0.9), tick * 0.6);
	COLOR = vec4(col, band * 0.95);
}
