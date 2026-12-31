shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D hmap : filter_linear, repeat_disable;
uniform vec3 sky_col : source_color = vec3(0.6, 0.75, 0.9);
uniform vec3 deep : source_color = vec3(0.07, 0.16, 0.15);
uniform vec3 shallow : source_color = vec3(0.33, 0.36, 0.24);
varying vec3 wp;
float wave(vec2 p) {
	return texture(noise, p * 0.05 + vec2(0.01, 0.045) * TIME).g + 0.6 * texture(noise, p * 0.12 + vec2(-0.03, 0.07) * TIME).b;
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float e = 0.12;
	float h0 = wave(wp.xz);
	vec3 n = normalize(vec3((h0 - wave(wp.xz + vec2(e, 0.0))) * 0.55, 1.0, (h0 - wave(wp.xz + vec2(0.0, e))) * 0.55));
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
}
