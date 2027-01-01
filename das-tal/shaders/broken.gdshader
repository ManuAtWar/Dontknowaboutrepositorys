shader_type spatial;
render_mode cull_disabled;
// Urspruengliche Oberflaeche eines beschaedigten Dings: zeigt nur, was laut Wuerfelgitter noch zu diesem Stueck gehoert.
uniform sampler3D mask : filter_nearest, repeat_disable;
uniform vec3 origin;
uniform vec3 size;
varying vec3 lp;
#include "res://shaders/oberflaeche.gdshaderinc"
uniform int kerben = 0;
uniform vec3 spitze[3];    // innerste Kante jeder Kerbe
uniform vec3 hinaus[3];    // waagrecht zum Schlagenden hin
uniform float bruch = 0.0; // Hoehe der Bruchstelle
uniform float seite = 0.0; // -1 Stumpf, +1 gefallener Teil
void vertex() {
	lp = VERTEX;
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	op = VERTEX * sc;
	on = NORMAL / sc;
	ax = MODEL_MATRIX[0].xyz / sc.x; ay = MODEL_MATRIX[1].xyz / sc.y; az = MODEL_MATRIX[2].xyz / sc.z;
}
void fragment() {
	if (texture(mask, (lp - origin) / size).r < 0.5) discard;
	for (int i = 0; i < kerben; i++) {
		vec3 q = lp - spitze[i];
		float s = dot(q, hinaus[i]) + (sin(lp.x * 91.0 + lp.y * 47.0) + sin(lp.z * 83.0 - lp.y * 61.0)) * 0.004;
		if (s > 0.0 && q.y < s * 0.80 && q.y > -s * 0.38) discard;
	}
	if (seite * (lp.y - bruch) < 0.0) discard;
	vec3 col; float ao = 1.0; float r = 0.95;
	NORMAL = oberflaeche(pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)), UV, VERTEX, FRONT_FACING ? NORMAL : -NORMAL, VIEW_MATRIX, col, ao, r);
	ALBEDO = col;
	AO = ao;
	ROUGHNESS = r;
	SPECULAR = 0.2;
}
