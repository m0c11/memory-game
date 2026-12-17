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
 // Gold highlights and cooler shadows, in the existing pixel-sharp pass.
 c += vec3(0.074, 0.027, -0.035) * luminance + vec3(0.002, 0.008, 0.045) * (1.0 - luminance);
 vec2 corner = SCREEN_UV - vec2(0.5);
 float edge = smoothstep(0.08, 0.52, dot(corner,corner));
 c *= 1.0 - edge * 0.20 * strength;
 COLOR = vec4(c, 1.0);
}
