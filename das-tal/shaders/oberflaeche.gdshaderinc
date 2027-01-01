// Rinde, Stein und Holzfaser: heile und beschaedigte Dinge sehen damit gleich aus
uniform sampler2D rinde : repeat_enable, filter_linear_mipmap_anisotropic; // r Hoehe, g Ton, b Flechten
uniform sampler2D stein : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float flechte = 1.0; // in der Hoehle waechst nichts
uniform int art = 1; // 1 Rinde, 2 Stein, 3 frisches Holz
varying vec3 op;       // Ort im Ding, in Metern
varying vec3 on;       // Normale im Ding
varying flat vec3 ax;  // Achsen des Dings in der Welt
varying flat vec3 ay;
varying flat vec3 az;

vec3 drei(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, p.xy).rgb * w.z;
}

// v Ort und n Normale im Blickraum; gibt die neue Normale zurueck
vec3 oberflaeche(vec3 base, vec2 uv, vec3 v, vec3 n, mat4 view, inout vec3 col, inout float ao, inout float rough) {
	if (!(dot(n, n) > 0.25)) n = normalize(v) * -1.0; // entartete Dreiecke
	vec3 o = on;
	o = dot(o, o) > 1e-12 ? normalize(o) : vec3(0.0, 1.0, 0.0);
	float near = 1.0 - smoothstep(14.0, 40.0, length(v));
	if (art == 1) {
		vec3 t = texture(rinde, uv).rgb;
		col = base * (0.30 + 1.05 * t.r) * (0.80 + 0.45 * t.g);
		col = mix(col, vec3(0.30, 0.29, 0.21) * (0.5 + 0.7 * t.r), t.b * 0.45);
		ao = mix(1.0, smoothstep(-0.1, 0.55, t.r), 0.7);
		vec3 dx = dFdx(v), dy = dFdy(v);
		vec2 ux = dFdx(uv), uy = dFdy(uv);
		vec3 px = cross(dy, n), py = cross(n, dx);
		vec3 T = px * ux.x + py * uy.x;
		vec3 B = px * ux.y + py * uy.y;
		float m = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20));
		float e = 1.5 / 512.0;
		vec2 g = vec2(texture(rinde, uv + vec2(e, 0.0)).r - texture(rinde, uv - vec2(e, 0.0)).r, texture(rinde, uv + vec2(0.0, e)).r - texture(rinde, uv - vec2(0.0, e)).r);
		return normalize(n - (T * g.x + B * g.y) * m * 2.6 * near);
	}
	vec3 w = pow(abs(o), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 s = art == 2 ? vec3(0.85) : vec3(9.0, 0.8, 9.0);
	vec3 t = drei(stein, op * s, w);
	float e = 0.004;
	float h = t.r;
	vec3 d = vec3(drei(stein, (op + vec3(e, 0.0, 0.0)) * s, w).r, drei(stein, (op + vec3(0.0, e, 0.0)) * s, w).r, drei(stein, (op + vec3(0.0, 0.0, e)) * s, w).r) - h;
	if (art == 2) {
		vec3 f = drei(stein, op * 4.1 + 0.37, w); // feines Korn
		col = base * (0.50 + 0.75 * t.r) * (0.74 + 0.52 * t.g) * (0.80 + 0.40 * f.r);
		col = mix(col, col * vec3(1.18, 0.95, 0.76), smoothstep(0.55, 0.8, t.g) * 0.6); // Rost
		col = mix(col, vec3(0.42, 0.42, 0.30) * (0.55 + 0.7 * f.g), t.b * 0.55 * flechte * smoothstep(-0.2, 0.5, o.y));
		ao = 0.62 + 0.38 * smoothstep(0.1, 0.5, t.r);
		rough = 0.92 - 0.12 * f.g;
		d *= 2.4;
	} else {
		col = base * (0.66 + 0.62 * t.r);
		d *= 0.7;
	}
	d -= o * dot(d, o);
	vec3 g = ax * d.x + ay * d.y + az * d.z;
	return normalize(n - (view * vec4(g, 0.0)).xyz * near * 1.6);
}
