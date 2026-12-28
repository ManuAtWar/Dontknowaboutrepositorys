shader_type spatial;
// Boden: Farbe aus Hoehe, Neigung, Abstand zum Fluss und Rauschen.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 grass_col : source_color = vec3(0.60, 0.46, 0.20);
uniform vec3 green_col : source_color = vec3(0.34, 0.38, 0.14);
uniform vec3 earth_col : source_color = vec3(0.44, 0.27, 0.15);
uniform vec3 sand_col : source_color = vec3(0.66, 0.53, 0.36);
uniform vec3 rock_col : source_color = vec3(0.41, 0.34, 0.29);
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}
void fragment() {
	vec4 a = texture(noise, wp.xz * 0.006);
	vec4 b = texture(noise, wp.xz * 0.045);
	vec4 c = texture(noise, wp.xz * 0.31);
	float slope = 1.0 - normalize(wn).y;
	float river = UV2.x; // Abstand zum Fluss in Metern
	float dry = smoothstep(0.40, 0.60, a.r * 0.6 + b.g * 0.4);
	vec3 col = mix(green_col, grass_col, clamp(dry + smoothstep(14.0, 60.0, river) * 0.75, 0.0, 1.0));
	col = mix(col, earth_col, smoothstep(0.52, 0.66, b.r * 0.55 + a.a * 0.45) * 0.75);
	col = mix(col, sand_col, 1.0 - smoothstep(0.9, 2.1, wp.y + (b.g - 0.5) * 1.6));
	vec3 rock = rock_col * (0.72 + 0.55 * texture(noise, vec2(wp.y * 0.05, (wp.x + wp.z) * 0.006)).g);
	rock = mix(rock, vec3(0.50, 0.33, 0.22), smoothstep(0.45, 0.6, a.r) * 0.5);
	col = mix(col, rock, smoothstep(0.17, 0.32, slope + (b.r - 0.5) * 0.18));
	col = mix(col, vec3(0.86, 0.89, 0.95), smoothstep(330.0, 430.0, wp.y + (a.r - 0.5) * 260.0 - slope * 90.0));
	col *= 0.80 + 0.40 * c.b * (0.6 + 0.8 * b.g);
	float wet = 1.0 - smoothstep(0.05, 0.7, wp.y);
	col *= mix(1.0, 0.55, wet);
	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.45, wet);
	SPECULAR = 0.25;
}
