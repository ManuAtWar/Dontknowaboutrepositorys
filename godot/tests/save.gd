extends Node
## Prüft, dass auch im Tutorial (Spieluhr steht) gespeichert wird und der Stand wieder lädt.
func _ready() -> void:
	var m = preload("res://scripts/main.gd").new(); add_child(m)
	G.drop_slot(2); G.new_game(2, "bau", "normal"); G.modal = null; G.queue = []; G.S.tut = 1; G.S.res.money = 4711
	for i in 100: m._process(0.05); G.modal = null
	var ok: bool = FileAccess.file_exists(G.slot_path(2)); G.S = {}
	ok = ok and G.load_slot(2) and G.S.tut == 1 and int(G.S.res.money) == 4711
	print("SPEICHERN IM TUTORIAL: ", "ok" if ok else "FEHLER"); get_tree().quit(0 if ok else 1)
