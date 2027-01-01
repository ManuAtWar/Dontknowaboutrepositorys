class_name Hud
extends CanvasLayer
## Sparsame Anzeige: Zustandszeichen erscheinen erst, wenn sie wichtig werden.

const INK := Color(0.96, 0.91, 0.82)
var title_font: FontFile = preload("res://assets/fonts/titel.woff2")
var text_font: FontFile = preload("res://assets/fonts/text.woff2")
var game: Node
var needs: Control
var _grund := StyleBoxFlat.new()
var story: Label
var goal: Label
var prompt: Label
var note: Label
var acts: Label
var vign: ColorRect
var black: ColorRect
var menu: Control
var menu_title: Label
var menu_sub: Label
var box: VBoxContainer
var _queue: Array[String] = []
var _st := 0.0
var _nt := 0.0
var progress := -1.0
var show_all := 0.0
var hit := 0.0
var _ban := ""
var _bt := 0.0
var _icons := {"wasser": 0.0, "nahrung": 0.0, "waerme": 0.0, "kraft": 0.0}

func _label(size: int, font: Font, preset: int, off: Rect2, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", INK)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	l.add_theme_constant_override("shadow_outline_size", 6 if size > 30 else 3)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.set_anchors_preset(preset)
	l.offset_left = off.position.x
	l.offset_top = off.position.y
	l.offset_right = off.end.x
	l.offset_bottom = off.end.y
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l

func _full(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)

func setup(g: Node) -> void:
	game = g
	vign = ColorRect.new()
	_full(vign)
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; uniform vec4 col = vec4(0.0,0.0,0.0,0.32); void fragment(){ vec2 p=(UV-0.5)*vec2(1.0,0.86); float d=smoothstep(0.32,0.78,length(p)); COLOR=vec4(col.rgb, d*col.a); }"
	var m := ShaderMaterial.new()
	m.shader = sh
	vign.material = m
	needs = Control.new()
	_full(needs)
	needs.draw.connect(_draw_needs)
	_grund.bg_color = Color(0.05, 0.035, 0.03, 0.42)
	_grund.set_corner_radius_all(10)
	_grund.shadow_color = Color(0.05, 0.035, 0.03, 0.18)
	_grund.shadow_size = 10
	goal = _label(23, text_font, Control.PRESET_TOP_LEFT, Rect2(44, 36, 780, 300), HORIZONTAL_ALIGNMENT_LEFT)
	note = _label(22, text_font, Control.PRESET_TOP_RIGHT, Rect2(-484, 36, 440, 90), HORIZONTAL_ALIGNMENT_RIGHT)
	acts = _label(21, text_font, Control.PRESET_BOTTOM_RIGHT, Rect2(-504, -170, 460, 130), HORIZONTAL_ALIGNMENT_RIGHT)
	acts.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	prompt = _label(24, text_font, Control.PRESET_CENTER_BOTTOM, Rect2(-300, -112, 600, 40))
	story = _label(34, title_font, Control.PRESET_CENTER_BOTTOM, Rect2(-480, -262, 960, 130))
	story.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	black = ColorRect.new()
	black.color = Color(0.04, 0.03, 0.025, 1)
	_full(black)
	_build_menu()

func _build_menu() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(menu)
	var g := TextureRect.new()
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(0.05, 0.035, 0.03, 0.86), Color(0.05, 0.035, 0.03, 0.0)])
	gt.gradient = gr
	gt.fill_to = Vector2(1, 0)
	g.texture = gt
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	g.offset_right = 980
	menu.add_child(g)
	box = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	box.offset_left = 110
	box.offset_right = 690
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	menu.add_child(box)
	menu_title = _label(112, title_font, Control.PRESET_TOP_LEFT, Rect2(), HORIZONTAL_ALIGNMENT_LEFT)
	menu_title.reparent(box)
	menu_sub = _label(25, text_font, Control.PRESET_TOP_LEFT, Rect2(), HORIZONTAL_ALIGNMENT_LEFT)
	menu_sub.reparent(box)
	menu_sub.custom_minimum_size.y = 96

func open_menu(title: String, sub: String, items: Array) -> void:
	menu.visible = true
	menu_title.text = title
	menu_title.add_theme_font_size_override("font_size", 112 if title.length() < 10 else 66)
	menu_sub.text = sub
	for c in box.get_children():
		if c is Button:
			box.remove_child(c)
			c.queue_free()
	var first: Button = null
	for it: Array in items:
		var b := Button.new()
		b.text = it[0]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.custom_minimum_size = Vector2(430, 54)
		b.add_theme_font_override("font", text_font)
		b.add_theme_font_size_override("font_size", 27)
		b.add_theme_color_override("font_color", INK * Color(1, 1, 1, 0.82))
		for n: String in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(n, Color(1.0, 0.74, 0.42))
		for s: String in ["normal", "hover", "pressed", "focus"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(1, 0.72, 0.42, 0.10 if s in ["hover", "pressed"] else 0.0)
			sb.border_color = Color(1.0, 0.70, 0.38, 0.9)
			sb.border_width_left = 3 if s != "normal" else 0
			sb.content_margin_left = 18
			b.add_theme_stylebox_override(s, sb)
		b.pressed.connect(it[1])
		box.add_child(b)
		if not first:
			first = b
	if first:
		first.grab_focus()

func close_menu() -> void:
	menu.visible = false

func banner(t: String) -> void:
	_ban = t
	_bt = 4.2

func quiet() -> bool:
	return _queue.is_empty() and story.text == ""

func say(lines: Array) -> void:
	for l: String in lines:
		_queue.append(l)

func hush() -> void:
	_queue.clear()
	_st = 0
	story.text = ""

func info(t: String) -> void:
	note.text = t
	_nt = 4.0

func update(dt: float, s: Dictionary, playing: bool) -> void:
	for l: Label in [goal, prompt, acts, note, story]:
		l.visible = playing
	needs.visible = playing
	_st -= dt
	if _st <= 0:
		if _queue.is_empty():
			story.text = ""
		else:
			story.text = _queue.pop_front()
			_st = 2.6 + story.text.length() * 0.055
			story.set_meta("full", _st)
	if story.text != "":
		var full: float = story.get_meta("full")
		story.modulate.a = clampf((full - _st) * 1.6, 0, 1) * clampf(_st * 1.8, 0, 1)
	_nt -= dt
	note.modulate.a = clampf(_nt, 0, 1)
	show_all = maxf(0, show_all - dt)
	for k: String in ["wasser", "nahrung", "waerme", "kraft"]:
		var want := 1.0 if float(s[k]) < 0.55 or show_all > 0 else 0.0
		_icons[k] = lerpf(_icons[k], want, 1.0 - exp(-dt * 4))
		_icons[k + "_v"] = s[k]
	hit = maxf(0, hit - dt * 1.6)
	_bt -= dt
	var hurt: float = 1.0 - float(s.leben)
	var worst := minf(minf(s.wasser, s.nahrung), minf(s.waerme, s.kraft))
	var c := Color(0, 0, 0, 0.30).lerp(Color(0.02, 0.015, 0.02, 0.88), smoothstep(0.3, 0.0, worst))
	c = c.lerp(Color(0.30, 0.02, 0.01, 0.80), clampf(hurt * 0.7 + hit * 0.6, 0, 1))
	(vign.material as ShaderMaterial).set_shader_parameter("col", c)
	needs.queue_redraw()

func _draw_needs() -> void:
	var h := needs.size.y
	if goal.text != "": # weicher dunkler Grund, damit die Aufgabe auch vor hellem Himmel lesbar ist
		var gr := text_font.get_multiline_string_size(goal.text, HORIZONTAL_ALIGNMENT_LEFT, goal.size.x, 23, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
		var gs := Vector2(gr.x + 40.0, goal.get_line_count() * goal.get_line_height() + 24.0)
		needs.draw_style_box(_grund, Rect2(Vector2(24, 24), gs))
	_draw_marks()
	_draw_more(h)
	var x := 78.0
	for k: String in ["wasser", "nahrung", "waerme", "kraft"]:
		var a: float = _icons[k]
		if a < 0.02:
			continue
		var v: float = _icons.get(k + "_v", 1.0)
		var c := Vector2(x, h - 78)
		var low := smoothstep(0.35, 0.1, v)
		var col := INK.lerp(Color(1.0, 0.42, 0.25), low)
		var pulse := 1.0 + low * 0.07 * sin(Time.get_ticks_msec() * 0.006)
		needs.draw_circle(c, 33 * pulse, Color(0.05, 0.035, 0.03, 0.55 * a))
		needs.draw_arc(c, 29 * pulse, 0, TAU, 48, Color(col, 0.18 * a), 4, true)
		if v > 0.01:
			needs.draw_arc(c, 29 * pulse, -PI / 2, -PI / 2 + TAU * v, 48, Color(col, 0.95 * a), 4, true)
		_icon(k, c, Color(col, a))
		x += 84
	if progress >= 0:
		var c := Vector2(needs.size.x / 2, h - 150)
		needs.draw_arc(c, 24, 0, TAU, 48, Color(0, 0, 0, 0.45), 7, true)
		needs.draw_arc(c, 24, -PI / 2, -PI / 2 + TAU * clampf(progress, 0.001, 1), 48, Color(1.0, 0.72, 0.36), 5, true)

## Wegweiser: sichtbar als Ring mit Name und Weite, sonst als Pfeil am Rand
func _draw_marks() -> void:
	var cam: Camera3D = game.cam
	var size_ := needs.size
	for m: Array in game.marks:
		var at: Vector3 = m[0]
		var l := cam.global_transform.affine_inverse() * at
		var p := Vector2.INF
		if l.z < -0.1:
			p = cam.unproject_position(at) / needs.get_viewport_rect().size * size_
		var inside := p.is_finite() and Rect2(Vector2(50, 70), size_ - Vector2(100, 250)).has_point(p)
		if m[1] == "": # Kleinkram gleich vor dir
			if inside:
				needs.draw_circle(p, 2.6, Color(INK, 0.75 * clampf((8.0 - float(m[2])) / 2.0, 0.0, 1.0)), true, -1, true)
			continue
		var gold := Color(1.0, 0.80, 0.42, 0.95) if m[1] == "Etwas glänzt" else Color(INK, 0.9)
		var t := "%s  %d m" % [m[1], int(m[2])]
		if inside:
			needs.draw_circle(p, 8, Color(0, 0, 0, 0.35), true, -1, true)
			needs.draw_arc(p, 7, 0, TAU, 28, gold, 2, true)
			_mark_text(p + Vector2(0, -16), t, gold)
		else:
			var side := 1.0 if l.x >= 0 else -1.0
			var q := Vector2(size_.x / 2 + side * (size_.x / 2 - 44), size_.y * 0.52)
			if m[1] == "Ast":
				q.y += 58
			needs.draw_colored_polygon(PackedVector2Array([q + Vector2(side * 16, 0), q + Vector2(-side * 4, -10), q + Vector2(-side * 4, 10)]), gold)
			var halb := minf(text_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x / 2.0 + 6.0, 170.0)
			_mark_text(Vector2(clampf(q.x, halb + 26.0, size_.x - halb - 26.0), q.y - 20.0), t, gold)

func _mark_text(p: Vector2, t: String, c: Color) -> void:
	needs.draw_string_outline(text_font, p - Vector2(170, 0), t, HORIZONTAL_ALIGNMENT_CENTER, 340, 18, 6, Color(0, 0, 0, 0.6))
	needs.draw_string(text_font, p - Vector2(170, 0), t, HORIZONTAL_ALIGNMENT_CENTER, 340, 18, c)

## Leben und Ausdauer, Waffen, Tageszeit, Fadenkreuz, grosse Meldungen, Leben der Gegner
func _draw_more(h: float) -> void:
	var v: Survival = game.surv
	var s: Dictionary = game.s
	var w := needs.size.x
	for q: Array in [[float(s.leben), Color(0.86, 0.26, 0.18), 46.0, 9.0], [v.stam, Color(0.93, 0.80, 0.50), 33.0, 5.0]]:
		if q[1].g > 0.5 and v.stam > 0.99:
			continue
		needs.draw_rect(Rect2(w / 2 - 170, h - q[2], 340, q[3]), Color(0, 0, 0, 0.45))
		needs.draw_rect(Rect2(w / 2 - 170, h - q[2], 340 * clampf(q[0], 0, 1), q[3]), q[1])
	# Waffen
	var bx := w / 2 - 172.0
	var names := ["Klinge" if "klinge" in s.funde else ("Keil" if s.keil else "Hand"), "Axt", "Speer", "Fackel", "Bogen"]
	var have := [true, s.axt, s.speer > 0, s.fackel > 0 or s.glut > 0, s.bogen]
	for i in 5:
		if not have[i]:
			continue
		var on: bool = s.waffe == Survival.WAFFEN[i]
		var t := "%d  %s%s" % [i + 1, names[i], " ×%d" % s.speer if i == 2 else (" ×%d" % s.pfeil if i == 4 else "")]
		needs.draw_string_outline(text_font, Vector2(bx + i * 88, h - 60), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0, 0, 0, 0.55))
		needs.draw_string(text_font, Vector2(bx + i * 88, h - 60), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.72, 0.36) if on else Color(INK, 0.85))
	# Tageszeit als Bogen
	var c := Vector2(w / 2, 58)
	var u := fposmod(game.world.hour - 6.0, 24.0) / 12.0
	needs.draw_arc(c, 30, PI, TAU, 32, Color(INK, 0.30), 2, true)
	var a := PI + PI * fmod(u, 1.0)
	needs.draw_circle(c + Vector2(cos(a), sin(a)) * 30, 6, Color(1.0, 0.80, 0.42) if u < 1.0 else (Color(1.0, 0.32, 0.25) if v.siege == "blut" else Color(0.72, 0.80, 0.95)), true, -1, true)
	needs.draw_string(text_font, c + Vector2(-60, 0), "Tag %d" % game.world.day, HORIZONTAL_ALIGNMENT_CENTER, 120, 16, Color(INK, 0.75))
	if v.aiming:
		var m := needs.size / 2
		var sk := v.lvl("bogen" if s.waffe == "bogen" else "wurf")
		var full := v.charge >= 1.0
		needs.draw_arc(m, 26.0 - 13.0 * v.charge - sk * 1.8, 0, TAU, 40, Color(1.0, 0.78, 0.45, 0.95) if full else Color(INK, 0.7), 2.0 if full else 1.3, true)
		needs.draw_circle(m, 1.8, INK)
	for f in v.foes():
		if f is Beast and (f as Beast).life < (f as Beast).full - 0.01 and not game.cam.is_position_behind(f.position):
			var p: Vector2 = game.cam.unproject_position(f.position + Vector3(0, 1.15, 0)) / needs.get_viewport_rect().size * needs.size
			needs.draw_rect(Rect2(p.x - 27, p.y, 54, 4), Color(0, 0, 0, 0.5))
			needs.draw_rect(Rect2(p.x - 27, p.y, 54 * clampf((f as Beast).life / (f as Beast).full, 0, 1), 4), Color(0.86, 0.3, 0.2))
	if _bt > 0:
		var al := clampf(_bt, 0, 1) * clampf((4.2 - _bt) * 3.0, 0, 1)
		needs.draw_string_outline(title_font, Vector2(0, h * 0.27), _ban, HORIZONTAL_ALIGNMENT_CENTER, w, 58, 10, Color(0, 0, 0, 0.4 * al))
		needs.draw_string(title_font, Vector2(0, h * 0.27), _ban, HORIZONTAL_ALIGNMENT_CENTER, w, 58, Color(1.0, 0.80, 0.52, al))

func _icon(k: String, c: Vector2, col: Color) -> void:
	var p := PackedVector2Array()
	match k:
		"wasser":
			for i in 25:
				var t := TAU * i / 24.0
				p.append(c + Vector2(sin(t) * 9.5 * sin(t / 2), -cos(t) * 13.0 + 1))
		"nahrung":
			for o: Vector2 in [Vector2(-6, 4), Vector2(6, 4), Vector2(0, -5)]:
				needs.draw_circle(c + o, 5.6, col, true, -1, true)
			return
		"waerme":
			for q: Vector2 in [Vector2(1, -15), Vector2(3, -9), Vector2(8, -4), Vector2(10, 3), Vector2(8, 9), Vector2(3, 13), Vector2(-4, 13), Vector2(-9, 9), Vector2(-10, 2), Vector2(-8, -5), Vector2(-5, -1), Vector2(-3, -7)]:
				p.append(c + q)
			needs.draw_colored_polygon(p, col)
			needs.draw_colored_polygon(PackedVector2Array([c + Vector2(1, -1), c + Vector2(5, 6), c + Vector2(3, 11), c + Vector2(-3, 11), c + Vector2(-5, 7)]), Color(0.10, 0.06, 0.05, col.a * 0.85))
			return
		"kraft":
			for i in 21:
				var t := -1.9 + 3.8 * i / 20.0
				p.append(c + Vector2(cos(t + 0.6) * 12, sin(t + 0.6) * 12))
			for i in 21:
				var t := 1.35 - 2.7 * i / 20.0
				p.append(c + Vector2(-5, -3.5) + Vector2(cos(t + 0.6) * 10.5, sin(t + 0.6) * 10.5))
	needs.draw_colored_polygon(p, col)
