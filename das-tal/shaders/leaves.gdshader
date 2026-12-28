shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float wind = 1.0;
uniform float flex = 0.12;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.4;
	VERTEX.x += (sin(t + w.x * 0.35 + w.z * 0.2) + 0.5 * sin(t * 2.7 + w.y * 2.0 + w.x)) * flex * wind * COLOR.a;
	VERTEX.y += sin(t * 1.9 + w.z * 0.9) * flex * 0.4 * wind * COLOR.a;
}
void fragment() {
	vec4 c = texture(tex, UV);
	vec3 col = pow(COLOR.rgb, vec3(2.0)) * 1.55;
	ALBEDO = col * (0.55 + 0.6 * c.r);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 1.0;
	BACKLIGHT = col * 0.6;
}
