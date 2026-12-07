class_name Hud
extends CanvasLayer
## Interfaz dentro de la partida. Solo emite señales; la lógica vive en Level.

signal start_pressed
signal resume_pressed
signal restart_pressed
signal menu_pressed
signal next_pressed
signal review_pressed
signal back_pressed

var minimap: Widgets.MiniMap
var time_limit := 60.0

var _root: Control
var _top: Control
var _time: Label
var _time_bar: Widgets.FillBar
var _cheese: Label
var _home_bar: Widgets.FillBar
var _load_bar: Widgets.SegBar
var _lives: Widgets.LivesView
var _stars_cap: Widgets.StarsCap
var _prompt_panel: PanelContainer
var _prompt: Label
var _prompt_key_panel: PanelContainer
var _prompt_key: Label
var _prompt_text := ""
var _prompt_tw: Tween
var _shelter_panel: PanelContainer
var _shelter_lbl: Label
var _shelter_bar: Widgets.FillBar
var _shelter_shown := false
var _shelter_tw: Tween
var _toast: Label
var _toast_tw: Tween
var _flash: ColorRect
var _hint: Label
var _brief: PanelContainer
var _chips := {}
var _brief_note: Label
var _brief_legend: Label
var _pause: PanelContainer
var _results: PanelContainer
var _res_title: Label
var _stars: Widgets.StarsView
var _eff_bar: Widgets.FillBar
var _res_grid: GridContainer
var _btn_next: Button
var _review_bar: PanelContainer
var _last_sec := -1

func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = Game.theme_main
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_top()
	_build_bottom()
	_build_flash()
	_build_brief()
	_build_pause()
	_build_results()
	_build_review()
	_top.visible = false
	minimap.visible = false
	_hint.visible = false

# ------------------------------------------------------------------ utilidades
func _panel(parent: Control) -> PanelContainer:
	var p := PanelContainer.new()
	parent.add_child(p)
	return p

func _center(p: Control, w: float, h: float) -> void:
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -w * 0.5
	p.offset_right = w * 0.5
	p.offset_top = -h * 0.5
	p.offset_bottom = h * 0.5
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH

func _spacer() -> Control:
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sp

func _small(text: String, col: Color = Color(0.7, 0.7, 0.82)) -> Label:
	return Game.label(text, 14, col)

## Muestra un panel con rebote (espera un frame para que el pivote quede en el centro).
func _pop(c: Control) -> void:
	c.visible = true
	c.modulate.a = 0.0
	await get_tree().process_frame
	c.pivot_offset = c.size * 0.5
	Game.pop_in(c, 0.0, 0.82)

func _bump(c: Control) -> void:
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(1.18, 1.18), 0.08)
	tw.tween_property(c, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Panel de cristal para el HUD de arriba: se ve el cuarto a traves y no tapa el contenido.
func _glass() -> StyleBoxFlat:
	var s := Game._sb(Color(0.13, 0.11, 0.17, 0.38), Color(0.95, 0.72, 0.2, 0.3), 16, 2, -1, 0)
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

# ------------------------------------------------------------------ barra superior
func _build_top() -> void:
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 12)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(m)
	_top = m
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(hb)

	# TIEMPO
	var tp := PanelContainer.new()
	tp.add_theme_stylebox_override("panel", _glass())
	hb.add_child(tp)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 4)
	tp.add_child(tv)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 10)
	tv.add_child(trow)
	trow.add_child(_small("TIEMPO"))
	_time = Game.label("00:00", 32, Color(1.0, 0.85, 0.3))
	trow.add_child(_time)
	_time_bar = Widgets.FillBar.new()
	_time_bar.drain = true
	_time_bar.custom_minimum_size = Vector2(190, 14)
	tv.add_child(_time_bar)
	hb.add_child(_spacer())

	# CASITA: qué tan llena está de quesos
	var cp := PanelContainer.new()
	cp.add_theme_stylebox_override("panel", _glass())
	hb.add_child(cp)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 4)
	cp.add_child(cv)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 10)
	cv.add_child(crow)
	crow.add_child(_small("CASITA"))
	_cheese = Game.label("0 / 0 quesos", 22, Color(1.0, 0.9, 0.4))
	crow.add_child(_cheese)
	_home_bar = Widgets.FillBar.new()
	_home_bar.custom_minimum_size = Vector2(280, 22)
	_home_bar.text = "peso 0 / 0"
	cv.add_child(_home_bar)
	hb.add_child(_spacer())

	# MOCHILA: capacidad de carga
	var lp := PanelContainer.new()
	lp.add_theme_stylebox_override("panel", _glass())
	hb.add_child(lp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 4)
	lp.add_child(lv)
	var lrow := HBoxContainer.new()
	lrow.add_theme_constant_override("separation", 10)
	lv.add_child(lrow)
	lrow.add_child(_small("MOCHILA"))
	lrow.add_child(_small("capacidad %d" % Cfg.CAP, Color(0.55, 0.55, 0.68)))
	_load_bar = Widgets.SegBar.new()
	lv.add_child(_load_bar)
	hb.add_child(_spacer())

	# VIDAS y ESTRELLAS posibles
	var rp := PanelContainer.new()
	rp.add_theme_stylebox_override("panel", _glass())
	hb.add_child(rp)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 2)
	rp.add_child(rv)
	_lives = Widgets.LivesView.new()
	rv.add_child(_lives)
	_stars_cap = Widgets.StarsCap.new()
	rv.add_child(_stars_cap)

# ------------------------------------------------------------------ parte inferior
func _build_bottom() -> void:
	minimap = Widgets.MiniMap.new()
	minimap.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	minimap.offset_left = -270
	minimap.offset_top = -180
	minimap.offset_right = -20
	minimap.offset_bottom = -20
	_root.add_child(minimap)

	_hint = Game.label("WASD/flechas: mover    E: agujero    +/-: zoom    M: minimapa    Esc: pausa", 15, Color(1, 1, 1, 0.75))
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_hint.offset_left = 18
	_hint.offset_top = -36
	_hint.offset_bottom = -10
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_root.add_child(_hint)

	# indicador de refugio (tiempo que aguantas escondido)
	_shelter_panel = PanelContainer.new()
	_shelter_panel.add_theme_stylebox_override("panel", _glass())
	_shelter_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_shelter_panel.offset_left = 0
	_shelter_panel.offset_right = 0
	_shelter_panel.offset_top = -215
	_shelter_panel.offset_bottom = -215
	_shelter_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_shelter_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_shelter_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shelter_panel.visible = false
	_shelter_panel.modulate.a = 0.0
	_root.add_child(_shelter_panel)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 4)
	_shelter_panel.add_child(sv)
	_shelter_lbl = Game.label("Escondido", 18, Color(0.7, 1.0, 0.8))
	_shelter_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sv.add_child(_shelter_lbl)
	_shelter_bar = Widgets.FillBar.new()
	_shelter_bar.drain = true
	_shelter_bar.custom_minimum_size = Vector2(320, 22)
	_shelter_bar.set_value(1.0, true)
	sv.add_child(_shelter_bar)

	# aviso contextual con tecla
	_prompt_panel = PanelContainer.new()
	_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_panel.offset_left = 0
	_prompt_panel.offset_right = 0
	_prompt_panel.offset_top = -140
	_prompt_panel.offset_bottom = -140
	_prompt_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.visible = false
	_prompt_panel.modulate.a = 0.0
	_root.add_child(_prompt_panel)
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 12)
	_prompt_panel.add_child(ph)
	_prompt_key_panel = PanelContainer.new()
	_prompt_key_panel.add_theme_stylebox_override("panel", Game._sb(Color(0.96, 0.94, 0.88), Color(0.45, 0.4, 0.35), 8, 2, 5, 0))
	ph.add_child(_prompt_key_panel)
	_prompt_key = Game.label("E", 24, Color(0.2, 0.15, 0.1))
	_prompt_key_panel.add_child(_prompt_key)
	_prompt = Game.label("", 22, Color(1, 1, 1))
	_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ph.add_child(_prompt)

	# avisos breves (toast)
	_toast = Game.label("", 34, Color(1, 1, 1))
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.offset_left = 0
	_toast.offset_right = 0
	_toast.offset_top = 120
	_toast.offset_bottom = 120
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.1))
	_toast.add_theme_constant_override("outline_size", 10)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	_root.add_child(_toast)

func _build_flash() -> void:
	_flash = ColorRect.new()
	_flash.color = Color(0.9, 0.1, 0.1, 0.0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)

# ------------------------------------------------------------------ briefing
func _chip(key: String, big: String, caption: String, col: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Game._sb(col.darkened(0.55), col, 14, 2, -1, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var b := Game.label(big, 34, col.lightened(0.35))
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(b)
	var c := _small(caption, Color(0.85, 0.85, 0.92))
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(c)
	p.custom_minimum_size = Vector2(150, 0)
	_chips[key] = b
	return p

func _build_brief() -> void:
	_brief = _panel(_root)
	_center(_brief, 760, 580)
	_brief.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	_brief.add_child(v)
	var t := Game.label("Ruta óptima calculada", 32, Color(1.0, 0.85, 0.3))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var chips := HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("separation", 12)
	v.add_child(chips)
	chips.add_child(_chip("n", "0", "quesos", Color(1.0, 0.82, 0.25)))
	chips.add_child(_chip("w", "0", "peso total", Color(0.95, 0.55, 0.2)))
	chips.add_child(_chip("trips", "0", "viajes mínimos", Color(0.45, 0.8, 1.0)))
	chips.add_child(_chip("limit", "0:00", "tiempo límite", Color(0.6, 1.0, 0.6)))
	_brief_note = Game.label("", 17, Color(0.82, 0.84, 0.92))
	_brief_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_brief_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_brief_note.custom_minimum_size = Vector2(700, 0)
	v.add_child(_brief_note)
	var sep := HSeparator.new()
	v.add_child(sep)
	_brief_legend = Game.label("", 17, Color(0.95, 0.95, 1.0))
	_brief_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_brief_legend.custom_minimum_size = Vector2(700, 0)
	v.add_child(_brief_legend)
	var b := Game.button("¡Empezar!", func(): start_pressed.emit(), Vector2(260, 58))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)

func _build_pause() -> void:
	_pause = _panel(_root)
	_center(_pause, 360, 340)
	_pause.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_pause.add_child(v)
	var t := Game.label("Pausa", 34, Color(1.0, 0.85, 0.3))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(Game.button("Continuar", func(): resume_pressed.emit()))
	v.add_child(Game.button("Reiniciar nivel", func(): restart_pressed.emit()))
	v.add_child(Game.button("Menú principal", func(): menu_pressed.emit()))

# ------------------------------------------------------------------ resultados
func _build_results() -> void:
	_results = _panel(_root)
	_center(_results, 820, 680)
	_results.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_results.add_child(v)
	_res_title = Game.label("", 32, Color(1.0, 0.85, 0.3))
	_res_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_res_title)
	_stars = Widgets.StarsView.new()
	_stars.custom_minimum_size = Vector2(330, 80)
	_stars.star_size = 34.0
	_stars.gap = 90.0
	v.add_child(_stars)
	_eff_bar = Widgets.FillBar.new()
	_eff_bar.custom_minimum_size = Vector2(560, 26)
	_eff_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_eff_bar)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(0, 250)
	v.add_child(sc)
	_res_grid = GridContainer.new()
	_res_grid.columns = 2
	_res_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_res_grid.add_theme_constant_override("h_separation", 24)
	_res_grid.add_theme_constant_override("v_separation", 4)
	sc.add_child(_res_grid)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	row.add_child(Game.button("Ver rutas", func(): review_pressed.emit(), Vector2(170, 48)))
	row.add_child(Game.button("Mismo mapa", func(): restart_pressed.emit(), Vector2(170, 48)))
	_btn_next = Game.button("Nuevo mapa", func(): next_pressed.emit(), Vector2(170, 48))
	row.add_child(_btn_next)
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row2)
	row2.add_child(Game.button("Menú principal", func(): menu_pressed.emit(), Vector2(220, 44)))

func _legend_item(col: Color, text: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var r := ColorRect.new()
	r.color = col
	r.custom_minimum_size = Vector2(30, 6)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(r)
	h.add_child(Game.label(text, 18, col))
	return h

func _build_review() -> void:
	_review_bar = PanelContainer.new()
	_root.add_child(_review_bar)
	# Anclas arriba-centro con offsets (con 'position' la barra quedaba fuera de pantalla y no había cómo salir)
	_review_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_review_bar.offset_left = 0
	_review_bar.offset_right = 0
	_review_bar.offset_top = 14
	_review_bar.offset_bottom = 14
	_review_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_review_bar.visible = false
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	_review_bar.add_child(h)
	h.add_child(_legend_item(Color(0.3, 1.0, 0.5), "Ruta óptima (Held-Karp)"))
	h.add_child(_legend_item(Color(1.0, 0.6, 0.2), "Tu recorrido"))
	h.add_child(Game.button("Volver  [Esc]", func(): back_pressed.emit(), Vector2(150, 40)))

# ------------------------------------------------------------------ API
func show_gameplay(on: bool) -> void:
	if not on:
		hide_overlays()
	_top.visible = on
	minimap.visible = on
	_hint.visible = on
	if on:
		_top.modulate.a = 0.0
		create_tween().tween_property(_top, "modulate:a", 0.9, 0.35)

func set_time(t: float) -> void:
	var s := int(ceil(maxf(t, 0.0)))
	if s != _last_sec:
		_last_sec = s
		_time.text = "%02d:%02d" % [s / 60, s % 60]
		_time.add_theme_color_override("font_color", Color(1, 0.35, 0.3) if t < 10.0 else Color(1.0, 0.85, 0.3))
		if t < 10.0 and t > 0.0:
			_bump(_time)
	_time_bar.set_value(t / maxf(time_limit, 1.0), _last_sec == int(ceil(time_limit)))

func set_cheese(d: int, n: int) -> void:
	_cheese.text = "%d / %d quesos" % [d, n]
	_bump(_cheese)

func set_home(dw: int, tw: int) -> void:
	_home_bar.set_value(float(dw) / float(maxi(tw, 1)))
	_home_bar.text = "peso guardado %d / %d" % [dw, tw]

func set_load(w: int) -> void:
	_load_bar.set_value(float(w))

func shake_load() -> void:
	_load_bar.shake()

func set_lives(n: int) -> void:
	_lives.set_lives(n)

func set_stars_cap(n: int) -> void:
	_stars_cap.set_cap(n)

## Avisos contextuales: key = tecla a mostrar (vacío = sin tecla).
func set_prompt(s: String, key: String = "") -> void:
	if s == _prompt_text and _prompt_key.text == key:
		return
	var was_empty := _prompt_text == ""
	_prompt_text = s
	_prompt_key.text = key
	if _prompt_tw and _prompt_tw.is_valid():
		_prompt_tw.kill()
	if s == "":
		_prompt_tw = create_tween()
		_prompt_tw.tween_property(_prompt_panel, "modulate:a", 0.0, 0.12)
		_prompt_tw.tween_callback(func(): _prompt_panel.visible = false)
	else:
		_prompt.text = s
		_prompt_key_panel.visible = key != ""
		_prompt_panel.visible = true
		_prompt_tw = create_tween()
		_prompt_tw.tween_property(_prompt_panel, "modulate:a", 1.0, 0.12)
		if was_empty:
			_bump(_prompt_panel)

## Barra de refugio: frac 1 = lleno de aguante, 0 = el gato te saca.
func set_shelter(frac: float, active: bool, label: String) -> void:
	_shelter_bar.set_value(frac)
	_shelter_bar.text = "%.1f s" % (frac * Cfg.SHELTER_TIME)
	_shelter_lbl.text = label
	_shelter_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35) if frac < 0.35 else Color(0.7, 1.0, 0.8))
	if active != _shelter_shown:
		_shelter_shown = active
		if _shelter_tw and _shelter_tw.is_valid():
			_shelter_tw.kill()
		_shelter_tw = create_tween()
		if active:
			_shelter_panel.visible = true
			_shelter_tw.tween_property(_shelter_panel, "modulate:a", 1.0, 0.15)
		else:
			_shelter_tw.tween_property(_shelter_panel, "modulate:a", 0.0, 0.25)
			_shelter_tw.tween_callback(func(): _shelter_panel.visible = false)

## Oculta la barra de refugio al instante (túnel, te atrapan, fin de partida).
func hide_shelter() -> void:
	if _shelter_tw and _shelter_tw.is_valid():
		_shelter_tw.kill()
	_shelter_shown = false
	_shelter_panel.visible = false
	_shelter_panel.modulate.a = 0.0

## Limpia todo lo que flota sobre el juego (refugio, aviso con tecla, toast).
func hide_overlays() -> void:
	hide_shelter()
	if _prompt_tw and _prompt_tw.is_valid():
		_prompt_tw.kill()
	_prompt_text = ""
	_prompt_panel.visible = false
	_prompt_panel.modulate.a = 0.0
	if _toast_tw and _toast_tw.is_valid():
		_toast_tw.kill()
	_toast.modulate.a = 0.0

func toast(text: String, col: Color = Color.WHITE) -> void:
	_toast.text = text
	_toast.add_theme_color_override("font_color", col)
	if _toast_tw and _toast_tw.is_valid():
		_toast_tw.kill()
	_toast.pivot_offset = _toast.size * 0.5
	_toast.scale = Vector2(0.6, 0.6)
	_toast.modulate.a = 0.0
	_toast_tw = create_tween()
	_toast_tw.set_parallel(true)
	_toast_tw.tween_property(_toast, "modulate:a", 1.0, 0.12)
	_toast_tw.tween_property(_toast, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_tw.chain().tween_interval(1.4)
	_toast_tw.chain().tween_property(_toast, "modulate:a", 0.0, 0.4)

func flash() -> void:
	_flash.color.a = 0.45
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, 0.5)

## stats: n, w, trips, limit, note, legend
func show_briefing(on: bool, stats: Dictionary = {}) -> void:
	if on:
		(_chips["n"] as Label).text = str(stats.get("n", 0))
		(_chips["w"] as Label).text = str(stats.get("w", 0))
		(_chips["trips"] as Label).text = str(stats.get("trips", 0))
		(_chips["limit"] as Label).text = str(stats.get("limit", ""))
		_brief_note.text = str(stats.get("note", ""))
		_brief_legend.text = str(stats.get("legend", ""))
		_pop(_brief)
	else:
		_brief.visible = false

func show_pause(on: bool) -> void:
	if on:
		_pop(_pause)
	else:
		_pause.visible = false

func show_review(on: bool) -> void:
	hide_overlays()
	_top.visible = not on
	minimap.visible = not on
	_hint.visible = false
	if on:
		_pop(_review_bar)
	else:
		_review_bar.visible = false


func show_results(title: String, stars: int, rows: Array, eff: float, ok: bool) -> void:
	_res_title.text = title
	_res_title.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6) if ok else Color(1.0, 0.45, 0.4))

	_eff_bar.accent = Color(0.5, 0.95, 0.55) if eff >= Cfg.STAR3 else (Color(1.0, 0.82, 0.25) if eff >= Cfg.STAR2 else Color(1.0, 0.5, 0.3))
	_eff_bar.set_value(0.0, true)
	_eff_bar.text = "Eficiencia %d %%   (2★ desde %d %%, 3★ desde %d %%)" % [
		int(round(eff * 100.0)),
		int(Cfg.STAR2 * 100.0),
		int(Cfg.STAR3 * 100.0)
	]

	# Limpiar resultados anteriores
	for c in _res_grid.get_children():
		c.queue_free()

	var k: int = 0

	# Mostrar las filas de resultados
	for r in rows:
		var a: Label = Game.label(r[0], 18, Color(0.75, 0.75, 0.85))
		a.custom_minimum_size = Vector2(250, 0)
		_res_grid.add_child(a)

		var b: Label = Game.label(r[1], 18, Color(1, 1, 1))
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(440, 0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_res_grid.add_child(b)

		# Animación de aparición de las etiquetas
		for lab: Label in [a, b]:
			lab.modulate.a = 0.0

			var tw: Tween = lab.create_tween()
			tw.tween_property(lab, "modulate:a", 1.0, 0.25).set_delay(0.5 + 0.07 * float(k))

		k += 1

	# Mostrar botón siguiente y estrellas
	_btn_next.visible = true
	_stars.reveal(stars)

	# Mostrar ventana de resultados
	await _pop(_results)

	# Animar barra de eficiencia
	var tw2: Tween = create_tween()
	tw2.tween_interval(0.2)
	tw2.tween_callback(func(): _eff_bar.set_value(eff))


func hide_results() -> void:
	_results.visible = false

func show_results_again() -> void:
	_pop(_results)
