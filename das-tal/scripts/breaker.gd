extends Node3D
## Zerstoerung: Baeume, Felsen und Buesche tragen innen ein Wuerfelgitter. Schlaege nehmen Wuerfel heraus,
## was den Halt am Boden verliert, bricht ab und faellt als Starrkoerper.

const DIRS := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
const MAX_PIECES := 36
const MAX_CUBES := 420
const SMALL := 9            ## kleinere Stuecke zerfallen in lose Wuerfel

## Bauplan einer Form: Gitter und Blattbueschel im Raum des Meshes
class Form:
	var mesh: Mesh
	var kind := ""            ## holz, stein, busch
	var cell := 0.09
	var o := Vector3.ZERO
	var n := Vector3i.ZERO
	var base := PackedByteArray()
	var cells := PackedInt32Array()
	var shell := PackedInt32Array()   ## Paare: leere Randzelle, zugehoerige feste Zelle
	var blobs := []                   ## [Mitte, Radien]
	var trunk := []                   ## Stammschlaeuche fuer die Kerbe
	var blob_cell := PackedInt32Array()
	var blob_mesh: Array[Mesh] = []
	var leaf: Material
	var inner := Color(0.72, 0.52, 0.32)
	var steps := PackedInt32Array()
	func at(i: int) -> Vector3:
		@warning_ignore("integer_division")
		return o + (Vector3(i % n.x, (i / n.x) % n.y, i / (n.x * n.y)) + Vector3.ONE * 0.5) * cell
	func index(p: Vector3) -> int:
		var q := Vector3i(((p - o) / cell).floor())
		if q.x < 1 or q.y < 1 or q.z < 1 or q.x >= n.x - 1 or q.y >= n.y - 1 or q.z >= n.z - 1:
			return -1
		return q.x + n.x * (q.y + n.y * q.z)

## Ein zusammenhaengendes Stueck: stehender Rest oder gefallenes Teil
class Part:
	var form: Form
	var own := PackedInt32Array()
	var has := PackedByteArray()
	var blobs: Array[int] = []
	var node: Node3D          ## StaticBody3D oder RigidBody3D
	var local := Transform3D.IDENTITY ## Meshraum -> node
	var obj := {}
	var speed := 0.0
	var cracks := 0
	var reach := 0.0          ## groesster Abstand eines Wuerfels von node
	var side := 0.0           ## -1 Stumpf, +1 abgebrochener Teil, 0 steht noch
	var smooth := PackedByteArray() ## Wuerfel hinter der glatten Bruchstelle
	var lean := {}            ## kippt gerade ueber den Rest am Stamm

var drop_cb := Callable()    ## (Art, Ort): etwas Brauchbares faellt ab
var crack_cb := Callable()   ## (Ort, Richtung): Ein Baum beginnt zu kippen
var hurt_cb := Callable()    ## (Mensch oder Tier, Schaden 0..1)
var bodies: Array[Node3D] = [] ## wen Bruchstuecke treffen koennen
var _safe := {}              ## Getroffene sind kurz unverwundbar
var noise_cb := Callable()   ## (Name, Lautstaerke, Tonhoehe)
var objects: Array[Dictionary] = []
var pieces: Array[Part] = []
var shake := 0.0
var _w: World
var _grid := {}              ## 16-m-Felder -> Objekte
var _forms := {}
var _cubes: Array[Dictionary] = []
var _cube_mm: MultiMesh
var _player: AnimatableBody3D
var _yield := {"holz": 0.0, "stein": 0.0}
var _todo: Array[Callable] = []
var _tremble := []           ## [Part, Zeit, Achse]
var _awake: Array[Part] = []   ## angeschlagene Felsen

func setup(w: World) -> void:
	_w = w
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var hm := HeightMapShape3D.new()
	hm.map_width = World.N
	hm.map_depth = World.N
	var data := PackedFloat32Array()
	data.resize(World.N * World.N)
	for i in data.size():
		data[i] = w._h[i] * 0.5
	hm.map_data = data
	cs.shape = hm
	cs.scale = Vector3.ONE * 2.0
	ground.add_child(cs)
	add_child(ground)
	_player = AnimatableBody3D.new()
	_player.sync_to_physics = false
	_player.collision_layer = 2
	_player.collision_mask = 0
	var pc := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.6
	pc.shape = cap
	pc.position.y = 0.85
	_player.add_child(pc)
	add_child(_player)
	var bm := BoxMesh.new()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	bm.material = m
	_cube_mm = MultiMesh.new()
	_cube_mm.transform_format = MultiMesh.TRANSFORM_3D
	_cube_mm.use_colors = true
	_cube_mm.mesh = bm
	_cube_mm.instance_count = MAX_CUBES
	_cube_mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _cube_mm
	mi.custom_aabb = AABB(Vector3(-300, -50, -300), Vector3(600, 400, 600))
	add_child(mi)

# ---------------------------------------------------------------- Formen
func _grid_for(f: Form, lo: Vector3, hi: Vector3) -> void:
	f.o = lo - Vector3.ONE * f.cell * 2.0
	f.n = Vector3i(((hi - lo) / f.cell).ceil()) + Vector3i.ONE * 4
	f.base.resize(f.n.x * f.n.y * f.n.z)
	f.steps = PackedInt32Array([1, -1, f.n.x, -f.n.x, f.n.x * f.n.y, -f.n.x * f.n.y])

func _seal(f: Form) -> void:
	for i in f.base.size():
		if f.base[i]:
			f.cells.append(i)
	var seen := {}
	for i in f.cells:
		for dz in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					var j: int = i + dx + f.n.x * (dy + f.n.y * dz)
					if j >= 0 and j < f.base.size() and not f.base[j] and not seen.has(j):
						seen[j] = true
						f.shell.append(j)
						f.shell.append(i)
	for b: Array in f.blobs:
		var best := f.cells[0]
		var bd := INF
		for i in f.cells:
			var d := f.at(i).distance_squared_to(b[0])
			if d < bd:
				bd = d
				best = i
		f.blob_cell.append(best)

## tubes: [von, bis, Radius unten, Radius oben]
func add_plant(mesh: ArrayMesh, kind: String, cell: float, tubes: Array, blobs: Array, cards: int) -> void:
	var f := Form.new()
	f.kind = kind
	f.cell = cell
	f.blobs = blobs
	f.leaf = mesh.surface_get_material(1)
	if kind == "holz":
		f.trunk = tubes.slice(0, 2)
	var wood := ArrayMesh.new()
	wood.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(0))
	f.mesh = wood
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for t: Array in tubes:
		for k in 2:
			lo = lo.min((t[k] as Vector3) - Vector3.ONE * float(t[2]))
			hi = hi.max((t[k] as Vector3) + Vector3.ONE * float(t[2]))
	_grid_for(f, lo, hi)
	for t: Array in tubes:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var cnt := int(ceil(a.distance_to(b) / (cell * 0.5)))
		for k in cnt + 1:
			var u := float(k) / cnt
			var c := a.lerp(b, u)
			var r := lerpf(t[2], t[3], u)
			f.base[f.index(c)] = 1 # duenne Zweige bleiben verbunden
			var m := int(ceil(r / cell))
			for x in range(-m, m + 1):
				for y in range(-m, m + 1):
					for z in range(-m, m + 1):
						var i := f.index(c + Vector3(x, y, z) * cell)
						if i >= 0 and f.at(i).distance_to(c) <= r:
							f.base[i] = 1
	_bridge(f, tubes)
	# Blattwolke in einzelne Bueschel zerlegen
	var arr := mesh.surface_get_arrays(1)
	for i in blobs.size():
		var part := []
		part.resize(Mesh.ARRAY_MAX)
		for ch: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
			part[ch] = arr[ch].slice(i * cards * 6, (i + 1) * cards * 6)
		var bm := ArrayMesh.new()
		bm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part)
		bm.surface_set_material(0, f.leaf)
		f.blob_mesh.append(bm)
	_seal(f)
	_forms[mesh] = f

## Schraege duenne Zweige beruehren sich sonst nur ueber Eck: Zwischenzellen fuellen
func _bridge(f: Form, tubes: Array) -> void:
	for t: Array in tubes:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var last := Vector3i(((a - f.o) / f.cell).floor())
		var cnt := int(ceil(a.distance_to(b) / (f.cell * 0.25)))
		for k in cnt + 1:
			var q := Vector3i(((a.lerp(b, float(k) / cnt) - f.o) / f.cell).floor())
			while last != q:
				if last.x != q.x: last.x += signi(q.x - last.x)
				elif last.y != q.y: last.y += signi(q.y - last.y)
				else: last.z += signi(q.z - last.z)
				f.base[last.x + f.n.x * (last.y + f.n.y * last.z)] = 1

## Felsen sind von der Mitte aus sternfoermig: Strahlen zu jeder Flaeche fuellen
func add_rock(mesh: Mesh, col: Color) -> void:
	var f := Form.new()
	f.kind = "stein"
	f.cell = 0.10
	f.inner = col * 0.86
	f.mesh = mesh
	var bb := mesh.get_aabb()
	_grid_for(f, bb.position, bb.end)
	var t := mesh.get_faces()
	for k in range(0, t.size(), 3):
		for uv: Vector2 in [Vector2(0.33, 0.33), Vector2(0.05, 0.05), Vector2(0.9, 0.05), Vector2(0.05, 0.9), Vector2(0.5, 0.0), Vector2(0.0, 0.5), Vector2(0.5, 0.5)]:
			var p := t[k] * (1.0 - uv.x - uv.y) + t[k + 1] * uv.x + t[k + 2] * uv.y
			var cnt := int(ceil(p.length() / (f.cell * 0.7)))
			for s in cnt + 1:
				var i := f.index(p * 0.97 * (float(s) / cnt))
				if i >= 0:
					f.base[i] = 1
	_seal(f)
	_forms[mesh] = f

func register(mesh: Mesh, mm: MultiMesh, xf: Array[Transform3D], block_r: Callable) -> void:
	var f: Form = _forms[mesh]
	for i in xf.size():
		var o := {"id": objects.size(), "form": f, "xf": xf[i], "mm": mm, "i": i, "part": null, "hits": [], "block": float(block_r.call(xf[i])), "blocked": true, "col": null}
		objects.append(o)
		var k := Vector2i(int(floor(xf[i].origin.x / 16)), int(floor(xf[i].origin.z / 16)))
		if not _grid.has(k):
			_grid[k] = []
		_grid[k].append(o)

func _near(p: Vector3, r: float) -> Array:
	var out := []
	for x in range(int(floor((p.x - r) / 16)), int(floor((p.x + r) / 16)) + 1):
		for z in range(int(floor((p.z - r) / 16)), int(floor((p.z + r) / 16)) + 1):
			for o: Dictionary in _grid.get(Vector2i(x, z), []):
				var q: Vector3 = o.xf.origin
				if Vector2(q.x - p.x, q.z - p.z).length() < r:
					out.append(o)
	return out

# ---------------------------------------------------------------- Treffer
func _solid(f: Form, has: PackedByteArray, blobs: Array, p: Vector3) -> bool:
	var i := f.index(p)
	if i >= 0 and has[i]:
		return true
	if f.kind == "busch":
		for b: int in blobs:
			if ((p - f.blobs[b][0]) / f.blobs[b][1]).length() < 1.0:
				return true
	return false

## Sucht vom Koerper aus in Blickrichtung das erste feste Stueck
func aim(from: Vector3, dir: Vector3, reach := 2.1, sharp := false) -> Dictionary:
	var cand := []
	for o: Dictionary in _near(from, 9.0):
		if o.part:
			cand.append([o.part, (o.part.node.global_transform * o.part.local).affine_inverse(), o])
		else:
			cand.append([null, (o.xf as Transform3D).affine_inverse(), o])
	for pc in pieces:
		if pc.node.global_position.distance_to(from) < 8.0:
			cand.append([pc, (pc.node.global_transform * pc.local).affine_inverse(), pc.obj])
	var right := dir.cross(Vector3.UP).normalized()
	# erst genau, dann etwas daneben: Zielen soll verzeihen
	for off: Vector2 in [Vector2.ZERO, Vector2(0.14, 0), Vector2(-0.14, 0), Vector2(0, -0.35), Vector2(0.3, -0.2), Vector2(-0.3, -0.2), Vector2(0, -0.7), Vector2(0.3, -0.7), Vector2(-0.3, -0.7)]:
		if off.y < 0 and off.x == 0 and off.y > -0.5: # Kerbe schon durch? Dann das uebrige Holz daneben suchen
			var rest := _rest(cand, from, dir, reach)
			if not rest.is_empty():
				return rest
		var d := (dir + right * off.x + Vector3.UP * off.y).normalized()
		var s := 0.0 if sharp else 0.15
		while s < reach:
			var p := from + d * s
			for c: Array in cand:
				var f: Form = c[2].form
				var has: PackedByteArray = c[0].has if c[0] else f.base
				var bl: Array = c[0].blobs if c[0] else range(f.blobs.size())
				if _solid(f, has, bl, c[1] * p):
					return {"part": c[0], "obj": c[2], "pos": p, "dir": d, "kind": f.kind}
			s += 0.045
		if sharp: # Geschosse treffen nur genau
			return {}
	return {}

## Schiebt Mensch und Tier aus angeschlagenen Felsen heraus, Wuerfel fuer Wuerfel
func push(p: Vector3, r: float) -> Vector3:
	for a in _awake:
		var c: Vector3 = a.obj.xf.origin
		if Vector2(p.x - c.x, p.z - c.z).length() > a.obj.block * 1.6 + 1.0:
			continue
		p = _push_part(a, p, r)
	for a in pieces: # liegende Staemme und Brocken; ueber duenne Aeste steigt man hinweg
		if a.own.size() >= 40 and _beside(a, p, r):
			p = _push_part(a, p, r)
	return p

func _beside(a: Part, p: Vector3, r: float) -> bool:
	var c := a.node.position
	return Vector2(p.x - c.x, p.z - c.z).length() < a.reach + r

func _push_part(a: Part, p: Vector3, r: float) -> Vector3:
	var inv := (a.node.transform * a.local).affine_inverse()
	for step in 4:
		var out := Vector3.ZERO
		for k in 12:
			var d := Vector3(cos(TAU * k / 12), 0, sin(TAU * k / 12))
			for y: float in [0.45, 0.95, 1.45]:
				var i := a.form.index(inv * (Vector3(p.x, _w.height(p.x, p.z) + y, p.z) + d * r))
				if i >= 0 and a.has[i]:
					out -= d
					break
		if out.length() < 0.01:
			break
		p += out.normalized() * 0.05
	return p

## Trifft ein schnelles, schweres Stueck Mensch oder Tier?
func _crush() -> void:
	if not hurt_cb.is_valid():
		return
	var now := Time.get_ticks_msec()
	for a in pieces:
		var rb: RigidBody3D = a.node
		if a.speed < 2.5 or rb.mass < 15.0:
			continue
		var inv := (rb.transform * a.local).affine_inverse()
		for b in bodies:
			if not b.visible or now < int(_safe.get(b, 0)) or not _beside(a, b.position, 0.4):
				continue
			var i := _touch(a, inv, b)
			if i < 0:
				continue
			var q: Vector3 = rb.transform * a.local * a.form.at(i)
			var v := (rb.linear_velocity + rb.angular_velocity.cross(q - rb.position)).length()
			if v > 2.5:
				_safe[b] = now + 1200
				hurt_cb.call(b, clampf((v - 1.5) * 0.09 * clampf(rb.mass / 200.0, 0.25, 2.0), 0.04, 0.7))

## Erster Wuerfel des Stuecks, der im Koerper steckt. Das Netz ist so dicht, dass auch duennes Holz nicht durchfaellt.
func _touch(a: Part, inv: Transform3D, b: Node3D) -> int:
	var low := 0.4 if b is Human else 0.3
	var high := 1.65 if b is Human else 0.95
	var rows := ceili((high - low) / 0.13)
	for k in 25:
		var d := Vector3.ZERO
		if k > 0: # innerer Ring 8, aeusserer Ring 16 Punkte
			var ang := TAU * k / 8.0 if k <= 8 else TAU * k / 16.0
			d = Vector3(cos(ang), 0, sin(ang)) * (0.18 if k <= 8 else 0.36)
		for y in rows + 1:
			var i := a.form.index(inv * (b.position + d + Vector3.UP * lerpf(low, high, float(y) / rows)))
			if i >= 0 and a.has[i]:
				return i
	return -1

## Naechstes Holz eines angeschlagenen, noch stehenden Baums vor dem Schlagenden
func _rest(cand: Array, from: Vector3, dir: Vector3, reach: float, low := 0.35, high := 1.5) -> Dictionary:
	var best := {}
	var bd := reach
	var flat := Vector3(dir.x, 0, dir.z).normalized()
	for c: Array in cand:
		if not c[0] or c[0].node is RigidBody3D or c[2].form.kind != "holz":
			continue
		var xf: Transform3D = c[0].node.transform * c[0].local
		for i: int in c[0].own:
			var q: Vector3 = xf * c[2].form.at(i)
			var up: float = q.y - c[2].xf.origin.y
			var v := q - from
			if up < low or up > high or v.length() > bd or Vector3(v.x, 0, v.z).normalized().dot(flat) < 0.6:
				continue
			bd = v.length()
			best = {"part": c[0], "obj": c[2], "pos": q, "dir": v.normalized(), "kind": "holz"}
	return best

func strike(hit: Dictionary, power: float) -> void:
	var part: Part = hit.part
	if part and (not is_instance_valid(part.node) or part.node.is_queued_for_deletion()):
		return # das Stueck ist zerfallen, waehrend der Schlag noch in der Luft war
	if not part:
		part = _wake(hit.obj)
	if hit.kind == "holz" and part.side == 0.0 and part.node is StaticBody3D and _chop(part, hit, power):
		return
	var r := power * ({"holz": 0.78, "stein": 1.3, "busch": 1.6}[hit.kind] as float)
	r = maxf(r, part.form.cell * part.local.basis.get_scale().x * 1.3) # grosse Felsen haben grosse Wuerfel
	_carve(part, hit.pos + (hit.dir as Vector3) * r * 0.35, r, hit.dir)
	shake = maxf(shake, 0.35)

# ---------------------------------------------------------------- Kerbe und Faellen
## Mitte und Radius des Stamms in Hoehe y (Meshraum)
func _trunk(f: Form, y: float) -> Array:
	var t: Array = f.trunk[0] if y < 0.475 else f.trunk[1]
	var u := clampf((y - t[0].y) / (t[1].y - t[0].y), 0.0, 1.0)
	return [(t[0] as Vector3).lerp(t[1], u), lerpf(t[2], t[3], u)]

## Kerbe im Spielstand: [Hoehe, Winkel, Tiefe]; [1] am Ende heisst gefaellt
func _notches(o: Dictionary) -> Array:
	return o.hits.filter(func(h: Array) -> bool: return h.size() == 3)

func _apex(f: Form, n: Array) -> Array:
	var c := _trunk(f, n[0])
	var out := Vector3(cos(n[1]), 0, sin(n[1]))
	var a: Vector3 = c[0] + out * (float(c[1]) - float(n[2]))
	a.y = n[0]
	return [a, out]

## Wohin die Klinge zielt: in die offene Kerbe, sonst auf die Rinde
func mark(hit: Dictionary) -> Vector3:
	if hit.is_empty():
		return Vector3.ZERO
	if hit.kind != "holz" or not hit.part or hit.part.side != 0.0:
		return hit.pos
	var xf: Transform3D = hit.part.node.transform * hit.part.local
	for n: Array in _notches(hit.obj):
		var a := _apex(hit.obj.form, n)
		var p: Vector3 = xf * (a[0] + a[1] * 0.05)
		if Vector2(p.x - hit.pos.x, p.z - hit.pos.z).length() < 0.35:
			return p
	return hit.pos

func _chop(part: Part, hit: Dictionary, power: float) -> bool:
	var f := part.form
	var xf := part.node.transform * part.local
	var q: Vector3 = xf.affine_inverse() * (hit.pos as Vector3)
	var c := _trunk(f, q.y)
	if q.y > f.trunk[1][1].y - 0.1 or Vector2(q.x - c[0].x, q.z - c[0].z).length() > float(c[1]) + f.cell * 1.5:
		return false # Ast getroffen, nicht den Stamm
	var sc := part.local.basis.get_scale().x
	var out: Vector3 = part.local.basis.inverse() * -(hit.dir as Vector3)
	var ang := atan2(out.z, out.x)
	var all := _notches(part.obj)
	var n := []
	for k: Array in all:
		if absf(angle_difference(k[1], ang)) < 1.05:
			n = k
	if n.is_empty() and all.size() == 3:
		n = all[0]
	if n.is_empty():
		var y: float = all[0][0] if all else clampf(q.y, 0.5 / sc, minf(1.1 / sc, f.trunk[1][1].y - 0.45))
		n = [y, ang, 0.0]
		part.obj.hits.append(n)
		all.append(n)
	n[2] += power * randf_range(0.21, 0.29) / sc * (1.5 if n[2] == 0.0 else 1.0)
	var a := _apex(f, n)
	var at: Vector3 = xf * (a[0] + a[1] * float(n[2]) * 0.7)
	var away: Vector3 = (part.local.basis * (a[1] as Vector3)).normalized()
	_chips(at, away, f.inner, 9 if power > 0.2 else 5)
	_puff(at, 4, 0.30, 0.8, Color(f.inner.r, f.inner.g, f.inner.b, 0.25), preload("res://assets/textures/weich.png"), -0.1, 0.06)
	_gain(f, power * 0.045, at + away * 0.5)
	shake = maxf(shake, 0.30)
	_tremble.append([part, 0.0, Vector3.UP.cross(-away).normalized()])
	if part.blobs and randf() < 0.75: # Laub rieselt
		var b: int = part.blobs.pick_random()
		_puff(xf * (f.blobs[b][0] as Vector3), 5, 0.13, 3.4, Color(0.42, 0.46, 0.17), preload("res://assets/textures/laub.png"), -1.2, 0.7)
	var sum := 0.0
	for k: Array in all:
		sum += k[2]
	if sum > float(_trunk(f, n[0])[1]) * 1.42:
		part.obj.hits.append([1])
		_fell(part, false)
	else:
		_build(part)
	return true

## Trennt den Stamm an der Kerbe; der obere Teil neigt sich zur tiefsten Kerbe und kippt
func _fell(part: Part, quiet: bool) -> void:
	var f := part.form
	var deep: Array = _notches(part.obj).reduce(func(a: Array, b: Array) -> Array: return a if a[2] >= b[2] else b)
	var y0: float = deep[0]
	var left := part.has.duplicate()
	var seeds := PackedInt32Array()
	var foot := _foot(part.obj)
	for i in part.own:
		var y := f.at(i).y
		if y >= y0:
			left[i] = 0
		elif y < foot:
			seeds.append(i)
	var stump := _flood(f, left, seeds)
	left = part.has.duplicate()
	for i in stump:
		left[i] = 0
	var groups: Array[PackedInt32Array] = []
	for i in part.own:
		if left[i]:
			groups.append(_flood(f, left, PackedInt32Array([i])))
	var xf := part.node.transform * part.local
	var a := _apex(f, deep)
	var away: Vector3 = (part.local.basis * (a[1] as Vector3)).normalized()
	if not quiet:
		for g in groups:
			if g.size() < SMALL:
				_burst(f, xf, g, Vector3.UP * 0.5, 9, xf.basis.get_scale().x)
				continue
			var p := _spawn(part, g, xf, Vector3.ZERO, Vector3.ZERO, away, true)
			p.side = 1.0
			p.smooth = _beyond(f, y0, 1.0)
			_build(p)
			var rb: RigidBody3D = p.node
			rb.add_collision_exception_with(part.node)
			rb.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
			rb.freeze = true
			p.lean = {"t": 0.0, "pivot": xf * (a[0] as Vector3), "axis": Vector3.UP.cross(away).normalized(), "from": rb.transform, "pins": []}
		if crack_cb.is_valid():
			crack_cb.call(xf * (a[0] as Vector3), away)
	part.side = -1.0
	part.smooth = _beyond(f, y0, -1.0)
	part.own = stump
	part.has.fill(0)
	for i in stump:
		part.has[i] = 1
	part.blobs.clear()
	part.node.rotation = Vector3.ZERO
	_build(part)

func _beyond(f: Form, y0: float, side: float) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(f.base.size())
	for i in f.cells:
		var d := (f.at(i).y - y0) * side
		if d <= 0.0 and d > -f.cell * 2.5:
			out[i] = 1
	return out

const LEAN := 2.0           ## so lange knarrt der Baum, bevor er faellt
func _lean(dt: float) -> void:
	for p in pieces:
		if p.lean.is_empty():
			continue
		var l := p.lean
		var rb: RigidBody3D = p.node
		l.t += dt
		if l.t < LEAN:
			var u: float = l.t / LEAN
			var ang := 0.13 * u * u * u + 0.004 * sin(l.t * 23.0) * u
			var turn := Basis(l.axis as Vector3, ang)
			var fr: Transform3D = l.from
			rb.transform = Transform3D(turn * fr.basis, l.pivot + turn * (fr.origin - l.pivot))
		elif l.pins.is_empty():
			rb.freeze = false
			rb.angular_velocity = (l.axis as Vector3) * 0.45
			rb.linear_velocity = rb.angular_velocity.cross(rb.position - l.pivot)
			for s: float in [-0.12, 0.12]: # das letzte Holz wirkt wie ein Scharnier
				var pin := PinJoint3D.new()
				add_child(pin)
				pin.position = l.pivot + (l.axis as Vector3) * s
				pin.node_a = pin.get_path_to(p.obj.part.node)
				pin.node_b = pin.get_path_to(rb)
				l.pins.append(pin)
			if noise_cb.is_valid():
				noise_cb.call("bruch", 0.0, 1.0)
		else:
			var tilt := (rb.transform.basis * (l.from as Transform3D).basis.inverse()).y.y
			if tilt < 0.45 or l.t > LEAN + 6.0:
				_unpin(p)
			elif tilt > 0.8: # auch schief gewachsene Baeume fallen zur Kerbe
				var w := rb.angular_velocity.dot(l.axis)
				rb.angular_velocity += (l.axis as Vector3) * maxf(0.0, 0.45 + (1.0 - tilt) * 2.5 - w)

func _unpin(p: Part) -> void:
	for j: Node in p.lean.get("pins", []):
		j.queue_free()
	p.lean = {}

## Flache Spaene, die aus der Kerbe fliegen
func _chips(at: Vector3, away: Vector3, col: Color, n: int) -> void:
	for k in n:
		if _cubes.size() >= MAX_CUBES:
			_cubes.pop_front()
		var c := col * randf_range(0.85, 1.25)
		c.a = 1.0
		_cubes.append({"p": at, "v": away * randf_range(0.8, 2.8) + Vector3(randf_range(-1, 1), randf_range(0.6, 2.4), randf_range(-1, 1)), "r": Vector3(randf(), randf(), randf()) * TAU, "w": Vector3(randf_range(-14, 14), randf_range(-14, 14), randf_range(-14, 14)), "s": randf_range(0.045, 0.10), "t": randf_range(9, 16), "c": c, "k": Vector3(1.0, 0.22, randf_range(0.4, 0.8))})

## Schnittflaechen der Kerben und die faserige Bruchstelle
func _notch_mesh(p: Part) -> ArrayMesh:
	var f := p.form
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var all := _notches(p.obj)
	var y0: float = all[0][0]
	var tri := func(a: Vector3, b: Vector3, c: Vector3, want: Vector3, shade: float) -> void:
		var n := (b - a).cross(c - a)
		if n.length_squared() < 1e-12:
			return
		if n.dot(want) > 0:
			var s := b
			b = c
			c = s
		n = -(b - a).cross(c - a).normalized()
		for q: Vector3 in [a, b, c]:
			var t := _trunk(f, q.y)
			var e := Vector2(q.x - t[0].x, q.z - t[0].z).length() / float(t[1])
			var ring := 0.94 + 0.06 * sin(e * 34.0) # Jahresringe, dunkler Kern, Rinde am Rand
			var col := f.inner * (lerpf(0.80, 1.22, smoothstep(0.15, 0.6, e)) * ring * shade)
			if e > 0.93:
				col = Color(0.27, 0.19, 0.13)
			col.a = 1.0
			vs.append(q)
			ns.append(n)
			cs.append(col)
	var rough := func(q: Vector3, k: float) -> float:
		return (sin(q.x * 57.0 + k) + sin(q.z * 71.0 - k * 2.0) + sin((q.x + q.z) * 113.0)) / 3.0
	# Ein Blatt aus Streifen: base + side*u + dir*v, soweit es im Stamm liegt
	var sheet := func(base: Vector3, side: Vector3, dir: Vector3, back: float, want: Vector3, amp: float, shade: float, skip: Callable) -> void:
		var rows := []
		for i in 25:
			var u := (i / 24.0 - 0.5) * 0.92
			# Ein- und Austritt am Stamm: Kreis schneiden, der Radius haengt leicht von der Hoehe ab
			var ends := [0.0, 0.0]
			var miss := false
			for e in 2:
				for pass_ in 3:
					var t := _trunk(f, base.y + dir.y * float(ends[e]))
					var rel := base + side * u - (t[0] as Vector3)
					rel.y = 0.0
					var h := rel.x * dir.x + rel.z * dir.z
					var disc: float = h * h - rel.length_squared() + pow(float(t[1]) * 0.985, 2)
					if disc < 0.0:
						miss = true
						break
					ends[e] = -h + sqrt(disc) * (-1.0 if e == 0 else 1.0)
			var v0 := maxf(ends[0], 0.0) if back == 0.0 else float(ends[0])
			var v1 := float(ends[1]) if back == 0.0 else minf(ends[1], 0.0)
			if miss or v0 >= v1:
				rows.append([])
				continue
			var r := []
			for k in 9:
				var q := base + side * u + dir * lerpf(v0, v1, k / 8.0)
				var edge := 1.0 if k > 0 and k < 8 else 0.25
				r.append(q + Vector3.UP * rough.call(q, base.x * 9.0) * amp * edge)
			rows.append(r)
		for i in 24:
			if rows[i].is_empty() or rows[i + 1].is_empty():
				continue
			for k in 8:
				var a: Vector3 = rows[i][k]
				var b: Vector3 = rows[i + 1][k]
				var c: Vector3 = rows[i + 1][k + 1]
				var d: Vector3 = rows[i][k + 1]
				if skip.is_valid() and skip.call((a + c) * 0.5):
					continue
				tri.call(a, b, c, want, shade)
				tri.call(a, c, d, want, shade)
	var none := Callable()
	for n: Array in all:
		var a := _apex(f, n)
		var out: Vector3 = a[1]
		var side := Vector3(-out.z, 0, out.x)
		if p.side <= 0.0:
			sheet.call(a[0], side, out + Vector3.DOWN * 0.38, 0.0, Vector3.UP, 0.010, 1.0, none)
		if p.side >= 0.0:
			sheet.call(a[0], side, out + Vector3.UP * 0.80, 0.0, Vector3.DOWN, 0.012, 0.95, none)
	if p.side != 0.0:
		var deep: Array = all.reduce(func(a: Array, b: Array) -> Array: return a if a[2] >= b[2] else b)
		var a := _apex(f, deep)
		var out: Vector3 = a[1]
		var side := Vector3(-out.z, 0, out.x)
		var others := all.filter(func(n: Array) -> bool: return n != deep).map(func(n: Array) -> Array: return _apex(f, n))
		var skip := func(q: Vector3) -> bool:
			return others.any(func(o: Array) -> bool: return (q - o[0]).dot(o[1]) > 0.0)
		sheet.call(a[0], side, out, -0.9, Vector3.UP * -p.side, 0.030, 1.08, skip)
		var rng := RandomNumberGenerator.new()
		rng.seed = p.obj.id
		for k in 16: # lange Fasern
			var q: Vector3 = a[0] + side * rng.randf_range(-0.17, 0.17) - out * rng.randf_range(0.01, 0.14)
			var t := _trunk(f, y0)
			if Vector2(q.x - t[0].x, q.z - t[0].z).length() > float(t[1]) * 0.9 or skip.call(q):
				continue
			var tip := q + Vector3(rng.randf_range(-0.02, 0.02), -p.side * rng.randf_range(0.04, 0.17), rng.randf_range(-0.02, 0.02))
			for w in 3:
				var g0 := TAU * w / 3
				var g1 := TAU * (w + 1) / 3
				var e0 := Vector3(cos(g0), 0, sin(g0)) * 0.014
				var e1 := Vector3(cos(g1), 0, sin(g1)) * 0.014
				tri.call(q + e0, q + e1, tip, e0 + e1, 1.15)
	if vs.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = cs
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## Gehoert die Kerbe zu diesem Stueck?
func _at_notch(p: Part, all: Array) -> bool:
	if p.side == 0.0:
		return not p.node is RigidBody3D
	var y0: float = all[0][0]
	for i in p.own:
		if absf(p.form.at(i).y - y0) < p.form.cell * 1.6:
			return true
	return false

## Aus dem Schwarm ein eigenes, zerstoerbares Ding machen
func _wake(o: Dictionary) -> Part:
	if o.part:
		return o.part
	var f: Form = o.form
	var p := Part.new()
	p.form = f
	p.obj = o
	p.own = f.cells.duplicate()
	p.has = f.base.duplicate()
	for i in f.blobs.size():
		p.blobs.append(i)
	p.node = StaticBody3D.new()
	add_child(p.node)
	p.node.position = o.xf.origin
	p.local = Transform3D(o.xf.basis, Vector3.ZERO)
	o.part = p
	if o.col:
		o.col.queue_free()
		o.col = null
	p.node.set_meta("obj", o.id)
	if f.kind == "stein": # ab jetzt haelt die echte Form auf, damit man sich hineingraben kann
		_awake.append(p)
		if o.blocked and o.block > 0:
			o.blocked = false
			_w.unblock(Vector2(o.xf.origin.x, o.xf.origin.z), o.block)
	(o.mm as MultiMesh).set_instance_transform(o.i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), o.xf.origin))
	return p

func _carve(part: Part, at: Vector3, r: float, dir: Vector3, quiet := false) -> void:
	var f := part.form
	var to_world := part.node.global_transform * part.local if part.node.is_inside_tree() else part.node.transform * part.local
	var c := to_world.affine_inverse() * at
	var sc := part.local.basis.get_scale()
	if not part.node is RigidBody3D and not quiet:
		part.obj.hits.append([c.x, c.y, c.z, r])
	var gone := PackedInt32Array()
	var keep := PackedInt32Array()
	for i in part.own:
		var jag := 0.80 + 0.35 * fposmod(sin(i * 12.9898) * 43758.5453, 1.0) # ausgefranster Rand
		if ((f.at(i) - c) * sc).length() < r * jag:
			gone.append(i)
			part.has[i] = 0
		else:
			keep.append(i)
	part.own = keep
	for b: int in part.blobs.duplicate():
		if not part.has[f.blob_cell[b]] or ((c - f.blobs[b][0]) / f.blobs[b][1]).length() < (1.15 if f.kind == "busch" else 0.95):
			part.blobs.erase(b)
			if not quiet:
				_leaves(to_world * (f.blobs[b][0] as Vector3), f)
	if not quiet:
		_burst(f, to_world, gone, -dir * 1.6 + Vector3.UP * 1.2, 26, sc.x)
		_dust(at, f)
		_gain(f, gone.size() * pow(f.cell * sc.x, 3), at - dir * 0.4)
	_split(part, dir, quiet)

func _gain(f: Form, vol: float, at: Vector3) -> void:
	if f.kind == "busch":
		return
	_yield[f.kind] += vol
	var need := 0.035
	if _yield[f.kind] > need:
		_yield[f.kind] = fmod(_yield[f.kind], need)
		if drop_cb.is_valid():
			drop_cb.call("ast" if f.kind == "holz" else "stein", at)

## Zusammenhang pruefen: Was nicht mehr am Boden haengt, loest sich
func _split(part: Part, dir: Vector3, quiet: bool) -> void:
	var f := part.form
	var left := part.has.duplicate()
	var groups: Array[PackedInt32Array] = []
	var fixed := PackedInt32Array()
	var rigid := part.node is RigidBody3D
	if not rigid:
		var seeds := PackedInt32Array()
		var foot := _foot(part.obj)
		for i in part.own:
			if f.at(i).y < foot:
				seeds.append(i)
		fixed = _flood(f, left, seeds)
	for i in part.own:
		if left[i]:
			groups.append(_flood(f, left, PackedInt32Array([i])))
	if rigid and groups.size() == 1 and groups[0].size() >= SMALL:
		_build(part)
		return
	var xf := part.node.global_transform * part.local
	var lv := Vector3.ZERO
	var av := Vector3.ZERO
	if rigid:
		lv = part.node.linear_velocity
		av = part.node.angular_velocity
		pieces.erase(part)
		_unpin(part)
		part.node.queue_free()
	else:
		part.own = fixed
		part.has.fill(0)
		for i in fixed:
			part.has[i] = 1
	var bl := part.blobs.duplicate()
	if not quiet:
		for g in groups:
			if g.size() < SMALL:
				_burst(f, xf, g, lv + Vector3.UP * 0.5, 9, xf.basis.get_scale().x)
			else:
				_spawn(part, g, xf, lv, av, dir)
	if not rigid:
		part.blobs.assign(bl.filter(func(b: int) -> bool: return part.has[f.blob_cell[b]] == 1))
		_build(part)
		if f.kind != "stein" and part.obj.blocked and part.obj.block > 0 and part.own.size() < f.cells.size() * 0.04:
			part.obj.blocked = false
			_w.unblock(Vector2(part.obj.xf.origin.x, part.obj.xf.origin.z), part.obj.block)

func _foot(o: Dictionary) -> float:
	var f: Form = o.form
	var low := f.o.y + f.cell * 2.0
	if f.kind != "stein":
		return maxf(0.06, low + f.cell * 1.5)
	# Felsen: alles unter der Bodenhoehe haelt, Dachsteine liegen auf ihrem unteren Viertel
	var g: float = ((o.xf as Transform3D).affine_inverse() * _w.ground(o.xf.origin)).y
	return maxf(g + 0.05, low + (f.n.y - 4) * f.cell * 0.25)

func _flood(f: Form, left: PackedByteArray, seeds: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in seeds:
		if left[i]:
			left[i] = 0
			out.append(i)
	var k := 0
	while k < out.size():
		var i := out[k]
		k += 1
		for s in f.steps:
			if left[i + s]:
				left[i + s] = 0
				out.append(i + s)
	# PackedByteArray wird als Referenz uebergeben: left ist beim Aufrufer mit geaendert
	return out

func _spawn(from: Part, g: PackedInt32Array, xf: Transform3D, lv: Vector3, av: Vector3, dir: Vector3, gentle := false) -> Part:
	var f := from.form
	var p := Part.new()
	p.form = f
	p.obj = from.obj
	p.own = g
	p.cracks = from.cracks
	p.side = from.side
	p.smooth = from.smooth
	p.has.resize(f.base.size())
	var com := Vector3.ZERO
	for i in g:
		p.has[i] = 1
		com += f.at(i)
	com = xf * (com / g.size())
	for b: int in from.blobs:
		if p.has[f.blob_cell[b]]:
			p.blobs.append(b)
	var rb := RigidBody3D.new()
	rb.collision_layer = 1
	rb.collision_mask = 3
	rb.contact_monitor = true
	rb.max_contacts_reported = 3
	rb.angular_damp = 0.35
	rb.linear_damp = 0.05
	var pm := PhysicsMaterial.new()
	pm.friction = 0.9
	pm.bounce = 0.05
	rb.physics_material_override = pm
	rb.mass = clampf(g.size() * pow(f.cell, 3) * absf(xf.basis.determinant()) * (2400.0 if f.kind == "stein" else 650.0), 0.3, 6000.0)
	if rb.mass > 40.0:
		rb.collision_mask = 1 # ein Mensch haelt keinen Stamm auf, siehe _crush und push
	p.node = rb
	p.local = Transform3D(xf.basis, xf.origin - com)
	add_child(rb)
	rb.global_position = com
	_build(p)
	pieces.append(p)
	rb.linear_velocity = lv
	rb.angular_velocity = av
	if not gentle and not from.node is RigidBody3D: # kippt vom Schlagenden weg
		var flat := Vector3(dir.x, 0, dir.z).normalized()
		rb.linear_velocity += flat * 0.5
		rb.angular_velocity += Vector3.UP.cross(flat) * (0.55 if g.size() > 200 else 1.6)
		if g.size() > 200 and noise_cb.is_valid():
			noise_cb.call("bruch", 0.0, 0.9)
	rb.body_entered.connect(_impact.bind(p))
	_solids_near(com, 11.0)
	while pieces.size() > MAX_PIECES:
		var old: Part = pieces.pop_front()
		_unpin(old)
		old.node.queue_free()
	return p

## Harte Landung: grosse Stuecke brechen weiter, Getroffenes nimmt Schaden
func _impact(other: Node, p: Part) -> void:
	if p.speed < 3.0 or not pieces.has(p):
		return
	var hard := p.speed
	p.speed = 0.0
	var big := p.own.size() > 160
	shake = maxf(shake, clampf(hard * p.own.size() / 9000.0, 0.0, 1.2))
	if noise_cb.is_valid():
		var loud := clampf(-16.0 + hard * 2.0 + p.own.size() * 0.004, -16.0, 3.0)
		if big:
			noise_cb.call("aufprall", loud, 1.0)
			if p.blobs:
				noise_cb.call("laub", loud + 2.0, 0.8)
		else:
			noise_cb.call("holz%d" % (randi() % 3) if p.form.kind == "holz" else "stein", loud - 4.0, 0.75)
	_todo.append(func() -> void:
		if not pieces.has(p):
			return
		var xf := p.node.global_transform * p.local
		if other is StaticBody3D and is_instance_valid(other) and other.has_meta("obj") and big and int(other.get_meta("obj")) != int(p.obj.id):
			var o: Dictionary = objects[other.get_meta("obj")]
			var best := p.own[0]
			var bd := INF
			var mid: Vector3 = o.xf.origin + Vector3(0, 0.8, 0)
			for k in range(0, p.own.size(), 5):
				var d := (xf * p.form.at(p.own[k])).distance_squared_to(mid)
				if d < bd:
					bd = d
					best = p.own[k]
			_carve(_wake(o), xf * p.form.at(best), 0.32, p.node.linear_velocity.normalized())
		for b: int in p.blobs.duplicate():
			if randf() < 0.18:
				p.blobs.erase(b)
				_leaves(xf * (p.form.blobs[b][0] as Vector3), p.form)
		if big and p.cracks < 3:
			p.cracks += 1
			_dust(p.node.global_position, p.form)
			_carve(p, xf * p.form.at(p.own[randi() % p.own.size()]), 0.24 * clampf(p.local.basis.get_scale().x, 0.8, 2.0), Vector3.DOWN)
		else:
			_build(p))

# ---------------------------------------------------------------- Sichtbares und Formen fuer die Physik
func _build(p: Part) -> void:
	for c in p.node.get_children():
		p.node.remove_child(c)
		c.queue_free()
	if p.own.is_empty():
		return
	var f := p.form
	# Maske: eigene Wuerfel und ihre Randzellen
	var mask := PackedByteArray()
	mask.resize(f.base.size())
	for i in p.own:
		mask[i] = 255
	for k in range(0, f.shell.size(), 2):
		if p.has[f.shell[k + 1]] or (p.smooth and p.smooth[f.shell[k + 1]]):
			mask[f.shell[k]] = 255
	if p.smooth:
		for i in f.cells:
			if p.smooth[i]:
				mask[i] = 255
	var img: Array[Image] = []
	var sl := f.n.x * f.n.y
	for z in f.n.z:
		img.append(Image.create_from_data(f.n.x, f.n.y, false, Image.FORMAT_R8, mask.slice(z * sl, (z + 1) * sl)))
	var tex := ImageTexture3D.new()
	tex.create(Image.FORMAT_R8, f.n.x, f.n.y, f.n.z, false, img)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/broken.gdshader")
	m.set_shader_parameter("mask", tex)
	_w.oberflaeche(m, 2 if f.kind == "stein" else 1)
	m.set_shader_parameter("origin", f.o)
	m.set_shader_parameter("size", Vector3(f.n) * f.cell)
	var all := _notches(p.obj) if f.kind == "holz" else []
	if all and _at_notch(p, all):
		var tips := PackedVector3Array()
		var outs := PackedVector3Array()
		for n: Array in all:
			var a := _apex(f, n)
			tips.append(a[0])
			outs.append(a[1])
		tips.resize(3)
		outs.resize(3)
		m.set_shader_parameter("kerben", all.size())
		m.set_shader_parameter("spitze", tips)
		m.set_shader_parameter("hinaus", outs)
		m.set_shader_parameter("bruch", all[0][0])
		m.set_shader_parameter("seite", p.side)
		var wood := _notch_mesh(p)
		if wood:
			_show(p, wood, _w.holz)
	_show(p, f.mesh, m)
	var cut := _cut_mesh(p)
	if cut:
		_show(p, cut, _w.fels if f.kind == "stein" else _w.holz)
	for b: int in p.blobs:
		_show(p, f.blob_mesh[b], null)
	_shapes(p)

func _show(p: Part, mesh: Mesh, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = p.local
	p.node.add_child(mi)

## Nur Bruchflaechen: Seiten, hinter denen frueher noch ein Wuerfel sass, und der Rand des Lochs,
## wo mit dem Wuerfel auch die alte Oberflaeche verschwunden ist
func _cut_mesh(p: Part) -> ArrayMesh:
	var f := p.form
	var has := p.has
	var base := f.base
	var st := f.steps
	var free := PackedInt32Array()   # Paare: Wuerfel, freie Seite
	var near := PackedByteArray()    # Zellen rund um eine Bruchstelle
	near.resize(base.size())
	var seen := PackedByteArray()
	seen.resize(base.size())
	for i in p.own:
		for k in 6:
			var j := i + st[k]
			if has[j] or (p.smooth and p.smooth[j]):
				continue
			free.append(i)
			free.append(k)
			if base[j] and not seen[j]:
				seen[j] = 1
				for dz in [-st[4], 0, st[4]]:
					for dy in [-st[2], 0, st[2]]:
						var q: int = j + dy + dz
						near[q - 1] = 1
						near[q] = 1
						near[q + 1] = 1
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var h := f.cell * 0.5
	for e in range(0, free.size(), 2):
		var i := free[e]
		if not near[i] and not base[i + st[free[e + 1]]]:
			continue
		var d := Vector3(DIRS[free[e + 1]])
		var u := Vector3(d.y, d.z, d.x) * h
		var v := d.cross(u)
		var c := f.at(i) + d * h
		var col := f.inner * (0.78 + 0.34 * fposmod(sin(i * 78.233) * 43758.5453, 1.0))
		col.a = 1.0
		for q: Vector3 in [c - u - v, c + u + v, c + u - v, c - u - v, c - u + v, c + u + v]:
			vs.append(q)
			ns.append(d)
			cs.append(col)
	if vs.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = cs
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func _shapes(p: Part) -> void:
	var f := p.form
	var mid := Vector3.ZERO
	for i in p.own:
		mid += f.at(i)
	mid /= p.own.size()
	var oct := {}
	for i in p.own:
		var q := f.at(i) - mid
		var k := int(q.x > 0) + 2 * int(q.y > 0) + 4 * int(q.z > 0)
		if not oct.has(k):
			oct[k] = PackedInt32Array()
		oct[k].append(i)
	var e := Vector3.ONE * f.cell * 0.5
	p.reach = 0.0
	for k: int in oct:
		var g: PackedInt32Array = oct[k]
		var pts := PackedVector3Array()
		var at := PackedVector3Array()
		for i in g:
			at.append(f.at(i))
		var ext := {}
		for a: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD, Vector3(1, 1, 1), Vector3(-1, 1, -1), Vector3(1, -1, -1), Vector3(-1, -1, 1)]:
			var best := at[0]
			var bv := -INF
			for q in at:
				var s := q.dot(a)
				if s > bv:
					bv = s
					best = q
			ext[best] = true
		for i: Vector3 in ext:
			for c in 8:
				pts.append(p.local * (i + e * Vector3(1 if c & 1 else -1, 1 if c & 2 else -1, 1 if c & 4 else -1)))
		for q in pts:
			p.reach = maxf(p.reach, q.length())
		var sh := ConvexPolygonShape3D.new()
		sh.points = pts
		var cs := CollisionShape3D.new()
		cs.shape = sh
		p.node.add_child(cs)

## Unberuehrte Dinge bekommen erst dann eine Physikform, wenn in ihrer Naehe etwas faellt
func _solids_near(at: Vector3, r: float) -> void:
	for o: Dictionary in _near(at, r):
		if o.part or o.col or o.form.kind == "busch":
			continue
		var b := StaticBody3D.new()
		b.set_meta("obj", o.id)
		var tmp := Part.new()
		tmp.form = o.form
		tmp.own = o.form.cells
		tmp.node = b
		tmp.local = Transform3D(o.xf.basis, Vector3.ZERO)
		b.position = o.xf.origin
		_shapes(tmp)
		add_child(b)
		o.col = b

# ---------------------------------------------------------------- Splitter, Staub, Blaetter
func _burst(f: Form, xf: Transform3D, g: PackedInt32Array, v: Vector3, most: int, sc: float) -> void:
	if g.is_empty():
		return
	for k in mini(g.size(), most):
		if _cubes.size() >= MAX_CUBES:
			_cubes.pop_front()
		var i := g[randi() % g.size()]
		var col := f.inner * randf_range(0.7, 1.1)
		col.a = 1.0
		_cubes.append({"p": xf * f.at(i), "v": v + Vector3(randf_range(-1.4, 1.4), randf_range(-0.2, 1.8), randf_range(-1.4, 1.4)), "r": Vector3(randf(), randf(), randf()) * TAU, "w": Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)), "s": minf(f.cell * sc, 0.16) * randf_range(0.45, 0.95), "t": randf_range(7, 13), "c": col})

func _puff(at: Vector3, n: int, size: float, life: float, col: Color, tex: Texture2D, grav: float, box: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = n
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = box
	p.direction = Vector3.UP
	p.spread = 80
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.5
	p.damping_min = 0.8
	p.damping_max = 1.2
	p.gravity = Vector3(0.2, grav, 0.1)
	p.angle_max = 360
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	p.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.albedo_texture = tex
	m.albedo_color = col
	m.roughness = 1.0
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)

func _dust(at: Vector3, f: Form) -> void:
	_puff(at, 9, 0.55, 1.1, Color(f.inner.r, f.inner.g, f.inner.b, 0.30), preload("res://assets/textures/weich.png"), -0.1, 0.12)

func _leaves(at: Vector3, f: Form) -> void:
	_puff(at, 26 if f.kind == "holz" else 14, 0.17, 3.2, Color(0.42, 0.46, 0.17), preload("res://assets/textures/laub.png"), -1.7, 0.9 if f.kind == "holz" else 0.35)

func _physics_process(dt: float) -> void:
	_lean(dt)
	for p in pieces: # Tempo vor dem Aufprall merken; Drehung zaehlt mit
		var rb: RigidBody3D = p.node
		p.speed = rb.linear_velocity.length() + rb.angular_velocity.length() * 1.2
	_crush()
	var jobs := _todo
	_todo = []
	for j in jobs:
		j.call()

func tick(dt: float, player: Vector3) -> void:
	_player.position = player
	shake = move_toward(shake, 0.0, dt * 2.2)
	for t: Array in _tremble.duplicate(): # der Stamm federt nach
		t[1] += dt
		if not is_instance_valid(t[0].node) or t[0].side != 0.0 or t[1] > 0.7:
			_tremble.erase(t)
			if is_instance_valid(t[0].node) and t[0].node is StaticBody3D:
				t[0].node.rotation = Vector3.ZERO
		else:
			t[0].node.basis = Basis(t[2] as Vector3, sin(t[1] * 34.0) * exp(-t[1] * 7.0) * 0.011)
	var i := _cubes.size() - 1
	while i >= 0:
		var c := _cubes[i]
		c.t -= dt
		if c.t <= 0:
			_cubes.remove_at(i)
		elif c.v != Vector3.ZERO:
			c.v.y -= 9.8 * dt
			c.p += c.v * dt
			c.r += c.w * dt
			var h: float = _w.height(c.p.x, c.p.z) + c.s * 0.4
			if c.p.y < h:
				c.p.y = h
				c.v = Vector3(c.v.x * 0.5, -c.v.y * 0.28, c.v.z * 0.5)
				c.w *= 0.4
				if c.v.length() < 0.35:
					c.v = Vector3.ZERO
		i -= 1
	_cube_mm.visible_instance_count = _cubes.size()
	for k in _cubes.size():
		var c := _cubes[k]
		_cube_mm.set_instance_transform(k, Transform3D(Basis.from_euler(c.r).scaled_local(c.get("k", Vector3.ONE) * c.s * clampf(c.t, 0.01, 1.0)), c.p))
		_cube_mm.set_instance_color(k, c.c)

# ---------------------------------------------------------------- Neues Leben, Speichern
func reset() -> void:
	for p in pieces:
		_unpin(p)
		p.node.queue_free()
	pieces.clear()
	_tremble.clear()
	_awake.clear()
	_safe.clear()
	_todo.clear()
	_cubes.clear()
	_yield = {"holz": 0.0, "stein": 0.0}
	shake = 0.0
	for o in objects:
		if o.part:
			o.part.node.queue_free()
			o.part = null
			o.mm.set_instance_transform(o.i, o.xf)
			if not o.blocked:
				o.blocked = true
				_w.block(Vector2(o.xf.origin.x, o.xf.origin.z), o.block)
		o.hits = []

func dump() -> Dictionary:
	var d := {}
	for o in objects:
		if not o.hits.is_empty():
			d[str(o.id)] = o.hits
	return d

func restore(d: Dictionary) -> void:
	for id: String in d:
		if int(id) < 0 or int(id) >= objects.size():
			continue
		var o := objects[int(id)]
		o.hits = d[id]
		var p := _wake(o)
		if o.form.kind == "holz" and not _notches(o).is_empty():
			if [1] in o.hits or [1.0] in o.hits:
				_fell(p, true)
			else:
				_build(p)
		for h: Array in (d[id] as Array).duplicate():
			if h.size() != 4:
				continue
			_carve(p, p.node.transform * p.local * Vector3(h[0], h[1], h[2]), h[3], Vector3.DOWN, true)
