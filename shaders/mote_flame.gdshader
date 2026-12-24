// Mote flame — a small mystical blue-gradient flame for the mote
// counter. Lies HORIZONTAL (thick base at the left under the digits,
// tail flicking away to the right); drawn procedurally, no texture.
shader_type canvas_item;

uniform vec4 flame_hot : source_color = vec4(0.75, 0.85, 1.0, 1.0);
uniform vec4 flame_mid : source_color = vec4(0.35, 0.55, 1.0, 1.0);
uniform vec4 flame_cool : source_color = vec4(0.10, 0.20, 0.55, 1.0);

void fragment() {
	vec2 p = UV - vec2(0.5);
	float t = TIME;
	// Flame along X: base (thick, hot) at the left, tail flicking right.
	float x = p.x + 0.5;  // 0 at the left edge, 1 at the right
	float sway = sin(t * 2.1 + x * 5.0) * 0.07 * x + sin(t * 3.7) * 0.02 * x;
	float d = abs(p.y - sway);
	float width = 0.34 * (1.0 - x) * (0.35 + 0.65 * x) + 0.035;
	float body = smoothstep(width, width * 0.4, d) * step(x, 0.92) * step(0.04, x);
	float core = smoothstep(width * 0.45, 0.0, d) * step(x, 0.45) * step(0.1, x);
	vec3 col = mix(flame_cool.rgb, flame_mid.rgb, clamp(x * 1.4, 0.0, 1.0));
	col = mix(col, flame_hot.rgb, core * 0.9);
	float flick = 0.85 + 0.15 * sin(t * 5.0 + p.y * 3.0);
	COLOR = vec4(col * flick, body * flick);
}
