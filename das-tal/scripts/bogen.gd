class_name Bogen
extends Node3D
## Ein einfacher Bogen aus einem Ast und Sehne. Pfeilrichtung +z, Wurfarme entlang y.

var draw := 0.0        ## 0 entspannt, 1 voll gespannt
var nocked := false    ## Pfeil liegt auf
var _was := -1.0
var _wood: MeshInstance3D
var _string: MeshInstance3D
var _arrow: Node3D
var _twang := 0.0
var _world: World

func setup(w: World) -> void:
	_world = w
	_wood = MeshInstance3D.new()
	_string = MeshInstance3D.new()
	add_child(_wood)
	add_child(_string)
	_arrow = Bauten.tool_("pfeil", w)
	add_child(_arrow)
	_build()

func nock() -> Vector3: ## wo die Finger ziehen
	return Vector3(0, 0, -(0.15 + 0.55 * draw))

func snap() -> void:
	draw = 0.0
	nocked = false
	_twang = 1.0

func _process(dt: float) -> void:
	_twang = maxf(0.0, _twang - dt * 3.0)
	_arrow.visible = nocked
	_arrow.position = nock() + Vector3(0.012, 0.0, 0.0)
	if is_visible_in_tree() and (absf(draw - _was) > 0.004 or _twang > 0.0):
		_build()

func _build() -> void:
	_was = draw
	var tip := Vector3(0, 0.60 - 0.09 * draw, -(0.13 + 0.17 * draw))
	var st := MeshTools.begin()
	for s: float in [1.0, -1.0]:
		var e := tip * Vector3(1, s, 1)
		var pts := []
		for i in 6:
			var u := i / 5.0
			pts.append(Vector3(0.006 * sin(u * 5.0), e.y * u, e.z * pow(u, 1.8)))
		MeshTools.branch(st, pts, [0.0155, 0.0150, 0.0135, 0.0115, 0.0095, 0.0070], Bauten.HOLZ * 1.15, 7, 4)
	for k in 4: # Griff umwickelt
		MeshTools.ball(st, Vector3(0, -0.027 + k * 0.018, 0), Vector3(0.0185, 0.010, 0.0185), Bauten.HALM * 0.8, 8, 4)
	_wood.mesh = MeshTools.done(st, _world.rinde)
	st = MeshTools.begin()
	var mid := Vector3(sin(_twang * 60.0) * 0.012 * _twang, 0, nock().z if draw > 0.0 or nocked else tip.z)
	for s: float in [1.0, -1.0]:
		MeshTools.tube(st, tip * Vector3(1, s, 1), mid, 0.0018, 0.0018, Color(0.80, 0.72, 0.55), 4)
	_string.mesh = MeshTools.done(st, _world.vcol)
