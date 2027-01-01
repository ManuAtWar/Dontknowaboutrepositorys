shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Lodernde Zunge: Rauschen steigt auf und zerfranst die Form nach oben. Dreht sich nur um die Hochachse zur Kamera.
uniform sampler2D noise : repeat_enable, filter_linear;
uniform float kraft = 1.0;
uniform float saat = 0.0;
uniform float hell = 1.0;
void vertex() {
	vec3 m = MODEL_MATRIX[3].xyz;
	vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - m + vec3(0.0001, 0.0, 0.0)));
	vec2 sc = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(m + r * VERTEX.x * sc.x + vec3(0.0, VERTEX.y * sc.y, 0.0), 1.0);
}
void fragment() {
	float y = 1.0 - UV.y;
	float t = TIME * 0.62 + saat * 7.3;
	float weit = y * (0.35 + 0.65 * y);
	float n1 = texture(noise, vec2(UV.x * 0.34 + saat, UV.y * 0.30 + t)).r - 0.5;
	float n2 = texture(noise, vec2(UV.x * 0.80 - saat, UV.y * 0.62 + t * 1.7)).g - 0.5;
	float x = (UV.x - 0.5) * 2.0 + (n1 * 1.5 + n2 * 0.7) * weit;
	float breit = 0.62 * pow(1.0 - y, 0.55) * smoothstep(-0.10, 0.16, y) * (0.72 + 0.28 * kraft);
	float d = 1.0 - abs(x) / max(breit, 0.001);
	d -= y * 0.42 + (n2 + 0.10) * 1.3 * y;
	d *= smoothstep(1.0, 0.80, y);
	float a = smoothstep(0.02, 0.34, d);
	float heiss = clamp(d * 1.25 - y * 0.30, 0.0, 1.0);
	vec3 c = mix(vec3(0.85, 0.10, 0.012), vec3(1.0, 0.34, 0.045), smoothstep(0.05, 0.35, heiss));
	c = mix(c, vec3(1.0, 0.72, 0.26), smoothstep(0.35, 0.80, heiss));
	c *= 0.75 + 1.25 * heiss;
	ALBEDO = c * a * hell * (0.55 + 0.45 * kraft);
	ALPHA = a * (0.35 + 0.35 * heiss);
}
