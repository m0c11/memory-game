shader_type spatial;
render_mode specular_disabled;
uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D lighting : repeat_disable, filter_linear_mipmap;
varying vec2 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}
void fragment() {
	vec3 base = texture(grass,world*0.37).rgb;
	vec3 blades = texture(grass,world*2.3).rgb;
	float patches = smoothstep(0.13,0.38,texture(grass,world*0.046).g);
	vec3 tint = mix(vec3(0.4,0.64,0.61),vec3(0.91,0.92,0.58),patches);
	vec2 exposure = texture(lighting,(world+vec2(24.0,0.0))/256.0).rg;
	ALBEDO = (base*0.52+blades*0.48)*tint*mix(0.39,1.0,exposure.r);
	EMISSION = vec3(0.19,0.098,0.032)*exposure.g*(0.6+blades.g);
	NORMAL_MAP = texture(detail,world*1.65).rgb;
	NORMAL_MAP_DEPTH = 0.7;
	ROUGHNESS = 0.97;
}
