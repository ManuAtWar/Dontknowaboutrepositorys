class_name Layer extends Node2D
## Zeichenebene, die an eine Funktion der Besitzer-Szene abgibt.
var f: Callable
func _init(fn: Callable, glow := false) -> void:
	f = fn
	if glow: material = CanvasItemMaterial.new(); material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
func _draw() -> void: f.call(self)
