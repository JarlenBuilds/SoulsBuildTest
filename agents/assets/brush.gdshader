shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	vec3 pigment = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) { pigment = pow(pigment, vec3(2.2)); }
	float grain = sin(local.x*155.0 + local.z*97.0 + 2.8*sin(local.y*12.0 + local.x*25.0));
	float lift = smoothstep(0.04, 1.24, local.y);
	ALBEDO = pigment * (0.72 + 0.28*lift + 0.09*grain);
	ROUGHNESS = 0.87;
	// Soft reflected ground light on the upper foliage, before environment fog.
	float leaf = smoothstep(0.0,0.08,pigment.g-pigment.r);
	EMISSION = ALBEDO * lift * mix(0.075,0.32,leaf);
}
