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
	float sand = 1.0 - smoothstep(0.9, 2.1, wp.y + (b.g - 0.5) * 1.6);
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

	float e = 0.014;
	float h0 = relief(wp.xz, w);
	vec2 g = vec2(relief(wp.xz + vec2(e, 0.0), w) - h0, relief(wp.xz + vec2(0.0, e), w) - h0) / e;
	n = normalize(n - vec3(g.x, 0.0, g.y) * near * 0.55);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = col;
	AO = 1.0 - cr * 0.5 * near;
	ROUGHNESS = mix(0.95, 0.45, wet);
	SPECULAR = 0.25;
}
