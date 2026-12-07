class_name CheeseItem
extends Node2D

var idx := 0
var weight := 1
var collected := false
var delivered := false
var blocked := false   # true si con tu carga actual no cabe
var _t := 0.0

func _ready() -> void:
	_t = float(idx) * 0.9

func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()

func _draw() -> void:
	var s := 0.95 + 0.3 * float(weight - 1)
	var bob := sin(_t * 3.0) * 3.0
	var wc := Art.weight_color(weight)
	# aro en el suelo (alcance de recogida), del color del peso
	var ring := 0.5 + 0.5 * sin(_t * 2.4)
	draw_arc(Vector2(0, 6), Cfg.CHEESE_R + 2.0 + ring * 3.0, 0.0, TAU, 28, Color(wc.r, wc.g, wc.b, 0.35 if not blocked else 0.15), 3.0, true)
	Art.draw_cheese(self, Vector2(0, bob), s)
	Art.draw_weight_badge(self, Vector2(0, -16.0 * s - 24.0 + bob), weight, blocked, ring * 1.2 if not blocked else 0.0)
	Art.text(self, Vector2(-24, 34 + 4 * weight), "#%d" % (idx + 1), 13, Color(0.25, 0.15, 0.05, 0.8), 48.0)

func set_state(c: bool, d: bool) -> void:
	collected = c
	delivered = d
	visible = not c and not d
