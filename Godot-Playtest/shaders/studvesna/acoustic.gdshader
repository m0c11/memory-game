shader_type spatial;
render_mode unshaded, cull_disabled;

varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = vec2(world.z, world.y);
	float s = fract(p.x * 5.0);
	float slat = smoothstep(0.04, 0.18, s) * (1.0 - smoothstep(0.86, 0.98, s));
	float height = smoothstep(0.0, 5.8, p.y);
	float wash = 0.52 + 0.48 * cos((p.x - 0.6) * 1.74533);
	vec3 wood = mix(vec3(0.17,0.12,0.13),vec3(0.62,0.38,0.24),height);
	wood *= 0.8 + 0.20 * slat;
	wood += vec3(0.38,0.30,0.18) * wash * height * height;
	float rail = abs(p.y - 1.25);
	vec3 surface = mix(vec3(0.065,0.10,0.17), wood, smoothstep(1.2,1.3,p.y));
	ALBEDO = surface + vec3(0.91,0.56,0.19) * (0.83 * (1.0 - smoothstep(0.012,0.033,rail)) + 0.18 * exp(-rail * 5.0));
}
