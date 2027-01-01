shader_type spatial;
render_mode cull_back;
// Fell aus Schalen: jede Schicht zeigt nur noch die Haare, die bis zu ihrer Hoehe reichen.
// UV und UV2 tragen die Lage in Ruhe, damit die Haare an der Kleidung haften. Farbe: Ton, Alpha: Haarlaenge.
uniform float hoch : hint_range(0.0, 1.0) = 0.0;
uniform vec3 ton = vec3(1.0);
uniform float grob = 1.0;   // dickeres Haar fuer Huetten
uniform float lang = 1.0;
uniform float tracht = 1.0; // 1: Kleidung, Strich folgt den Armen
varying vec3 ruhe;
varying float len;

float h1(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float weich(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h1(i), h1(i + vec3(1, 0, 0)), f.x), mix(h1(i + vec3(0, 1, 0)), h1(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h1(i + vec3(0, 0, 1)), h1(i + vec3(1, 0, 1)), f.x), mix(h1(i + vec3(0, 1, 1)), h1(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	ruhe = vec3((UV.x - 0.5) * 4.0, (UV.y - 0.5) * 4.0, UV2.x * 2.0);
	len = COLOR.a;
	VERTEX += NORMAL * hoch * len * lang * 0.046;
}
void fragment() {
	// Strich: am Koerper nach unten, am Arm zur Hand hin
	float arm = step(0.20, abs(ruhe.x)) * step(1.02, ruhe.y + abs(ruhe.x) * 0.35);
	vec3 strich = mix(vec3(0.0, -1.0, 0.0), vec3(sign(ruhe.x) * 0.63, -0.55, 0.52), arm);
	strich = mix(vec3(0.0, -1.0, 0.0), strich, tracht);
	vec3 r = ruhe / grob;
	vec3 p = r - strich * hoch * hoch * len * lang * 0.060 / grob;
	float zottel = weich(p * vec3(38.0));
	p += (vec3(weich(p * 61.0), weich(p.yzx * 61.0), weich(p.zxy * 61.0)) - 0.5) * 0.012 * hoch;
	vec3 q = p - strich * dot(p, strich) * 0.72; // Haare liegen lang im Strich
	float fein = fwidth(q.x) + fwidth(q.y) + fwidth(q.z);
	float a = weich(q * 330.0);
	float b = weich(q * 760.0 + 7.0);
	float haar = mix(a * 0.62 + b * 0.38, a, smoothstep(0.0012, 0.0035, fein));
	haar = mix(haar, 0.5, smoothstep(0.004, 0.012, fein) * 0.7);
	float ende = 0.10 + 0.72 * haar + 0.45 * (zottel - 0.35);
	if (hoch > 0.01 && ende < hoch * 0.86 + 0.10) discard;
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.6)) * ton;
	c = mix(vec3(dot(c, vec3(0.35, 0.50, 0.15))), c, 0.66); // echtes Fell ist matter als gefaerbter Stoff
	c *= mix(0.60, 1.35, weich(r * 9.0)) * mix(0.62, 1.30, haar) * mix(0.86, 1.14, zottel);
	c *= mix(0.30, 1.22, smoothstep(0.0, 0.9, hoch + 0.12));
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.18;
	BACKLIGHT = c * 0.25 * hoch;
}
