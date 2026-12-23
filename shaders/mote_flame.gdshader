// Mote flame — a small mystical blue-gradient flame icon for the mote
// counter. Flickers gently; drawn procedurally, no texture.
shader_type canvas_item;

uniform vec4 flame_hot : source_color = vec4(0.75, 0.85, 1.0, 1.0);
uniform vec4 flame_mid : source_color = vec4(0.35, 0.55, 1.0, 1.0);
uniform vec4 flame_cool : source_color = vec4(0.10, 0.20, 0.55, 1.0);

void fragment() {
	vec2 p = UV - vec2(0.5, 0.35);
	float t = TIME;
	// Flame body: wobbly teardrop, tip swaying with time.
	float sway = sin(t * 2.1 + UV.y * 4.0) * 0.06 + sin(t * 3.7) * 0.02;
	float h = clamp((p.y + 0.35) / 0.7, 0.0, 1.0);  // 0 at base, 1 at tip
	float width = 0.32 * (1.0 - h) * (0.35 + 0.65 * h) + 0.03;
	float d = abs(p.x - sway * h);
	float body = smoothstep(width, width * 0.4, d) * step(p.y, 0.65) * step(-0.35, p.y);
	// Inner hot core.
	float core = smoothstep(width * 0.45, 0.0, d) * step(p.y, 0.2) * step(-0.3, p.y);
	vec3 col = mix(flame_cool.rgb, flame_mid.rgb, clamp(h * 1.4, 0.0, 1.0));
	col = mix(col, flame_hot.rgb, core * 0.9);
	// Flicker.
	float flick = 0.85 + 0.15 * sin(t * 5.0 + UV.x * 3.0);
	COLOR = vec4(col * flick, body * flick);
}
