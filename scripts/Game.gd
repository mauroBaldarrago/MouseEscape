extends Node
## Autoload: tema visual, pantalla de carga, cambio de escena y progreso guardado.

const SAVE_PATH := "user://mouse_escape.cfg"
const TIPS := [
	"Los agujeros del mismo color están conectados: úsalos como atajo.",
	"Solo puedes cargar 5 de peso: planifica cuántos viajes a la casita harás.",
	"Cada mapa es distinto: muebles, agujeros y quesos se generan al azar.",
	"Cada unidad de peso que cargas te frena un 5 %.",
	"El gato no puede entrar cerca de un agujero. Son refugios seguros.",
	"La alfombra frena al ratón. Rodéala si el rodeo es corto.",
	"Tu puntuación compara tu tiempo con el recorrido óptimo de ESTE mapa.",
]

var theme_main: Theme
var current_level := 0
var forced_seed := 0    # != 0: repetir el mismo mapa
var best_stars := {}

var _root: Control
var _bar: ProgressBar
var _label: Label
var _tip: Label
var _busy := false
var _tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.set_default_clear_color(Color(0.1, 0.08, 0.12))
	_build_theme()
	_build_loading()
	_load_save()

# ------------------------------------------------------------------ guardado
func _load_save() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) == OK:
		for i in Cfg.LEVELS.size():
			best_stars[i] = int(cf.get_value("stars", str(i), 0))

func stars_of(level: int) -> int:
	return int(best_stars.get(level, 0))

func submit_stars(level: int, stars: int) -> void:
	if stars > stars_of(level):
		best_stars[level] = stars
		var cf := ConfigFile.new()
		for i in Cfg.LEVELS.size():
			cf.set_value("stars", str(i), stars_of(i))
		cf.save(SAVE_PATH)

# ------------------------------------------------------------------ escenas
## Cambia de escena con pantalla de carga. Si manual=true, la escena nueva debe llamar a finish_loading().
func go_to(path: String, manual: bool = false) -> void:
	if _busy:
		return
	_busy = true
	_label.text = "Cargando..."
	_bar.value = 0.0
	_tip.text = TIPS[randi() % TIPS.size()]
	_root.visible = true
	await _fade(1.0, 0.18)
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	if not manual:
		_bar.value = 100.0
		await finish_loading()

func set_progress(p: float, text: String) -> void:
	_bar.value = clampf(p, 0.0, 1.0) * 100.0
	_label.text = text

func finish_loading() -> void:
	_bar.value = 100.0
	await _fade(0.0, 0.25)
	_root.visible = false
	_busy = false

func _fade(to: float, t: float) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_root, "modulate:a", to, t)
	await _tween.finished

func _build_loading() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = theme_main
	_root.visible = false
	_root.modulate.a = 0.0
	layer.add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.08, 0.12)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(560, 0)
	box.offset_left = -280
	box.offset_right = 280
	box.offset_top = -90
	box.offset_bottom = 90
	box.add_theme_constant_override("separation", 14)
	_root.add_child(box)
	var title := label("MOUSE ESCAPE", 44, Color(1.0, 0.85, 0.3))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(0, 22)
	_bar.show_percentage = false
	box.add_child(_bar)
	_label = label("Cargando...", 20, Color(0.9, 0.9, 0.95))
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_label)
	_tip = label("", 17, Color(0.7, 0.75, 0.85))
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_tip)

# ------------------------------------------------------------------ UI helpers
func label(text: String, size: int = 22, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

func button(text: String, cb: Callable, min_size: Vector2 = Vector2(260, 52)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.pressed.connect(cb)
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	b.mouse_entered.connect(func(): _scale_to(b, Vector2(1.07, 1.07), 0.14))
	b.mouse_exited.connect(func(): _scale_to(b, Vector2.ONE, 0.14))
	b.button_down.connect(func(): _scale_to(b, Vector2(0.93, 0.93), 0.07))
	b.button_up.connect(func(): _scale_to(b, Vector2(1.07, 1.07) if b.is_hovered() else Vector2.ONE, 0.12))
	return b

## Anima la escala de cualquier Control (rebote suave).
func _scale_to(c: Control, to: Vector2, t: float) -> void:
	if not is_instance_valid(c) or not c.is_inside_tree():
		return
	if c.has_meta("_tw"):
		var old: Tween = c.get_meta("_tw")
		if old and old.is_valid():
			old.kill()
	var tw := c.create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", to, t)
	c.set_meta("_tw", tw)

## Aparición con rebote (escala + fundido), con retraso opcional.
func pop_in(c: Control, delay: float = 0.0, from: float = 0.7) -> void:
	c.modulate.a = 0.0
	c.scale = Vector2(from, from)
	var tw := c.create_tween()
	tw.set_parallel(true)
	tw.tween_property(c, "modulate:a", 1.0, 0.22).set_delay(delay)
	tw.tween_property(c, "scale", Vector2.ONE, 0.42).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _sb(bg: Color, border: Color = Color(0, 0, 0, 0), r: int = 12, bw: int = 0, bottom: int = -1, shadow: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(r)
	s.set_border_width_all(bw)
	if bottom >= 0:
		s.border_width_bottom = bottom
	s.border_color = border
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	if shadow > 0:
		s.shadow_size = shadow
		s.shadow_color = Color(0, 0, 0, 0.4)
		s.shadow_offset = Vector2(0, 5)
	return s

func _build_theme() -> void:
	theme_main = Theme.new()
	theme_main.default_font_size = 22
	theme_main.set_stylebox("normal", "Button", _sb(Color(0.95, 0.72, 0.2), Color(0.6, 0.4, 0.05), 14, 2, 7, 6))
	theme_main.set_stylebox("hover", "Button", _sb(Color(1.0, 0.84, 0.38), Color(0.7, 0.5, 0.1), 14, 2, 7, 10))
	theme_main.set_stylebox("pressed", "Button", _sb(Color(0.85, 0.6, 0.12), Color(0.6, 0.4, 0.05), 14, 2, 2, 0))
	theme_main.set_stylebox("disabled", "Button", _sb(Color(0.4, 0.4, 0.45), Color(0.3, 0.3, 0.35), 14, 2))
	theme_main.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		theme_main.set_color(c, "Button", Color(0.22, 0.13, 0.04))
	theme_main.set_color("font_disabled_color", "Button", Color(0.75, 0.75, 0.8))
	theme_main.set_stylebox("panel", "PanelContainer", _sb(Color(0.13, 0.11, 0.17, 0.92), Color(0.95, 0.72, 0.2, 0.75), 18, 2, -1, 14))
	theme_main.set_stylebox("background", "ProgressBar", _sb(Color(0.2, 0.18, 0.25), Color(0, 0, 0, 0), 11))
	theme_main.set_stylebox("fill", "ProgressBar", _sb(Color(0.95, 0.72, 0.2), Color(0, 0, 0, 0), 11))
	theme_main.set_color("font_color", "Label", Color(0.95, 0.93, 0.9))
