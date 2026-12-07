extends Control

var _t := 0.0
var _title: Label
var _sub: Label

func _ready() -> void:
	theme = Game.theme_main
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title = Game.label("MOUSE ESCAPE", 76, Color(1.0, 0.86, 0.3))
	_title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_title.offset_top = 36
	_title.offset_bottom = 136
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_color_override("font_outline_color", Color(0.3, 0.15, 0.05))
	_title.add_theme_constant_override("outline_size", 12)
	add_child(_title)
	_sub = Game.label("Recoge los quesos. Escapa del gato. Supera al algoritmo.", 22, Color(1, 1, 1, 0.9))
	_sub.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_sub.offset_top = 135
	_sub.offset_bottom = 175
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_sub)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -150
	box.offset_right = 150
	box.offset_top = -90
	box.offset_bottom = 170
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	var btns: Array[Button] = [
		Game.button("Jugar", func(): Game.go_to("res://scenes/LevelSelect.tscn"), Vector2(300, 60)),
		Game.button("Cómo jugar", func(): Game.go_to("res://scenes/HowTo.tscn"), Vector2(300, 60)),
		Game.button("Laboratorio ADA", func(): Game.go_to("res://scenes/Lab.tscn"), Vector2(300, 60)),
		Game.button("Salir", func(): get_tree().quit(), Vector2(300, 60)),
	]
	for i in btns.size():
		box.add_child(btns[i])
		Game.pop_in(btns[i], 0.25 + 0.12 * float(i), 0.5)
	_sub.modulate.a = 0.0
	create_tween().tween_property(_sub, "modulate:a", 1.0, 0.8).set_delay(0.2)

func _process(delta: float) -> void:
	_t += delta
	# el título "respira" y se balancea
	_title.pivot_offset = _title.size * 0.5
	_title.scale = Vector2.ONE * (1.0 + 0.03 * sin(_t * 2.2))
	_title.rotation = sin(_t * 1.3) * 0.018
	queue_redraw()

func _draw() -> void:
	Art.draw_floor(self, Rect2(Vector2.ZERO, size))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.06, 0.12, 0.55))
	var c := size * 0.5
	var rx := size.x * 0.40
	var ry := size.y * 0.34
	for a in [0.4, 1.9, 3.3, 4.7]:
		var bob := sin(_t * 2.0 + a * 3.0) * 8.0
		Art.draw_cheese(self, c + Vector2(cos(a) * rx, sin(a) * ry + bob), 1.3 + 0.08 * sin(_t * 3.0 + a), a * 0.5 + sin(_t * 1.5 + a) * 0.25)
	var am := _t * 0.9
	var ac := am - 0.6
	var pm := c + Vector2(cos(am) * rx, sin(am) * ry)
	var pc := c + Vector2(cos(ac) * rx, sin(ac) * ry)
	Art.draw_cat(self, pc, atan2(ry * cos(ac), -rx * sin(ac)), _t, true)
	Art.draw_mouse(self, pm, atan2(ry * cos(am), -rx * sin(am)), _t, 1.6)
