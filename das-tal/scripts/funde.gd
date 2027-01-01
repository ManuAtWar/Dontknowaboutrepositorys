extends Node3D
## Besondere Funde: einzelne Stuecke, die im Tal auf einem flachen Stein unter einem Steinhaufen liegen.
## Nur sie werden richtig aufgehoben: hinknien, greifen, aufstehen, anschauen.

const ALLE := {
	"klinge": ["Obsidianklinge", "Schwarzes Glas aus dem Berg. Schneidet und trifft viel härter als dein Faustkeil.", Vector2(46, -40),
		["Schwarz wie die Nacht, und schärfer als alles, was du je gehauen hast.", "Wer hat sie hier abgelegt?"]],
	"mantel": ["Grasmantel", "Tarnung eines Jägers. Tiere bemerken dich viel später.", Vector2(-108, 6),
		["Geflochtenes Gras. Es riecht nach Erde, nicht nach Mensch.", "Ein Jäger lag hier. Die Gazellen haben ihn nie gesehen."]],
	"kette": ["Kette deiner Mutter", "Zähne und Knochen an einer Schnur. Sie macht dir Mut: Schläge kosten weniger Ausdauer.", Vector2(62, 92),
		["Diese Kette kennst du. Sie gehörte deiner Mutter.", "Sie ging Wasser holen. Sie kam nie zurück."]],
	"ocker": ["Rote Erde", "Ocker, Farbe die nie vergeht. Damit malst du an die glatte Wand tief in der Höhle.", Vector2(2975.6, 2965.8),
		["Rote Erde. Sie färbt die Finger und geht nicht mehr ab.", "Irgendwo hier unten muss es eine glatte Wand geben."]],
	"feuerstein": ["Feuerstein und Katzengold", "Zwei Schläge, ein Funke. Feuer gelingt sofort, und Fackeln zündest du überall an.", Vector2(3027.5, 2936.6),
		["Du schlägst sie aneinander. Ein Funke springt, heller als jedes Reiben.", "Das ändert alles."]],
	"floete": ["Knochenflöte", "Taste B. Wer sie hört, wird ruhig: Weidetiere bleiben stehen, Jäger zögern.", Vector2(3037.4, 2946.4),
		["Ein hohler Knochen mit Löchern. Du pustest hinein.", "Es klingt wie Wind, der etwas sagen will."]],
	"erbstueck": ["Faustkeil der Ahnen", "Aus der Hand des ersten Menschen im Tal. Scharf wie am ersten Tag, trifft hart und bricht das Eis.", Vector2(-6, 97),
		["Ein Stein, von einer Hand geformt. Deiner Hand.", "Jemand hat ihn hier liegen lassen. Für dich."]],
	"schleuder": ["Speerschleuder", "Ein Hebel aus Geweih. Dein Speer fliegt viel schneller und weiter.", Vector2(46, -40),
		["Ein Haken aus Geweih. Du legst den Speer hinein, und dein Arm ist plötzlich doppelt so lang.", "Damit holst du ein Rentier von weitem."]]}
const NUR_1 := ["klinge", "mantel", "kette", "feuerstein"]
const NUR_2 := ["erbstueck", "schleuder"]
const NUR_3 := ["klinge", "mantel", "kette", "erbstueck", "schleuder", "ocker"]   ## nicht bei den Bauern

var v: Survival
var parts := {}        ## Name -> {node, pos, rest}

func setup(s: Survival) -> void:
	v = s
	var w: World = v.g.world
	for k: String in ALLE:
		if k in ([NUR_2, NUR_1, NUR_3][World.epoche - 1] as Array):
			continue
		var p := _place(ALLE[k][2])
		var slab := MeshInstance3D.new()
		slab.mesh = MeshTools.rock(17, Color(0.47, 0.44, 0.40), w.fels, 0.5)
		slab.scale = Vector3(0.36, 0.20, 0.30)
		slab.position = p + Vector3(0, 0.10, 0)
		add_child(slab)
		if p.x < 2000.0 and k != "erbstueck":
			_haufen(p)
		var n := make(k, w)
		n.top_level = true
		add_child(n)
		var rest := Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, PI / 2), p + Vector3(0, 0.31, 0))
		n.global_transform = rest
		parts[k] = {"node": n, "pos": rest.origin, "rest": rest, "slab": slab}

## Fundstueck an einen anderen Ort legen
func setze(k: String, p: Vector3) -> void:
	var q: Dictionary = parts[k]
	p = v.g.world.ground(p)
	q.slab.position = p + Vector3(0, 0.10, 0)
	q.rest.origin = p + Vector3(0, 0.31, 0)
	q.pos = q.rest.origin
	q.node.global_transform = q.rest

## Steinhaufen daneben, von weitem zu sehen
func _haufen(p: Vector3) -> void:
	var w: World = v.g.world
	var side := Vector3(1.5, 0, 1.1)
	var y := -0.05
	for i in 5: # Steinhaufen, von weitem zu sehen
		var r: float = [0.42, 0.34, 0.27, 0.20, 0.12][i]
		var m := MeshInstance3D.new()
		m.mesh = MeshTools.rock(30 + i, Color(0.52, 0.49, 0.45) * (0.9 + 0.05 * i), w.fels, 0.75)
		m.scale = Vector3(r, r * 0.62, r * 0.9)
		m.rotation.y = i * 1.9
		var at := w.ground(p + side)
		m.position = at + Vector3(sin(i * 2.1) * 0.03, y + r * 0.42, cos(i * 1.7) * 0.03)
		y += r * 0.78
		add_child(m)
	w.block(Vector2(p.x + side.x, p.z + side.z), 0.42)

func _place(q: Vector2) -> Vector3:
	var w: World = v.g.world
	if q.x > 2000.0:
		return w.ground(w.push_out(Vector3(q.x, 0, q.y), 0.5))
	for i in 400: # in Schnecken nach aussen, bis der Platz frei, flach und trocken ist
		var a := i * 0.7
		var p := Vector3(q.x + cos(a) * i * 0.12, 0, q.y + sin(a) * i * 0.12)
		if w.river_dist(p.x, p.z) > 5.0 and w.normal(p.x, p.z).y > 0.95 and w.push_out(p, 2.3) == p:
			return w.ground(p)
	return w.ground(Vector3(q.x, 0, q.y))

## Griff im Ursprung, das Stueck zeigt nach oben (Kette und Mantel haengen)
static func make(k: String, w: World) -> Node3D:
	var n := Node3D.new()
	var st := MeshTools.begin()
	match k:
		"klinge":
			for i in 7:
				MeshTools.ball(st, Vector3(0, -0.05 + i * 0.016, 0), Vector3(0.017, 0.010, 0.014), Color(0.55, 0.38, 0.22) * (0.85 + 0.1 * (i % 2)), 10, 5)
			_part(n, MeshTools.done(st, w.vcol))
			var glass := StandardMaterial3D.new()
			glass.vertex_color_use_as_albedo = true
			glass.roughness = 0.12
			glass.metallic_specular = 0.9
			var b := MeshInstance3D.new()
			b.mesh = MeshTools.rock(8, Color(0.05, 0.05, 0.07), glass, 1.4, 12, 9)
			b.scale = Vector3(0.037, 0.074, 0.013)
			b.position = Vector3(0, 0.115, 0)
			n.add_child(b)
		"mantel":
			var rng := RandomNumberGenerator.new()
			rng.seed = 4
			for i in 70:
				var a := rng.randf() * TAU
				var r := rng.randf_range(0.01, 0.05)
				var o := Vector3(cos(a) * r, 0, sin(a) * r)
				MeshTools.tube(st, o, o * 2.6 + Vector3(0, -rng.randf_range(0.14, 0.30), 0), 0.006, 0.002, Color(0.66, 0.60, 0.30).lerp(Color(0.38, 0.44, 0.18), rng.randf()), 4)
			for i in 12:
				MeshTools.ball(st, Vector3(cos(TAU * i / 12.0) * 0.04, 0.0, sin(TAU * i / 12.0) * 0.04), Vector3(0.016, 0.012, 0.016), Color(0.50, 0.38, 0.20), 6, 4)
			_part(n, MeshTools.done(st, w.vcol))
		"erbstueck":
			var alt := w.fels.duplicate() as ShaderMaterial
			alt.set_shader_parameter("schnee", 0.0)
			_part(n, MeshTools.rock(8, Color(0.44, 0.40, 0.37), alt, 1.4, 14, 10))
			(n.get_child(0) as Node3D).scale = Vector3(0.050, 0.085, 0.024)
			(n.get_child(0) as Node3D).position.y = 0.04
			for i in 3: # verblasste rote Finger
				MeshTools.ball(st, Vector3(-0.012 + i * 0.013, 0.035 + 0.006 * (i % 2), 0.0225), Vector3(0.0045, 0.022, 0.003), Color(0.50, 0.13, 0.07), 8, 5)
			_part(n, MeshTools.done(st, w.vcol))
		"schleuder":
			var geweih := Color(0.74, 0.63, 0.46)
			MeshTools.branch(st, [Vector3(0, -0.10, 0), Vector3(0.004, 0.10, 0.004), Vector3(0, 0.36, 0)], [0.013, 0.011, 0.008], geweih, 10, 3)
			MeshTools.tube(st, Vector3(0, 0.35, 0), Vector3(0, 0.325, 0.034), 0.008, 0.003, geweih, 8)
			for i in 6:
				MeshTools.ball(st, Vector3(0, -0.07 + i * 0.015, 0), Vector3(0.017, 0.009, 0.017), Color(0.36, 0.22, 0.13), 10, 5)
			_part(n, MeshTools.done(st, w.vcol))
		"ocker":
			_part(n, MeshTools.rock(12, Color(0.62, 0.16, 0.07), w.fels, 0.9, 14, 10))
			(n.get_child(0) as Node3D).scale = Vector3(0.055, 0.045, 0.06)
			(n.get_child(0) as Node3D).position.y = 0.02
		"feuerstein":
			_part(n, MeshTools.rock(5, Color(0.16, 0.17, 0.19), w.fels, 0.9, 14, 10))
			(n.get_child(0) as Node3D).scale = Vector3(0.045, 0.05, 0.03)
			var gold := StandardMaterial3D.new()
			gold.vertex_color_use_as_albedo = true
			gold.metallic = 0.85
			gold.roughness = 0.28
			_part(n, MeshTools.rock(9, Color(0.86, 0.68, 0.30), gold, 1.6, 7, 5))
			(n.get_child(1) as Node3D).scale = Vector3.ONE * 0.036
			(n.get_child(1) as Node3D).position = Vector3(0.05, 0.05, 0)
		"floete":
			var bone := Color(0.85, 0.78, 0.63)
			MeshTools.tube(st, Vector3(0, -0.07, 0), Vector3(0, 0.17, 0.006), 0.0125, 0.0095, bone, 14)
			MeshTools.ball(st, Vector3(0, -0.072, 0), Vector3(0.016, 0.014, 0.015), bone, 12, 8)
			for i in 5:
				MeshTools.ball(st, Vector3(0, -0.015 + i * 0.030, 0.0105), Vector3(0.0036, 0.0045, 0.0026), Color(0.06, 0.045, 0.035), 8, 6)
			_part(n, MeshTools.done(st, w.vcol))
		"kette":
			_beads(st, Vector3(0, -0.10, 0), 0.075, 0.10, 0.0)
			_part(n, MeshTools.done(st, w.vcol))
	return n

static func _part(n: Node3D, m: Mesh) -> void:
	var i := MeshInstance3D.new()
	i.mesh = m
	n.add_child(i)

static func _beads(st: SurfaceTool, c: Vector3, rx: float, ry: float, lean: float) -> void:
	var count := 30
	for i in count:
		var a := TAU * i / count
		var p := c + Vector3(sin(a) * rx, cos(a) * ry, -cos(a) * lean)
		MeshTools.ball(st, p, Vector3.ONE * 0.0065, Color(0.86, 0.80, 0.66) if i % 3 else Color(0.55, 0.20, 0.12), 7, 5)
		if absi(i - count / 2) <= 4 and i % 2 == 1: # Zaehne vorn
			MeshTools.tube(st, p, p + Vector3(sin(a) * 0.006, -0.040, 0.004), 0.0062, 0.001, Color(0.93, 0.89, 0.78), 6)

func find() -> Dictionary:
	for k: String in parts:
		var q: Dictionary = parts[k]
		if k not in v.s.funde and Vector2(q.pos.x - v.g.pos.x, q.pos.z - v.g.pos.z).length() < 1.7:
			return {"art": "fund", "name": k, "node": q.node, "pos": q.pos}
	return {}

func take(k: String) -> void:
	v.s.funde.append(k)
	if k in ["klinge", "erbstueck"]:
		v.s.keil = true
	v.g.hud.banner(ALLE[k][0])
	v.g.hud.info(ALLE[k][1])
	v.g.hud.say(ALLE[k][3])
	v.g._play("nehmen", -2, 0.8)
	v.g.save_game()

func tick(_dt: float) -> void:
	var lifting: bool = v.g.busy == "heben"
	for k: String in parts:
		var q: Dictionary = parts[k]
		var mine: bool = lifting and v.g.target.get("name", "") == k
		(q.node as Node3D).visible = k not in v.s.funde
		if not mine: # liegt da, auch wenn das Aufheben gestoert wurde
			(q.node as Node3D).global_transform = q.rest
	var man: Human = v.g.man
	man.pick = v.g.target.node if lifting else null
	man.pick_from = v.g.target.pos if lifting else Vector3.ZERO
	man.pick_u = clampf(v.g.busy_t / v.g.busy_len, 0.0, 1.0) if lifting else 0.0
	man.wear(v.s.funde + (["kleid"] if v.s.kleid else []), v.g.world)
