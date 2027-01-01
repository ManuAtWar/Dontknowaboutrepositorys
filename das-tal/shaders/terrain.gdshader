shader_type spatial;
// Boden: Farbe aus Hoehe, Neigung, Abstand zum Fluss und Rauschen. Nah dazu Kiesel, Risse und Sandrippeln.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D pebble : repeat_enable, filter_linear_mipmap_anisotropic; // 0 = Mitte eines Kiesels
uniform sampler2D crack : repeat_enable, filter_linear_mipmap_anisotropic;  // 0 = Rissmitte
uniform vec3 grass_col : source_color = vec3(0.60, 0.46, 0.20);
uniform vec3 green_col : source_color = vec3(0.34, 0.38, 0.14);
uniform vec3 earth_col : source_color = vec3(0.44, 0.27, 0.15);
uniform vec3 sand_col : source_color = vec3(0.66, 0.53, 0.36);
uniform vec3 rock_col : source_color = vec3(0.41, 0.34, 0.29);
uniform float nass = 0.0; // Regen
uniform float schnee = 0.0; // Eiszeit
uniform float glanz = 0.0;
uniform vec3 dunst : source_color = vec3(0.7);
uniform float dunst_dichte = 0.0011;
uniform vec3 dunst_sonne : source_color = vec3(0.7);
uniform vec3 sonne = vec3(0.0, 1.0, 0.0);
varying vec3 wp;
varying vec3 wn;

float stones(vec2 p) {
	float zone = smoothstep(0.50, 0.74, texture(noise, p * 0.09).a);
	float size = 0.60 + 0.34 * texture(noise, p * 0.37).g + 0.22 * (1.0 - zone); // nur manche Zellen tragen einen Stein
	return smoothstep(size, size + 0.16, 1.0 - texture(pebble, p * 0.83 + texture(noise, p * 0.5).rb * 0.12).r);
}
float cracks(vec2 p) {
	return 1.0 - smoothstep(0.02, 0.15, texture(crack, p * 0.30).r);
}
// Feines Relief in Metern. w: Sand, Erde, Rest
float relief(vec2 p, vec3 w) {
	float h = texture(noise, p * 0.55).b * 0.022;
	h += stones(p) * 0.014;
	h -= cracks(p) * w.y * 0.012;
	h += sin(dot(p, vec2(17.0, 9.0)) + texture(noise, p * 0.10).r * 16.0) * 0.0035 * w.x;
	return h;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}
void fragment() {
	vec3 n = normalize(wn);
	vec4 a = texture(noise, wp.xz * 0.006);
	vec4 b = texture(noise, wp.xz * 0.045);
	vec4 c = texture(noise, wp.xz * 0.31);
	float slope = 1.0 - n.y;
	float river = UV2.x; // Abstand zum Fluss in Metern
	float near = 1.0 - smoothstep(10.0, 42.0, length(VERTEX));
	float dry = smoothstep(0.40, 0.60, a.r * 0.6 + b.g * 0.4);
	vec3 col = mix(green_col, grass_col, clamp(dry + smoothstep(14.0, 60.0, river) * 0.75, 0.0, 1.0));
	float earth = smoothstep(0.52, 0.66, b.r * 0.55 + a.a * 0.45);
	float parched = smoothstep(0.50, 0.62, texture(noise, wp.xz * 0.028 + 0.4).g); // Risse nur stellenweise
	col = mix(col, earth_col, earth * 0.75);
	float sand = 1.0 - smoothstep(0.9, 2.1, wp.y + (b.g - 0.5) * 1.6 + (c.g - 0.5) * 1.1 + (texture(noise, wp.xz * 1.3).b - 0.5) * 0.5);
	col = mix(col, sand_col, sand);
	float stone_wall = smoothstep(0.17, 0.32, slope + (b.r - 0.5) * 0.18);

	// Kiesel, Risse, Halmreste
	vec3 w = vec3(sand, earth * parched * (1.0 - sand), 0.0) * (1.0 - stone_wall);
	float st = stones(wp.xz);
	float cr = cracks(wp.xz) * w.y;
	float litter = texture(noise, wp.xz * vec2(1.7, 0.5)).g;
	col *= mix(1.0, 0.78 + 0.44 * litter, near * (1.0 - sand * 0.6));
	col = mix(col, mix(vec3(0.12, 0.09, 0.07), vec3(0.30, 0.23, 0.17), c.g), st * 0.65 * near);
	col *= 1.0 - cr * 0.38 * near;

	// Fels: Schichten und Kluefte, an Waenden seitlich aufgetragen
	vec2 side = vec2(wp.x * 0.7 + wp.z * 0.7, wp.y * 1.6);
	vec3 rock = rock_col * (0.72 + 0.55 * texture(noise, vec2(wp.y * 0.05, (wp.x + wp.z) * 0.006)).g);
	rock = mix(rock, vec3(0.50, 0.33, 0.22), smoothstep(0.45, 0.6, a.r) * 0.5);
	float cleft = smoothstep(0.0, 0.10, abs(texture(noise, side * vec2(0.022, 0.006)).r - 0.55));
	float cleft2 = smoothstep(0.0, 0.12, abs(texture(noise, side * vec2(0.09, 0.03)).g - 0.55));
	float layer = texture(noise, vec2(side.x * 0.004, wp.y * 0.11)).b;
	rock *= (0.66 + 0.34 * cleft) * (0.80 + 0.20 * cleft2) * (0.80 + 0.40 * layer);
	col = mix(col, rock, stone_wall);
	col = mix(col, vec3(0.86, 0.89, 0.95), smoothstep(330.0, 430.0, wp.y + (a.r - 0.5) * 260.0 - slope * 90.0));
	col *= 0.80 + 0.40 * c.b * (0.6 + 0.8 * b.g);
	float wet = 1.0 - smoothstep(0.05, 0.7, wp.y);
	col *= mix(1.0, 0.55, wet);
	float mitte = 1.0 - smoothstep(60.0, 190.0, length(VERTEX)); // Koernung auch in mittlerer Entfernung
	col *= 1.0 + (texture(noise, wp.xz * 0.9).g + texture(noise, wp.xz * 2.3).b - 1.0) * 0.55 * mitte * (1.0 - near * 0.6);
	if (wp.y < 0.0 && schnee < 0.5) { // Lichtnetze am Grund
		vec2 wo = (texture(noise, wp.xz * 0.21 + vec2(TIME * 0.02, 0.0)).rb - 0.5) * 0.22;
		float n1 = texture(crack, wp.xz * 0.40 + wo + vec2(TIME * 0.022, TIME * 0.034)).r;
		float n2 = texture(crack, wp.xz * 0.53 - wo - vec2(TIME * 0.030, TIME * 0.016)).r;
		float netz = smoothstep(0.42, 0.0, n1) * smoothstep(0.50, 0.0, n2); // hell nur, wo sich zwei Netze treffen
		col *= 0.96 + 0.85 * netz * smoothstep(0.0, -0.25, wp.y) * smoothstep(-2.2, -0.5, wp.y) * near;
	}

	float weiss = 0.0;
	if (schnee > 0.0) { // Schnee liegt auf allem, was nicht steil ist; der Wind schiebt ihn zu Rippeln
		weiss = schnee * smoothstep(0.42, 0.24, slope + (b.r - 0.5) * 0.22 + (c.g - 0.5) * 0.05);
		weiss *= 1.0 - 0.14 * smoothstep(0.62, 0.76, b.b * 0.6 + c.r * 0.4) * near;
		vec3 s = mix(vec3(0.75, 0.80, 0.87), vec3(0.85, 0.88, 0.915), 0.35 + 0.65 * smoothstep(0.35, 0.65, b.g * 0.5 + c.b * 0.5));
		col = mix(col, s, weiss);
		cr *= 1.0 - smoothstep(0.3, 0.7, weiss); // unter Schnee sieht man keine Risse
		wet = 0.0;
	}
	float e = 0.014;
	float h0 = relief(wp.xz, w);
	if (schnee > 0.0) { h0 *= 1.0 - weiss; }
	vec2 g = vec2(relief(wp.xz + vec2(e, 0.0), w) - h0, relief(wp.xz + vec2(0.0, e), w) - h0) / e;
	if (schnee > 0.0) {
		vec2 q = wp.xz * vec2(0.55, 0.22);
		vec2 d = vec2(texture(noise, q + vec2(0.012, 0.0)).g - texture(noise, q - vec2(0.012, 0.0)).g, texture(noise, q + vec2(0.0, 0.012)).g - texture(noise, q - vec2(0.0, 0.012)).g);
		vec2 q3 = wp.xz * 1.9 + texture(noise, wp.xz * 0.2).rb * 0.6; // koernige Kruste
		vec2 d3 = vec2(texture(noise, q3 + vec2(0.006, 0.0)).b - texture(noise, q3 - vec2(0.006, 0.0)).b, texture(noise, q3 + vec2(0.0, 0.006)).b - texture(noise, q3 - vec2(0.0, 0.006)).b);
		float wind = smoothstep(0.42, 0.60, b.r); // Rippeln nur, wo der Wind hinkommt
		vec2 r3 = vec2(0.9, 0.35) * cos(dot(wp.xz, vec2(9.0, 3.5)) + texture(noise, wp.xz * 0.16).r * 26.0) * 0.16;
		g = mix(g, d * 0.7 + d3 * 0.7 + r3 * wind, weiss);
	}
	n = normalize(n - vec3(g.x, 0.0, g.y) * near * 0.55);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = col;
	AO = 1.0 - cr * 0.5 * near;
	col *= mix(1.0, 0.60, nass * (1.0 - wet));
	ALBEDO = col;
	float pool = nass * smoothstep(0.56, 0.44, b.b) * smoothstep(0.10, 0.03, slope); // Pfuetzen
	NORMAL = mix(NORMAL, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), pool * 0.8);
	ROUGHNESS = mix(mix(0.95, 0.45, wet), 0.16, max(pool, nass * 0.35));
	SPECULAR = 0.25;
	// Hinter den Haengen nimmt der Dunst langsamer zu, sonst waere der grosse Berg nur ein Schattenriss.
	// Der Nebel der Engine bleibt an (nur so passt der Boden zu Baeumen und Lichtnebel); hier wird ausgeglichen, was er zu viel nimmt.
	float zuviel = min(dunst_dichte * 0.88 * max(length(VERTEX) - 900.0, 0.0), 3.2);
	float k_ = exp(zuviel);
	vec3 zur = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
	vec3 du = mix(dunst, dunst_sonne, 0.18 * pow(max(dot(zur, sonne), 0.0), 8.0));
	ALBEDO *= k_;
	EMISSION = -du * (k_ - 1.0);
	if (weiss > 0.5) { // einzelne Kristalle blitzen
		float k = fract(sin(dot(floor(wp.xz * 90.0), vec2(12.9898, 78.233))) * 43758.5453);
		EMISSION += vec3(0.9, 0.95, 1.0) * step(0.9975, k) * near * pow(max(0.0, sin(k * 9000.0 + dot(VIEW, vec3(31.0, 47.0, 23.0)))), 24.0) * glanz;
		ROUGHNESS = mix(ROUGHNESS, 0.82, weiss);
	}
}
