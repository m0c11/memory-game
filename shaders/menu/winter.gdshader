shader_type canvas_item;
render_mode unshaded;
uniform bool motion = true;
uniform sampler2D landscape : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D snowfall : filter_linear, repeat_enable;

void fragment() {
	vec2 p = UV;
	float t = motion ? TIME : 0.0;
	vec3 scene = texture(landscape, p).rgb;
	vec2 grid = p * vec2(2.5, 1.40625);
	float fine = texture(snowfall, grid * 1.4 - vec2(0.012, 0.046) * t).a;
	float near_snow = texture(snowfall, grid + vec2(0.28, 0.4) - vec2(-0.027, 0.075) * t).a;
	float light = mix(0.32, 0.85, smoothstep(0.27, 0.65, p.x));
	COLOR = vec4(mix(scene, vec3(0.92, 0.97, 1.0), light * (0.50 * fine + near_snow)), 1.0);
}
