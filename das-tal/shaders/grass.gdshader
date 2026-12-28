shader_type spatial;
render_mode cull_disabled, world_vertex_coords, shadows_disabled, specular_disabled;
// Ein einziges Grasfeld, das der Kamera folgt: jeder Halm springt kachelweise mit.
uniform sampler2D hmap : filter_linear, repeat_disable; // r Hoehe, g Dichte, b Trockenheit
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec3 center;
uniform vec3 player;
uniform float tile = 70.0;
uniform float wind = 1.0;
uniform vec3 dry_tip : source_color = vec3(0.86, 0.75, 0.47);
uniform vec3 dry_root : source_color = vec3(0.38, 0.29, 0.14);
uniform vec3 green_tip : source_color = vec3(0.60, 0.64, 0.27);
uniform vec3 green_root : source_color = vec3(0.20, 0.24, 0.08);
varying vec3 tint;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 local = VERTEX - o;
	vec2 p = o.xz + round((center.xz - o.xz) / tile) * tile;
	vec4 h = textureLod(hmap, (p + 256.0) / 514.0 + 0.5 / 257.0, 0.0);
	float r = fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float far = 1.0 - smoothstep(0.36, 0.5, distance(p, center.xz) / tile);
	far *= smoothstep(0.7, 1.7, distance(p, center.xz)); // nichts direkt vor der Linse
	float s = far * smoothstep(r * 0.8, r * 0.8 + 0.2, h.g);
	vec2 inside = step(abs(p), vec2(254.0));
	s *= inside.x * inside.y * (0.65 + 0.6 * h.g);
	float up = UV.y;
	float gust = textureLod(noise, p * 0.011 + vec2(TIME * 0.035, TIME * 0.012), 0.0).r;
	float sway = (gust - 0.38) * 1.5 + sin(TIME * 2.3 + p.x * 0.7 + p.y * 0.4 + r * 5.0) * 0.07;
	vec3 v = local * s;
	v.xz += vec2(0.95, 0.32) * sway * up * up * 0.55 * wind * s;
	vec2 away = p - player.xz;
	float d = length(away);
	float press = (1.0 - smoothstep(0.25, 1.05, d)) * up;
	v.xz += away / max(d, 0.05) * press * 0.45;
	v.y *= 1.0 - press * 0.6;
	VERTEX = vec3(p.x, h.r - 0.04, p.y) + v;
	NORMAL = normalize(vec3(sway * 0.35, 1.0, 0.12));
	float dryness = clamp(h.b + (r - 0.5) * 0.35, 0.0, 1.0);
	tint = mix(mix(green_root, green_tip, up * up * 0.6 + up * 0.4), mix(dry_root, dry_tip, up * up * 0.6 + up * 0.4), dryness);
	tint *= 0.70 + 0.32 * gust * (0.7 + 0.6 * r);
}
void fragment() {
	ALBEDO = tint;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 1.0;
	BACKLIGHT = tint * 0.45;
}
