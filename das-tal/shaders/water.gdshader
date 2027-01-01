shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D hmap : filter_linear, repeat_disable;
uniform vec3 sky_col : source_color = vec3(0.6, 0.75, 0.9);
uniform sampler2D bild : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D tiefe : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 top_col : source_color = vec3(0.2, 0.4, 0.7);
uniform vec3 hor_col : source_color = vec3(0.7, 0.8, 0.85);
uniform int schritte = 28;      // Spiegelung: Schritte des Strahls, 0 = nur Himmel
uniform bool einfach = false;   // Browser
uniform float regen = 0.0;
uniform float nacht = 0.0;
uniform vec4 mensch = vec4(0.0); // xz, Tempo, im Wasser
uniform float eis = 0.0;
uniform vec3 deep : source_color = vec3(0.07, 0.16, 0.15);
uniform vec3 shallow : source_color = vec3(0.33, 0.36, 0.24);
varying vec3 wp;
float wave(vec2 p) {
	return texture(noise, p * 0.05 + vec2(0.01, 0.045) * TIME).g + 0.6 * texture(noise, p * 0.12 + vec2(-0.03, 0.07) * TIME).b;
}
float ringe(vec2 p) { // Regentropfen
	float h = 0.0;
	for (int i = 0; i < 2; i++) {
		vec2 q = p * (1.7 + float(i) * 0.6) + float(i) * 7.3;
		vec2 z = floor(q);
		float r = fract(sin(dot(z, vec2(12.9898, 78.233))) * 43758.5453);
		float t = fract(TIME * 0.9 + r);
		float d = length(fract(q) - 0.5 - (vec2(r, fract(r * 17.0)) - 0.5) * 0.4);
		h += sin((d - t * 0.42) * 46.0) * smoothstep(0.07, 0.0, abs(d - t * 0.42)) * (1.0 - t);
	}
	return h;
}
vec3 ort(vec2 uv, mat4 ip) {
	vec4 p = ip * vec4(uv * 2.0 - 1.0, texture(tiefe, uv).r, 1.0);
	return p.xyz / p.w;
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float e = 0.12;
	float h0 = wave(wp.xz);
	vec3 n = normalize(vec3((h0 - wave(wp.xz + vec2(e, 0.0))) * 0.55, 1.0, (h0 - wave(wp.xz + vec2(0.0, e))) * 0.55));
	float nah = 1.0 - smoothstep(8.0, 30.0, length(VERTEX));
	if (regen > 0.02 && nah > 0.0) {
		float r0 = ringe(wp.xz);
		n.xz += vec2(r0 - ringe(wp.xz + vec2(0.02, 0.0)), r0 - ringe(wp.xz + vec2(0.0, 0.02))) * 0.35 * regen * nah;
	}
	if (mensch.w > 0.0) { // Ringe um die Beine
		vec2 m = wp.xz - mensch.xy;
		float l = length(m);
		n.xz += m / max(l, 0.05) * sin(l * 11.0 - TIME * 7.0) * exp(-l * 1.1) * (0.05 + 0.20 * mensch.z) * mensch.w;
	}
	n = normalize(n);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec2 in_map = step(abs(wp.xz), vec2(255.0));
	float ground = mix(-2.0, textureLod(hmap, (wp.xz + 256.0) / 514.0 + 0.5 / 257.0, 0.0).r, in_map.x * in_map.y);
	float depth = clamp(-ground, 0.0, 3.0);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 col = mix(shallow, deep, smoothstep(0.05, 1.4, depth));
	float foam = smoothstep(0.16, 0.0, depth + (texture(noise, wp.xz * 0.22 + vec2(0.0, TIME * 0.05)).b - 0.5) * 0.25);
	ALBEDO = mix(col, sky_col, clamp(0.10 + fres * 0.85, 0.0, 0.92)) + foam * 0.10 * sky_col;
	ALPHA = clamp(smoothstep(0.0, 0.55, depth) * 0.80 + fres * 0.35 + foam * 0.15, 0.0, 0.97) * smoothstep(-0.02, 0.05, -ground);
	EMISSION = sky_col * (0.05 + 0.25 * fres); // Himmel spiegelt sich auch ohne Sonne
	ROUGHNESS = 0.12;
	SPECULAR = 0.55;
	if (!einfach && eis < 0.5) {
		// Durchblick: der Grund, vom Wasser verzerrt und nach Tiefe gefaerbt
		vec2 uv = SCREEN_UV + n.xz * 0.10 * smoothstep(0.0, 0.8, depth) / (1.0 + length(VERTEX) * 0.06);
		vec3 grund = ort(uv, INV_PROJECTION_MATRIX);
		if (grund.z > VERTEX.z) { uv = SCREEN_UV; grund = ort(uv, INV_PROJECTION_MATRIX); }
		float weg = clamp(VERTEX.z - grund.z, 0.0, 12.0);
		float hell = dot(sky_col, vec3(0.3, 0.6, 0.1));
		vec3 unten = textureLod(bild, uv, clamp(weg * 0.7, 0.0, 2.5)).rgb * exp(-vec3(0.62, 0.30, 0.36) * weg);
		unten += deep * hell * 1.1 * (1.0 - exp(-0.55 * weg));
		// Spiegelung: Strahl durch das fertige Bild, sonst Himmel
		vec3 nr = normalize((VIEW_MATRIX * vec4(normalize(vec3(n.x * 0.55, 1.0, n.z * 0.55)), 0.0)).xyz);
		vec3 r = reflect(-VIEW, nr);
		vec3 rw = (INV_VIEW_MATRIX * vec4(r, 0.0)).xyz;
		vec3 spiegel = mix(hor_col, top_col, pow(clamp(rw.y, 0.0, 1.0), 0.55)) * mix(0.50, 1.0, smoothstep(0.06, 0.34, rw.y)); // ringsum stehen Berge
		float s = 0.25 + 0.012 * length(VERTEX);
		float rausch = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		float l = s * rausch;
		float vor = 0.0;
		for (int i = 0; i < schritte; i++) {
			l += s;
			vec3 p = VERTEX + r * l;
			vec4 c = PROJECTION_MATRIX * vec4(p, 1.0);
			vec2 q = c.xy / c.w * 0.5 + 0.5;
			if (c.w <= 0.0 || q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) { break; }
			float d = ort(q, INV_PROJECTION_MATRIX).z - p.z;
			if (d > 0.0 && d < s * 2.5 + 0.4) {
				float a0 = vor; float a1 = l;
				for (int k = 0; k < 5; k++) { // Treffer genauer eingrenzen
					float am = (a0 + a1) * 0.5;
					vec4 cm = PROJECTION_MATRIX * vec4(VERTEX + r * am, 1.0);
					q = cm.xy / cm.w * 0.5 + 0.5;
					if (ort(q, INV_PROJECTION_MATRIX).z > VERTEX.z + r.z * am) { a1 = am; } else { a0 = am; }
				}
				vec2 rand_ = smoothstep(vec2(0.0), vec2(0.08), q) * smoothstep(vec2(0.0), vec2(0.08), 1.0 - q);
				spiegel = mix(spiegel, textureLod(bild, q, 0.5).rgb, rand_.x * rand_.y);
				break;
			}
			vor = l;
			s *= 1.22;
		}
		float f = 0.03 + 0.97 * pow(1.0 - clamp(dot(nr, VIEW), 0.0, 1.0), 5.0);
		f = min(f, 0.85) * smoothstep(0.0, 0.10, depth);
		float saum = texture(noise, wp.xz * 0.9 + vec2(0.0, TIME * 0.04)).b * 0.6 + texture(noise, wp.xz * 2.6 - vec2(TIME * 0.05, 0.0)).g * 0.4;
		float puls = 0.05 + 0.03 * sin(TIME * 0.8 + wp.z * 0.7 + 4.0 * texture(noise, wp.xz * 0.05).r);
		float schaum = smoothstep(puls + 0.03, puls - 0.02, depth) * smoothstep(0.48, 0.62, saum);
		EMISSION = mix(unten, spiegel, f) * (1.0 - schaum * 0.6);
		ALBEDO = vec3(0.70) * schaum * 0.5;
		ALPHA = smoothstep(-0.02, 0.03, -ground);
		ROUGHNESS = 0.16;
		SPECULAR = mix(0.5, 0.12, nacht);
	}
	if (eis > 0.0) { // zugefroren: dunkles Eis, helle Risse, verwehter Schnee
		float a = texture(noise, wp.xz * 0.045).g;
		float r1 = abs(texture(noise, wp.xz * 0.021 + 0.2).r - 0.5) + abs(texture(noise, wp.xz * 0.30).b - 0.5) * 0.045;
		float r2 = abs(texture(noise, wp.zx * 0.060 + 0.7).g - 0.52) + abs(texture(noise, wp.xz * 0.40).r - 0.5) * 0.05;
		float riss = smoothstep(0.010, 0.002, r1) + 0.6 * smoothstep(0.012, 0.003, r2);
		vec3 e_ = mix(vec3(0.42, 0.55, 0.62), vec3(0.10, 0.21, 0.27), smoothstep(0.1, 1.6, depth));
		e_ = mix(e_, vec3(0.70, 0.80, 0.86), clamp(riss, 0.0, 1.0) * 0.55);
		float weh = smoothstep(0.44, 0.60, a * 0.65 + texture(noise, wp.xz * vec2(0.22, 0.07)).b * 0.35 + 0.16 * (1.0 - smoothstep(0.0, 0.7, depth)));
		vec3 m = normalize(vec3((texture(noise, wp.xz * 0.35).r - 0.5) * 0.10, 1.0, (texture(noise, wp.xz * 0.35).b - 0.5) * 0.10));
		NORMAL = normalize((VIEW_MATRIX * vec4(m, 0.0)).xyz);
		float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
		ALBEDO = mix(mix(e_, sky_col, f * 0.6), vec3(0.76, 0.81, 0.88), weh);
		EMISSION = sky_col * f * 0.10 * (1.0 - weh);
		ROUGHNESS = mix(0.16, 0.9, weh);
		ALPHA = smoothstep(-0.03, 0.02, -ground);
	}
}
