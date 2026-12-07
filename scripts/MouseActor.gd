class_name MouseActor
extends Node2D

var carried := 0      # cantidad de quesos
var weight := 0       # peso total cargado
var in_tunnel := false
var hide_t := 0.0
var hide_to := Vector2.ZERO
var hole_cd := 0.0
var inv_t := 0.0
var angle := 0.0
var moving := false
var vel := Vector2.ZERO          # velocidad real (la corriente de agua la modifica)
var in_water := false
var shelter_t := Cfg.SHELTER_TIME
var sheltered := false
var _t := 0.0

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	if in_tunnel:
		return
	if inv_t > 0.0 and int(inv_t * 8.0) % 2 == 0:
		return
	# quesos a cuestas
	for i in mini(carried, 4):
		var back := Vector2.from_angle(angle + PI) * (6.0 + 3.0 * float(i))
		Art.draw_cheese(self, back + Vector2(0, -12.0 - 5.0 * float(i)), 0.55)
	Art.draw_mouse(self, Vector2.ZERO, angle, _t if moving else 0.0)
	# peso cargado sobre la cabeza
	if weight > 0:
		Art.draw_weight_badge(self, Vector2(0, -44), weight, weight >= Cfg.CAP)
	# ondas al nadar en la corriente
	if in_water:
		for i in 2:
			var ph := fmod(_t * 1.4 + float(i) * 0.5, 1.0)
			draw_arc(Vector2.ZERO, 14.0 + ph * 16.0, 0.0, TAU, 20, Color(0.85, 0.95, 1.0, 0.8 * (1.0 - ph)), 2.0, true)
	# aro de refugio
	if sheltered:
		var f := shelter_t / Cfg.SHELTER_TIME
		draw_arc(Vector2.ZERO, 26.0, -PI * 0.5, -PI * 0.5 + TAU * f, 28, Color(0.4, 1.0, 0.6).lerp(Color(1.0, 0.3, 0.25), 1.0 - f), 4.0, true)
