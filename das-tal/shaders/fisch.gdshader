shader_type spatial;
// Fische: der Koerper schlaengelt, hinten mehr als vorn
render_mode cull_disabled;
void vertex() {
	float t = TIME * 9.0 + float(INSTANCE_ID) * 1.7;
	VERTEX.x += sin(t + VERTEX.z * 16.0) * 0.022 * smoothstep(0.10, -0.20, VERTEX.z);
}
void fragment() {
	ALBEDO = COLOR.rgb * COLOR.rgb;
	ROUGHNESS = 0.4;
	SPECULAR = 0.5;
}
