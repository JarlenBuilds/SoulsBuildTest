// Rylm vignette — soft colored glow around the screen edges that
// identifies which Rylm the player's hitbox currently occupies.
// Driven by PhasingPoC: set shader_parameter/edge_color (alpha = strength).
shader_type canvas_item;

uniform vec4 edge_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform float edge_width : hint_range(0.1, 0.6) = 0.42;
uniform float edge_softness : hint_range(0.05, 0.5) = 0.3;

void fragment() {
	float d = distance(UV, vec2(0.5));
	float v = smoothstep(edge_width, edge_width + edge_softness, d);
	COLOR = vec4(edge_color.rgb, edge_color.a * v);
}
