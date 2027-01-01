shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Getreide: waechst aus dem Boden, wird von gruen zu gold und wiegt sich in Wellen.
uniform sampler2D noise : repeat_enable, filter_linear;
uniform float wuchs = 1.0;   // 0 gesaet, 1 reif
uniform float sturm = 0.0;
varying float hoch;
varying vec3 ton;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float r = fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float w = clamp(wuchs * 1.25 - r * 0.25, 0.0, 1.0);
	hoch = COLOR.a;
	float aehre = step(0.5, UV.x);
	VERTEX.y *= mix(0.10, 1.0, pow(w, 0.8));
	VERTEX.xz *= mix(0.45, 1.0, w);
	float boe = textureLod(noise, o.xz * 0.02 + vec2(TIME * 0.05, TIME * 0.018), 0.0).r - 0.42;
	float s = (boe * 1.5 + sin(TIME * 2.1 + o.x * 1.3 + o.z * 0.8 + r * 3.0) * 0.06) * (1.0 + sturm * 1.6);
	vec3 hin = transpose(mat3(MODEL_MATRIX)) * vec3(0.9, 0.0, 0.35); // Wind kommt fuer alle aus derselben Richtung
	VERTEX.xz += hin.xz * s * hoch * hoch * 0.34 * w;
	VERTEX.y -= abs(s) * hoch * hoch * 0.06;
	vec3 gruen = mix(vec3(0.075, 0.135, 0.030), vec3(0.19, 0.31, 0.065), hoch);
	vec3 gold = mix(vec3(0.30, 0.20, 0.070), mix(vec3(0.62, 0.43, 0.15), vec3(0.74, 0.50, 0.17), aehre), hoch);
	ton = mix(gruen, gold, smoothstep(0.62, 1.0, w)) * (0.75 + 0.45 * r) * COLOR.rgb;
}
void fragment() {
	ALBEDO = ton * (0.35 + 0.65 * hoch);
	NORMAL = normalize(mix(FRONT_FACING ? NORMAL : -NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.6));
	ROUGHNESS = 1.0;
	BACKLIGHT = ton * 0.4;
}
