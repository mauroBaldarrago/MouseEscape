class_name UnderFurniture
extends Node2D
## Mueble bajo el que el ratón puede pasar: se dibuja ENCIMA del ratón y se vuelve translúcido cuando estás debajo.

var rc := Rect2()
var kind := "table"
var alpha_target := 0.74
var _a := 0.74

func _ready() -> void:
	z_index = 2

func _process(delta: float) -> void:
	_a = lerpf(_a, alpha_target, 1.0 - exp(-10.0 * delta))
	modulate.a = _a

func _draw() -> void:
	Art.draw_furniture(self, rc, kind)
	# patas
	var legs := Color(0.28, 0.18, 0.1, 0.9)
	for cx in [rc.position.x + 8.0, rc.end.x - 8.0]:
		for cy in [rc.position.y + 8.0, rc.end.y - 8.0]:
			draw_rect(Rect2(cx - 5.0, cy - 5.0, 10.0, 10.0), legs)
	# contorno punteado: "puedes pasar por debajo"
	var col := Color(1, 1, 1, 0.55)
	draw_dashed_line(rc.position, Vector2(rc.end.x, rc.position.y), col, 2.0, 10.0)
	draw_dashed_line(Vector2(rc.end.x, rc.position.y), rc.end, col, 2.0, 10.0)
	draw_dashed_line(rc.end, Vector2(rc.position.x, rc.end.y), col, 2.0, 10.0)
	draw_dashed_line(Vector2(rc.position.x, rc.end.y), rc.position, col, 2.0, 10.0)
