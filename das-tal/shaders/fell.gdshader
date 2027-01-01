shader_type spatial;
// Fell aus duennen Schichten: jede Schicht zeigt nur die Haare, die bis zu ihr reichen
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;

uniform sampler2D bild : source_color, filter_linear_mipmap_anisotropic; // Alpha = Haarlaenge
uniform vec3 ton : source_color = vec3(1.0);
uniform float schicht = 0.5;   // 0 Haut, 1 Haarspitze
uniform float laenge = 0.011;  // Meter
uniform float dichte = 620.0;

void vertex() {
	float l = textureLod(bild, UV, 2.0).a;
	// Haare liegen nach hinten und unten an
	vec3 strich = vec3(0.0, -0.45, -1.0);
	strich -= NORMAL * dot(strich, NORMAL);
	VERTEX += (NORMAL * schicht * 0.75 + strich * schicht * schicht * 0.9) * laenge * l;
}

float zufall(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec4 t = texture(bild, UV);
	vec2 q = UV * dichte;
	vec2 z = floor(q);
	float h = zufall(z);
	float rand = length(fract(q) - 0.5);
	if (t.a < 0.09 || h < schicht * 0.92 || rand > mix(0.62, 0.20, schicht)) {
		discard;
	}
	// innen dunkel, Spitzen hell, jedes Haar etwas anders
	ALBEDO = t.rgb * ton * mix(0.62, 1.18, schicht) * (0.80 + 0.40 * zufall(z + 7.0));
	ROUGHNESS = 0.85;
}
