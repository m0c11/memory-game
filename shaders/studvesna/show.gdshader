shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform bool floor_surface = false;
uniform float song_time = 0.0;

void fragment() {
	vec2 p = UV - 0.5;
	vec3 rose = vec3(1.0, 0.23, 0.42);
	vec3 violet = vec3(0.39, 0.31, 1.0);
	vec3 gold = vec3(1.0, 0.72, 0.35);
	vec3 hue = mix(rose, violet, smoothstep(-0.25, 0.25, p.x));
	float sway = sin(song_time * 0.65) * 0.028;
	float u = abs(p.x);
	if (floor_surface) {
		float pools = exp(-65.0 * (u - 0.19) * (u - 0.19));
		float seam = smoothstep(0.94, 1.0, fract(UV.y * 16.0));
		float reflection = (0.32 + pools * 0.45) * (1.0 - smoothstep(0.0, 0.68, UV.y));
		vec3 stage = vec3(0.053, 0.047, 0.12) + hue * reflection * (1.0 - 0.23 * seam);
		float edge = abs(UV.y - 0.41);
		ALBEDO = stage + gold * (0.8 * (1.0 - smoothstep(0.003, 0.009, edge)) + 0.24 * exp(-edge * 50.0));
	} else {
		float y = UV.y;
		float beam = abs(u - 0.31 + (0.18 + sway) * y);
		float light = 1.0 - smoothstep(0.0, 0.01 + 0.115 * y, beam);
		float fold = 0.5 + 0.5 * cos(u * 360.0);
		float arc = abs(length(vec2(p.x * 2.85, y - 0.88)) - 0.67);
		vec3 cloth = vec3(0.065, 0.043, 0.145) + hue * (0.05 + 0.23 * y + 0.095 * fold);
		float bulbs = 1.0 - smoothstep(0.030, 0.085, length(vec2(fract(u * 46.0) - 0.5, (y - 0.88) * 18.0)));
		ALBEDO = cloth + hue * light * 0.58 + gold * (bulbs + 0.75 * (1.0 - smoothstep(0.004, 0.011, arc)) + 0.18 * exp(-arc * 25.0));
	}
}
