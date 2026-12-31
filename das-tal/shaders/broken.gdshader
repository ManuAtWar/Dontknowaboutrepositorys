shader_type spatial;
render_mode cull_disabled;
// Urspruengliche Oberflaeche eines beschaedigten Dings: zeigt nur, was laut Wuerfelgitter noch zu diesem Stueck gehoert.
uniform sampler3D mask : filter_nearest, repeat_disable;
uniform vec3 origin;
uniform vec3 size;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	if (texture(mask, (lp - origin) / size).r < 0.5) discard;
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
