// ROUND-2 CONCEPT (stylized A) — "GILDED ORRERY": the astrolabe pushed to a
// tilted 3D orrery. Perspective-squashed elliptical rings at staggered
// rotations with strong NEAR/FAR depth grading (near arc bright + thick,
// far arc faint + thin), glowing star studs with real halos, a comet with
// a long tail sweeping an elliptical orbit, nebula core with fine-cell
// polar noise, small planet beads riding the middle ring.
// Budget: 2 loops, 2 noise octaves.
shader_type canvas_item;

uniform vec4 gold : source_color = vec4(0.79, 0.66, 0.35, 1.0);
uniform vec4 gold_bright : source_color = vec4(0.95, 0.86, 0.58, 1.0);
uniform vec4 gold_dim : source_color = vec4(0.42, 0.33, 0.19, 1.0);
uniform vec4 core_color : source_color = vec4(0.95, 0.88, 0.60, 0.55);
uniform vec4 comet_color : source_color = vec4(0.44, 0.84, 0.88, 1.0);
uniform float tilt : hint_range(0.2, 1.0) = 0.52; // vertical squash = perspective
uniform float comet : hint_range(0.0, 1.0) = 1.0;

float hash(vec2 c) {
	return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
}
float vnoise(vec2 c) {
	vec2 i = floor(c);
	vec2 f = fract(c);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV - vec2(0.5);
	if (max(abs(p.x), abs(p.y)) > 0.5) {
		COLOR = vec4(0.0);
	} else {
		float px = 0.003;
		vec3 col = vec3(0.0);
		float mask = 0.0;
		float r = length(p);
		// --- Nebula core: fine-cell polar noise, two octaves, strong glow ---
		float a = atan(p.y, p.x);
		vec2 nc = vec2(a * 14.0, r * 42.0);
		float neb = vnoise(nc) * 0.65 + vnoise(nc * 2.3 + 7.0) * 0.35;
		float core_falloff = 1.0 - smoothstep(0.0, 0.32, r);
		float core = pow(core_falloff, 1.5) * core_color.a;
		col += core_color.rgb * core * (0.6 + neb * 0.8);
		mask = max(mask, core);
		// --- Tilted elliptical rings with near/far depth grading ---
		// The ring plane is squashed by `tilt`; the FRONT (lower) arc of
		// each ellipse is near the viewer -> bright + thick; the back arc
		// is behind the emblem -> faint + thin. That delta sells the 3D.
		for (int k = 0; k < 3; k++) {
			float fk = float(k);
			float rot = 0.55 * fk - 0.35 + TIME * 0.04 * (0.5 + 0.5 * fk);
			float rad = 0.44 - fk * 0.115;
			mat2 rm = mat2(vec2(cos(rot), -sin(rot)), vec2(sin(rot), cos(rot)));
			vec2 q = rm * p;
			q.y /= tilt;
			float er = length(q);
			// Un-rotate q to test which side of the plane center we are on:
			// near = pre-squash y > 0 (front arc).
			vec2 uq = rm * vec2(q.x, q.y * tilt); // back to p-space orientation
			float near = smoothstep(-0.05, 0.05, uq.y);
			float thick = px * mix(0.7, 2.2, near);
			float line = smoothstep(2.0 * thick, 0.6 * thick, abs(er - rad));
			vec3 ring_col = mix(gold_dim.rgb, gold_bright.rgb, near);
			col += ring_col * line * mix(0.45, 1.15, near);
			mask = max(mask, line);
			// Planet bead riding this ring (a small bright orb + halo),
			// orbiting slowly — reads as a moving celestial body.
			float ba = TIME * (0.25 + 0.15 * fk) + fk * 2.1;
			vec2 bq = rm * vec2(cos(ba), sin(ba) * tilt) * rad;
			float bd = length(p - bq);
			float bead = smoothstep(0.014, 0.005, bd);
			float bhalo = smoothstep(0.050, 0.010, bd) * 0.30;
			col += gold_bright.rgb * (bead * 1.3 + bhalo);
			mask = max(mask, bead);
		}
		// --- Outer circular carrying ring + 8 studs with strong halos ---
		float outer = smoothstep(2.2 * px, 0.7 * px, abs(r - 0.47));
		col += gold.rgb * outer;
		mask = max(mask, outer);
		for (int s = 0; s < 8; s++) {
			float sa = float(s) * TAU / 8.0 + TIME * 0.02;
			vec2 sp = vec2(cos(sa), sin(sa)) * 0.47;
			float d = length(p - sp);
			float stud = smoothstep(0.014, 0.005, d);
			float halo = smoothstep(0.055, 0.008, d) * 0.45;
			col += gold_bright.rgb * stud * 1.3 + gold_bright.rgb * halo;
			mask = max(mask, stud + halo * 0.6);
		}
		// --- Comet on a tilted orbit: bright head + LONG fading tail ---
		float ca = TIME * 0.40 + 2.6;
		vec2 cpos = vec2(cos(ca), sin(ca) * tilt) * 0.30;
		float cd = length(p - cpos);
		float head = smoothstep(0.026, 0.006, cd);
		vec2 tail_dir = normalize(vec2(-sin(ca), cos(ca) * tilt));
		float along = dot(p - cpos, -tail_dir);
		float tail = smoothstep(0.34, 0.0, along) * smoothstep(0.045, 0.006, cd)
			* step(0.0, along);
		col += comet_color.rgb * (head * 1.6 + tail * 0.9) * comet;
		mask = max(mask, (head + tail * 0.6) * comet);
		COLOR = vec4(col, clamp(mask, 0.0, 1.0));
	}
}
