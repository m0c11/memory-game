shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float strength = 1.0;
uniform float contrast = 1.08;
uniform float saturation = 1.10;
void fragment() {
 vec3 c = texture(screen_texture, SCREEN_UV).rgb;
 float luminance = dot(c, vec3(0.2126, 0.7152, 0.0722));
 c = mix(vec3(luminance), c, saturation);
 c = clamp((c - vec3(0.5)) * contrast + vec3(0.5), vec3(0.0), vec3(1.0));
 float edge = smoothstep(0.3, 0.73, length(SCREEN_UV - vec2(0.5)));
 c *= 1.0 - edge * 0.12 * strength;
 COLOR = vec4(c, 1.0);
}
