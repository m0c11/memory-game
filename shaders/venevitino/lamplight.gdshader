shader_type spatial;
render_mode unshaded;
varying vec3 local;
varying float variation;
void vertex() {
	local = VERTEX;
	variation = fract(dot(MODEL_MATRIX[3].xz, vec2(0.271,0.081)));
}
void fragment() {
	float x = abs(local.x)>3.5 ? local.z : local.x;
	float y = clamp((local.y-1.31)/1.04,0.0,1.0);
	float blind = smoothstep(0.74,0.78,y);
	float fabric = 0.91+0.09*cos(x*34.0);
	float glow = 1.0 - 0.43*abs(y-0.5) - 0.45*blind;
	vec3 light = mix(vec3(1.0,0.51,0.16), vec3(1.0,0.81,0.49),y);
	ALBEDO = light*fabric*glow*(0.69+0.48*variation);
}
