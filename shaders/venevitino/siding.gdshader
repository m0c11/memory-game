shader_type spatial;
render_mode specular_disabled;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local;
varying float variant;
void vertex() {
	local = VERTEX;
	variant = fract(dot(MODEL_MATRIX[3].xz, vec2(0.403,0.271)));
}
void fragment() {
	vec2 uv = vec2(local.x + local.z, local.y + 1.6);
	vec3 wood = texture(grain,uv * vec2(0.38,1.6)).rgb;
	float board = fract(uv.y * 5.2);
	float seam = smoothstep(0.0,0.14,board);
	float shade = mix(0.48,1.0,seam)*(1.0+0.12*smoothstep(0.75,1.0,board));
	vec3 paint = mix(vec3(0.21,0.42,0.49),vec3(0.57,0.31,0.17),smoothstep(0.36,0.61,variant));
	float occlusion = smoothstep(0.0,0.8,uv.y)*(1.0-0.44*smoothstep(2.6,3.2,uv.y));
	ALBEDO = paint*(0.62+wood*0.75)*shade*(0.55+0.45*occlusion);
	ROUGHNESS = 0.9;
}
