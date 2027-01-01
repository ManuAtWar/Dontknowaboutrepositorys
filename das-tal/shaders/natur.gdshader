shader_type spatial;
#include "res://shaders/oberflaeche.gdshaderinc"
uniform float schnee = 0.0;
instance uniform float trocken = 0.0; // Dinge in der Hand tragen keinen Schnee
varying flat float draussen;
void vertex() {
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	op = VERTEX * sc;
	draussen = 1.0 - step(2000.0, MODEL_MATRIX[3].x);
	on = NORMAL / sc;
	ax = MODEL_MATRIX[0].xyz / sc.x; ay = MODEL_MATRIX[1].xyz / sc.y; az = MODEL_MATRIX[2].xyz / sc.z;
}
void fragment() {
	vec3 col; float ao = 1.0; float r = 0.95;
	NORMAL = oberflaeche(pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)), UV, VERTEX, NORMAL, VIEW_MATRIX, col, ao, r);
	if (schnee * draussen * (1.0 - trocken) > 0.0) {
		col = mix(col, vec3(dot(col, vec3(0.3, 0.6, 0.1))), art == 2 ? 0.6 : 0.2);
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float s = smoothstep(0.42, 0.72, wn.y + (ao - 0.8) * 0.35 + (col.g - 0.1) * 0.3) * schnee;
		if (art == 1) s = max(s * step(0.35, wn.y), schnee * 0.75 * smoothstep(0.55, 0.85, wn.x * 0.8 + wn.z * 0.4) * smoothstep(0.02, 0.06, col.r)); // Wetterseite der Staemme
		col = mix(col, vec3(0.74, 0.79, 0.87), s);
	}
	ALBEDO = col;
	AO = ao;
	ROUGHNESS = r;
	SPECULAR = 0.2;
}
