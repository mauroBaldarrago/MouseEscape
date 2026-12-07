extends Control

const ACCENT := [Color(0.45, 0.9, 0.5), Color(1.0, 0.7, 0.25), Color(1.0, 0.4, 0.35)]

func _ready() -> void:
	theme = Game.theme_main
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.09, 0.15)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.offset_left = -520
	v.offset_right = 520
	v.offset_top = -270
	v.offset_bottom = 270
	v.add_theme_constant_override("separation", 26)
	add_child(v)
	var t := Game.label("Elige la dificultad", 48, Color(1.0, 0.86, 0.3))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	v.add_child(row)
	for i in Cfg.LEVELS.size():
		var c := _card(i)
		row.add_child(c)
		Game.pop_in(c, 0.1 + 0.14 * float(i), 0.75)
	var back := Game.button("Volver", func(): Game.go_to("res://scenes/MainMenu.tscn"), Vector2(200, 52))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)

func _chip(text: String, col: Color) -> Label:
	var l := Game.label(text, 16, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func _card(i: int) -> Control:
	var lv: Dictionary = Cfg.LEVELS[i]
	var acc: Color = ACCENT[i]
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Game._sb(Color(0.13, 0.11, 0.17, 0.95), acc, 18, 3, -1, 14))
	p.resized.connect(func(): p.pivot_offset = p.size * 0.5)
	p.mouse_entered.connect(func(): Game._scale_to(p, Vector2(1.05, 1.05), 0.15))
	p.mouse_exited.connect(func(): Game._scale_to(p, Vector2.ONE, 0.15))
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 8)
	p.add_child(c)
	var n := Game.label("Mapa aleatorio", 18, Color(0.75, 0.75, 0.85))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(n)
	var name_l := Game.label(lv["name"], 32, acc)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(name_l)
	var d := Game.label(lv["desc"], 17, Color(0.9, 0.9, 0.95))
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(250, 50)
	c.add_child(d)
	c.add_child(_chip("Muros: %d    Columnas: %d    Fugas: %d    Suciedad: %d" % [lv["walls"], lv["pillars"], lv["leaks"], lv["dirt"]], Color(0.65, 0.85, 1.0)))
	c.add_child(_chip("%d pares de agujeros · %d vidas" % [lv["pairs"], lv["lives"]], Color(0.8, 0.8, 0.9)))
	var sv := Widgets.StarsView.new()
	sv.star_size = 24.0
	sv.gap = 60.0
	sv.custom_minimum_size = Vector2(250, 60)
	sv.set_filled(Game.stars_of(i))
	c.add_child(sv)
	c.add_child(Game.button("Jugar", func():
		Game.current_level = i
		Game.go_to("res://scenes/Level.tscn", true), Vector2(200, 52)))
	return p
