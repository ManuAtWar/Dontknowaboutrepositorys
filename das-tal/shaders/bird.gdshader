shader_type spatial;
render_mode cull_disabled, unshaded;
// Vogel aus wenigen Dreiecken: Fluegelschlag mit Gleitpausen, jeder Vogel in eigenem Takt.
uniform vec3 col : source_color = vec3(0.10, 0.09, 0.09);
void vertex() {
	float r = fract(float(INSTANCE_ID) * 0.618);
	float t = TIME * (6.5 + r * 2.0) + r * 40.0;
	float glide = smoothstep(-0.2, 0.5, sin(TIME * 0.45 + r * 12.0));
	VERTEX.y += abs(VERTEX.x) * (sin(t) * 0.75 * glide + 0.18);
	VERTEX.y += sin(TIME * 0.6 + r * 20.0) * 0.8;
	VERTEX.z += sin(TIME * 0.35 + r * 9.0) * 1.2;
}
void fragment() { ALBEDO = col; }
