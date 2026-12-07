class_name RoomLayout
extends RefCounted
## Resultado de generar un cuarto: todo lo que depende de la semilla.

## Muebles bajo los que el ratón puede pasar (el gato no).
const UNDER := ["table", "desk", "bed", "dining"]

var seed_value := 0
var obstacles: Array = []        # [{r: Rect2, k: String}]
var rug := Rect2()
var dirt: Array[Rect2] = []      # charcos de suciedad: frenan
var leaks: Array = []            # tuberias rotas: [{r: Rect2, dir: Vector2, o: Vector2, len: float, wid: float}]
var holes: Array[Vector2] = []   # pareja i = holes[2i] <-> holes[2i+1]
var home := Vector2.ZERO
var start := Vector2.ZERO
var cat_spawn := Vector2.ZERO
var window_x := 1000.0
var cheese_pos: Array[Vector2] = []
var cheese_w: Array[int] = []

## Rectángulos sólidos. Para el ratón (mouse=true) los muebles "pasables" no cuentan.
func rects(mouse: bool = false) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for o in obstacles:
		if mouse and UNDER.has(o["k"]):
			continue
		out.append(o["r"])
	return out

func under_list() -> Array:
	var out: Array = []
	for o in obstacles:
		if UNDER.has(o["k"]):
			out.append(o)
	return out

## Índice (dentro de under_list) del mueble bajo el que está p, o -1.
func under_at(p: Vector2) -> int:
	var u := under_list()
	for i in u.size():
		if (u[i]["r"] as Rect2).grow(-4.0).has_point(p):
			return i
	return -1

## Direccion de la corriente en p (Vector2.ZERO si no hay agua).
func water_flow(p: Vector2) -> Vector2:
	for l in leaks:
		if (l["r"] as Rect2).has_point(p):
			return l["dir"]
	return Vector2.ZERO

func on_water(p: Vector2) -> bool:
	return water_flow(p) != Vector2.ZERO

func on_dirt(p: Vector2) -> bool:
	for r in dirt:
		if r.has_point(p):
			return true
	return false
