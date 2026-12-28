shader_type sky;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec3 top_col : source_color = vec3(0.2, 0.4, 0.7);
uniform vec3 hor_col : source_color = vec3(0.8, 0.8, 0.8);
uniform vec3 glow_col : source_color = vec3(1.0, 0.7, 0.4);
uniform vec3 cloud_lit : source_color = vec3(1.0);
uniform vec3 cloud_dark : source_color = vec3(0.6);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 moon_dir = vec3(0.0, 1.0, 0.0);
uniform float night = 0.0;
float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
void sky() {
	vec3 d = EYEDIR;
	float y = max(d.y, 0.0);
	vec3 col = mix(hor_col, top_col, pow(smoothstep(0.0, 0.62, y), 0.62));
	float s = max(dot(d, sun_dir), 0.0);
	col += glow_col * (pow(s, 5.0) * 0.26 + pow(s, 60.0) * 0.40) * (1.0 - night);
	if (night > 0.02 && d.y > 0.0) {
		vec3 g = d * 170.0;
		vec3 c = floor(g);
		float h = hash(c);
		float st = step(0.9945, h) * smoothstep(0.55, 0.05, length(fract(g) - 0.5));
		float tw = 0.7 + 0.3 * sin(TIME * (1.0 + h * 3.0) + h * 900.0);
		col += vec3(0.85, 0.9, 1.0) * st * tw * night * smoothstep(0.02, 0.25, d.y) * 1.3;
		float band = exp(-pow(dot(d, normalize(vec3(0.5, 0.25, -0.8))) * 3.2, 2.0));
		col += vec3(0.10, 0.12, 0.19) * band * night * texture(noise, d.xz * 0.9 + d.y).r * 0.9;
	}
	float m = dot(d, moon_dir);
	col += vec3(0.95, 0.95, 0.88) * smoothstep(0.99965, 0.99978, m) * night * (0.75 + 0.4 * texture(noise, d.xy * 7.0).g);
	col += vec3(0.25, 0.32, 0.5) * pow(max(m, 0.0), 180.0) * night * 0.5;
	col += vec3(1.0, 0.93, 0.78) * smoothstep(0.9994, 0.9998, dot(d, sun_dir)) * 5.0 * (1.0 - night);
	if (d.y > 0.01) {
		vec2 uv = d.xz / (d.y + 0.16);
		vec2 mv = vec2(TIME * 0.0016, TIME * 0.0006);
		float n = texture(noise, uv * 0.10 + mv).r * 0.6 + texture(noise, uv * 0.26 + mv * 1.7).g * 0.28 + texture(noise, uv * 0.8 + mv * 2.5).b * 0.12;
		float n2 = texture(noise, (uv + sun_dir.xz * 0.35) * 0.10 + mv).r;
		float a = smoothstep(0.50, 0.66, n) * smoothstep(0.01, 0.20, d.y) * 0.85;
		float lit = clamp(0.62 + (n - n2) * 2.4 + pow(s, 6.0) * 0.6, 0.0, 1.3);
		col = mix(col, mix(cloud_dark, cloud_lit, lit), a);
	}
	COLOR = d.y < 0.0 ? mix(hor_col, hor_col * 0.7, clamp(-d.y * 3.0, 0.0, 1.0)) : col;
}
