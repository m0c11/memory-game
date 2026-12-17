shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Shorten the grass before the renderer drops the whole cell.
void vertex() {
	float distance_to_eye = length(MODELVIEW_MATRIX[3].xyz);
	VERTEX.y *= 1.0 - smoothstep(8.5, 13.0, distance_to_eye);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	NORMAL = normalize(VIEW_MATRIX[1].xyz);
	ROUGHNESS = 1.0;
}
