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
uniform float nordlicht = 0.0;
uniform vec3 bounce : source_color = vec3(0.3, 0.24, 0.16); // Licht, das der Boden zurueckwirft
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
		float band = exp(-pow(dot(d, normalize(vec3(0.5, 0.25, -0.8))) * 3.2, 2.0));
		float st = step(0.9945 - band * 0.004, h) * smoothstep(0.42, 0.05, length(fract(g) - 0.5)) * (0.45 + 0.8 * fract(h * 7919.0));
		float tw = 0.7 + 0.3 * sin(TIME * (1.0 + h * 3.0) + h * 900.0);
		col += vec3(0.85, 0.9, 1.0) * st * tw * night * smoothstep(0.02, 0.25, d.y) * 1.3;
		// Milchstrasse mit dunklen Staubbaendern
		float core = pow(band, 2.6);
		vec3 pole = normalize(vec3(0.5, 0.25, -0.8));
		vec3 t1 = normalize(cross(pole, vec3(0.0, 1.0, 0.0)));
		vec2 mw = vec2(atan(dot(d, cross(pole, t1)), dot(d, t1)) / TAU * 5.0, dot(d, pole) * 1.3); // laengs und quer zum Band
		float cloud = texture(noise, mw).r * 0.6 + texture(noise, mw * vec2(3.0, 3.4)).g * 0.4;
		float lane = smoothstep(0.36, 0.60, texture(noise, mw * vec2(2.0, 1.6) + 0.3).a);
		col += mix(vec3(0.07, 0.10, 0.20), vec3(0.12, 0.115, 0.17), core) * (band * 0.35 + core * lane) * cloud * night * smoothstep(0.0, 0.25, d.y) * 1.1;
	}
	if (nordlicht > 0.0 && night > 0.1 && d.y > 0.02) { // wehende Vorhaenge aus gruenem Licht
		vec3 au = vec3(0.0);
		for (int i = 0; i < 9; i++) {
			float h = 0.55 + float(i) * 0.075;
			vec2 q = d.xz / (d.y + 0.10) * h;
			float w = texture(noise, q * 0.035 + vec2(TIME * 0.0011, 0.0)).r - 0.5;
			float zug = abs(q.y + 1.3 + w * 7.5 + sin(q.x * 0.7 + TIME * 0.05) * 0.35);
			float strahl = 0.45 + 0.9 * texture(noise, vec2(q.x * 0.22 + w * 2.0 + TIME * 0.004, 0.3)).b;
			float u = float(i) / 8.0;
			au += mix(vec3(0.10, 0.95, 0.45), vec3(0.45, 0.20, 0.85), u * u) * exp(-zug * zug * 2.6) * strahl * (1.0 - u * 0.75);
		}
		col += au * 0.13 * nordlicht * night * smoothstep(0.02, 0.22, d.y);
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
	if (AT_CUBEMAP_PASS && d.y < 0.0) { COLOR = mix(hor_col, bounce, clamp(-d.y * 5.0, 0.0, 1.0)); }
}
