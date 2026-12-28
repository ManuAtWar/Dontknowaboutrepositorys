class_name Post extends ColorRect
## Bildschirm-Effekt: Leuchten heller Stellen, Farbstimmung, Vignette, Druckwelle. Abschaltbar in den Einstellungen.
const CODE := """shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float bloom = 0.55; uniform float vig = 0.55; uniform float ab = 0.0; uniform float rage = 0.0; uniform float hurt = 0.0; uniform vec3 wave = vec3(0.5, 0.5, 0.0); uniform float asp = 2.0; uniform vec3 low = vec3(0.96, 0.98, 1.08); uniform vec3 high = vec3(1.06, 1.0, 0.92);
void fragment() {
	vec2 uv = SCREEN_UV; vec2 q = uv - 0.5;
	if (wave.z > 0.0) { vec2 d = (uv - wave.xy) * vec2(1.0, asp); float l = length(d); float r = (1.0 - wave.z) * 1.1; uv -= normalize(d + 0.0001) / vec2(1.0, asp) * exp(-pow((l - r) * 13.0, 2.0)) * 0.035 * wave.z; }
	vec3 c = textureLod(scr, uv, 0.0).rgb;
	if (ab > 0.0) { c.r = textureLod(scr, uv + q * ab * 0.02, 0.0).r; c.b = textureLod(scr, uv - q * ab * 0.02, 0.0).b; }
	vec3 b = textureLod(scr, uv, 3.0).rgb * 0.5 + textureLod(scr, uv, 4.5).rgb * 0.35 + textureLod(scr, uv, 5.5).rgb * 0.25;
	c += max(b - 0.36, vec3(0.0)) * bloom;
	float l = dot(c, vec3(0.3, 0.59, 0.11)); c *= mix(low, high, smoothstep(0.05, 0.7, l)); c = mix(vec3(l), c, 1.12);
	c = mix(c, vec3(l * 1.25, l * 0.55, l * 0.4), rage * 0.6);
	float v = smoothstep(0.3, 0.95, length(q * vec2(1.05, 1.0)) * 1.25); c *= 1.0 - v * vig; c = mix(c, vec3(0.55, 0.02, 0.0), v * clamp(hurt + rage * 0.5, 0.0, 1.0));
	COLOR = vec4(c, 1.0);
}"""
func _init() -> void:
	var s := Shader.new(); s.code = CODE; material = ShaderMaterial.new(); material.shader = s; mouse_filter = MOUSE_FILTER_IGNORE; light_mask = 0
func put(k: String, v) -> void: material.set_shader_parameter(k, v)
## Bildschirmfüllend, egal wie der Elternknoten verschoben oder gezoomt ist
func cover(par: Node2D, v: Vector2) -> void:
	visible = not G.META.get("lowfx", false); size = v + Vector2(8, 8); position = par.transform.affine_inverse() * Vector2(-4, -4); scale = Vector2.ONE / par.scale; put("asp", v.y / v.x)
