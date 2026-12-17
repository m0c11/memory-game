shader_type sky;

// World-space directions keep the moon and constellations fixed while turning.
void sky() {
	vec3 d = EYEDIR;
	float elevation = max(d.y, 0.0);
	vec3 sky_color = mix(vec3(0.135, 0.214, 0.315), vec3(0.022, 0.047, 0.132), smoothstep(0.0, 0.68, elevation));
	vec3 moon = normalize(vec3(0.98, 0.36, -0.31));
	float radius = length(d - moon);
	sky_color += vec3(0.19, 0.24, 0.32) * exp(-radius * 10.0);
	sky_color += vec3(0.94, 0.89, 0.74) * (1.0 - smoothstep(0.033, 0.036, radius));
	vec2 grid = SKY_COORDS * vec2(360.0, 180.0);
	vec2 cell = floor(grid);
	vec3 h = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	h += dot(h, h.yzx + 33.33);
	vec2 seed = fract((h.xx + h.yz) * h.zy);
	float star = 1.0 - smoothstep(0.0, 0.115, length(fract(grid) - (0.17 + seed * 0.66)));
	sky_color += star * step(0.87, seed.x) * smoothstep(0.07, 0.34, elevation) * 0.82;
	COLOR = sky_color;
}
