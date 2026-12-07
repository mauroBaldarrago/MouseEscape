class_name WaterStream
extends Node2D
## Tubería rota pegada a la pared. El agua corre alejándose de la pared y arrastra al ratón.
## El nodo se coloca en el punto de fuga y se rota para que +x sea la dirección de la corriente.

var flow_len := 420.0
var flow_wid := 100.0
var _t := 0.0

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var hw := flow_wid * 0.5
	var n := 22
	# --- charco: bordes ondulados
	var pts := PackedVector2Array()
	for i in n + 1:
		var x := flow_len * float(i) / float(n)
		pts.append(Vector2(x, -hw + sin(x * 0.045 - _t * 2.2) * 4.0))
	for i in range(n, -1, -1):
		var x2 := flow_len * float(i) / float(n)
		pts.append(Vector2(x2, hw + sin(x2 * 0.05 - _t * 2.0 + 1.7) * 4.0))
	draw_colored_polygon(pts, Color(0.32, 0.62, 0.95, 0.55))
	draw_polyline(pts, Color(0.75, 0.9, 1.0, 0.75), 3.0, true)
	# franja central más clara
	draw_rect(Rect2(0.0, -hw * 0.45, flow_len, hw * 0.9), Color(0.6, 0.82, 1.0, 0.22))
	# --- flechas que avanzan: indican hacia dónde corre el agua
	var spacing := 64.0
	var shift := fmod(_t * 110.0, spacing)
	var k := 0
	while float(k) * spacing + shift < flow_len - 10.0:
		var cx := float(k) * spacing + shift
		var a := clampf(minf(cx / 60.0, (flow_len - cx) / 80.0), 0.0, 1.0) * 0.75
		for ly in [-flow_wid * 0.28, 0.0, flow_wid * 0.28]:
			var c := Vector2(cx, ly)
			draw_polyline(PackedVector2Array([c + Vector2(-9, -9), c, c + Vector2(-9, 9)]), Color(1, 1, 1, a), 3.0, true)
		k += 1
	# --- tubería en la pared (x < 0 es pared)
	var pipe := Color(0.55, 0.58, 0.62)
	var dark := Color(0.3, 0.32, 0.36)
	draw_rect(Rect2(-32.0, -hw - 34.0, 18.0, flow_wid + 68.0), pipe)
	draw_rect(Rect2(-32.0, -hw - 34.0, 18.0, flow_wid + 68.0), dark, false, 2.0)
	for fy in [-hw - 34.0, hw + 26.0]:
		draw_rect(Rect2(-36.0, fy, 26.0, 8.0), dark)
	# grieta y chorro
	draw_rect(Rect2(-32.0, -9.0, 18.0, 18.0), Color(0.08, 0.1, 0.14))
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -9), Vector2(-14, 9), Vector2(34, 26), Vector2(34, -26)]), Color(0.7, 0.88, 1.0, 0.8))
	for i in 5:
		var ph := fmod(_t * 1.6 + float(i) * 0.2, 1.0)
		var dy := sin(float(i) * 2.3) * 22.0 * ph
		draw_circle(Vector2(-10.0 + ph * 60.0, dy), 3.0 * (1.0 - ph) + 1.0, Color(1, 1, 1, 0.9 * (1.0 - ph)))
