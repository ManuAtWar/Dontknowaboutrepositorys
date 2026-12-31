shader_type spatial;
render_mode cull_disabled;
// Urspruengliche Oberflaeche eines beschaedigten Dings: zeigt nur, was laut Wuerfelgitter noch zu diesem Stueck gehoert.
uniform sampler3D mask : filter_nearest, repeat_disable;
uniform vec3 origin;
uniform vec3 size;
varying vec3 lp;
uniform int kerben = 0;
uniform vec3 spitze[3];    // innerste Kante jeder Kerbe
uniform vec3 hinaus[3];    // waagrecht zum Schlagenden hin
uniform float bruch = 0.0; // Hoehe der Bruchstelle
uniform float seite = 0.0; // -1 Stumpf, +1 gefallener Teil
void vertex() { lp = VERTEX; }
void fragment() {
	if (texture(mask, (lp - origin) / size).r < 0.5) discard;
	for (int i = 0; i < kerben; i++) {
		vec3 q = lp - spitze[i];
		float s = dot(q, hinaus[i]) + (sin(lp.x * 91.0 + lp.y * 47.0) + sin(lp.z * 83.0 - lp.y * 61.0)) * 0.004;
		if (s > 0.0 && q.y < s * 0.80 && q.y > -s * 0.38) discard;
	}
	if (seite * (lp.y - bruch) < 0.0) discard;
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
