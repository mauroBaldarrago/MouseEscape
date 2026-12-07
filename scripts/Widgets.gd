class_name Widgets
extends RefCounted
## Controles dibujados a mano (estrellas, corazones, minimapa, capa de rutas).

class StarsView extends Control:
	var filled := 0
	var total := 3
	var star_size := 44.0
	var gap := 105.0
	var _sc: Array[float] = [1.0, 1.0, 1.0]

	func _init() -> void:
		custom_minimum_size = Vector2(3 * 110, 100)

	func set_filled(n: int) -> void:
		filled = n
		_sc = [1.0, 1.0, 1.0]
		queue_redraw()

	## Las estrellas ganadas aparecen una a una con un "pop".
	func reveal(n: int) -> void:
		filled = n
		_sc = [0.0, 0.0, 0.0]
		queue_redraw()
		for i in n:
			var tw := create_tween()
			tw.tween_method(_set_sc.bind(i), 0.0, 1.0, 0.5).set_delay(0.35 + 0.4 * float(i)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _set_sc(v: float, i: int) -> void:
		_sc[i] = v
		queue_redraw()

	func _star(c: Vector2, r: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 10:
			var rr := r if i % 2 == 0 else r * 0.45
			var a := -PI * 0.5 + TAU * float(i) / 10.0
			pts.append(c + Vector2(cos(a), sin(a)) * rr)
		return pts

	func _draw() -> void:
		var cx := size.x * 0.5
		for i in total:
			var c := Vector2(cx + float(i - 1) * gap, size.y * 0.5)
			var on := i < filled
			var r := star_size * (maxf(_sc[i], 0.0) if on else 1.0)
			if on and _sc[i] <= 0.01:
				r = star_size
				draw_colored_polygon(_star(c, r), Color(0.25, 0.23, 0.3))
				continue
			draw_colored_polygon(_star(c, r), Color(1.0, 0.82, 0.2) if on else Color(0.25, 0.23, 0.3))
			draw_polyline(_star(c, r) + PackedVector2Array([_star(c, r)[0]]), Color(0.7, 0.5, 0.05) if on else Color(0.4, 0.38, 0.45), 3.0, true)

class LivesView extends Control:
	var lives := 3

	func _init() -> void:
		custom_minimum_size = Vector2(130, 36)

	func set_lives(n: int) -> void:
		lives = n
		queue_redraw()

	func _draw() -> void:
		for i in 3:
			var c := Vector2(20.0 + 40.0 * float(i), 18.0)
			var col := Color(0.95, 0.3, 0.4) if i < lives else Color(0.3, 0.28, 0.35)
			draw_circle(c + Vector2(-6, -3), 8, col)
			draw_circle(c + Vector2(6, -3), 8, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-13.5, 0), c + Vector2(13.5, 0), c + Vector2(0, 14)]), col)

class StarsCap extends Control:
	## Estrellas máximas posibles en esta partida: cada vez que te atrapan pierdes una.
	var cap := 3
	var _anim_i := -1
	var _anim_t := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(130, 30)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_cap(n: int) -> void:
		if n < cap:
			_anim_i = n
			_anim_t = 0.8
		cap = n
		queue_redraw()

	func _process(delta: float) -> void:
		if _anim_t > 0.0:
			_anim_t = maxf(_anim_t - delta, 0.0)
			queue_redraw()

	func _star(c: Vector2, r: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 10:
			var rr := r if i % 2 == 0 else r * 0.45
			var a := -PI * 0.5 + TAU * float(i) / 10.0
			pts.append(c + Vector2(cos(a), sin(a)) * rr)
		return pts

	func _draw() -> void:
		for i in 3:
			var c := Vector2(20.0 + 40.0 * float(i), 15.0)
			if i < cap:
				draw_colored_polygon(_star(c, 13.0), Color(1.0, 0.82, 0.2))
				draw_polyline(_star(c, 13.0) + PackedVector2Array([_star(c, 13.0)[0]]), Color(0.7, 0.5, 0.05), 2.0, true)
			else:
				var r := 13.0
				var col := Color(0.28, 0.26, 0.33)
				if i == _anim_i and _anim_t > 0.0:
					var k := _anim_t / 0.8
					r = 13.0 + 10.0 * k
					col = Color(1.0, 0.3, 0.25, 0.4 + 0.6 * k)
				draw_colored_polygon(_star(c, r), col)

class SegBar extends Control:
	## Mochila: segmentos de capacidad que se llenan con animación.
	var total := Cfg.CAP
	var value := 0.0
	var _shown := 0.0
	var _shake := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(250, 34)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_value(v: float) -> void:
		value = v

	func shake() -> void:
		_shake = 0.5

	func _process(delta: float) -> void:
		var changed := absf(_shown - value) > 0.001 or _shake > 0.0
		_shown = lerpf(_shown, value, 1.0 - exp(-12.0 * delta))
		if absf(_shown - value) < 0.002:
			_shown = value
		_shake = maxf(_shake - delta, 0.0)
		if changed:
			queue_redraw()

	func _draw() -> void:
		var ox := sin(_shake * 50.0) * 5.0 * _shake * 2.0
		var full := value >= float(total)
		var seg_w := (size.x - 62.0) / float(total)
		for i in total:
			var rc := Rect2(ox + float(i) * seg_w + 2.0, 2.0, seg_w - 6.0, size.y - 4.0)
			var bg := StyleBoxFlat.new()
			bg.bg_color = Color(0.2, 0.18, 0.26)
			bg.set_corner_radius_all(7)
			bg.set_border_width_all(2)
			bg.border_color = Color(0.4, 0.37, 0.48)
			draw_style_box(bg, rc)
			var f := clampf(_shown - float(i), 0.0, 1.0)
			if f > 0.0:
				var fc := Color(1.0, 0.82, 0.25) if not full else Color(1.0, 0.5, 0.3)
				var fill := StyleBoxFlat.new()
				fill.bg_color = fc
				fill.set_corner_radius_all(6)
				var fr := Rect2(rc.position + Vector2(2, 2), Vector2((rc.size.x - 4.0) * f, rc.size.y - 4.0))
				draw_style_box(fill, fr)
				draw_rect(Rect2(fr.position + Vector2(3, 2), Vector2(maxf(fr.size.x - 6.0, 0.0), 4)), Color(1, 1, 1, 0.35))
		var txt := "%d/%d" % [int(round(value)), total]
		Art.text(self, Vector2(ox + size.x - 56.0, size.y * 0.5 + 8.0), txt, 22, Color(1.0, 0.55, 0.4) if full else Color.WHITE, 56.0)

class FillBar extends Control:
	## Barra redondeada animada con texto. mode "good": llena = verde; "drain": vacía = rojo.
	var value := 0.0          # 0..1 objetivo
	var text := ""
	var drain := false        # true: poco = peligro (tiempo, refugio)
	var accent := Color(1.0, 0.82, 0.25)
	var _shown := 0.0
	var _t := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(200, 20)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_value(v: float, instant: bool = false) -> void:
		value = clampf(v, 0.0, 1.0)
		if instant:
			_shown = value
		queue_redraw()

	func _process(delta: float) -> void:
		_t += delta
		_shown = lerpf(_shown, value, 1.0 - exp(-10.0 * delta))
		if absf(_shown - value) < 0.002:
			_shown = value
		if drain or absf(_shown - value) > 0.0:
			queue_redraw()

	func _draw() -> void:
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.17, 0.15, 0.22)
		bg.set_corner_radius_all(int(size.y * 0.5))
		bg.set_border_width_all(2)
		bg.border_color = Color(0.38, 0.35, 0.46)
		draw_style_box(bg, Rect2(Vector2.ZERO, size))
		var col := accent
		if drain:
			col = Color(1.0, 0.3, 0.25).lerp(Color(0.4, 0.95, 0.5), clampf(_shown * 1.6, 0.0, 1.0))
			if _shown < 0.3:
				col.a = 0.65 + 0.35 * sin(_t * 14.0)
		var w := (size.x - 6.0) * _shown
		if w > 1.0:
			var fill := StyleBoxFlat.new()
			fill.bg_color = col
			fill.set_corner_radius_all(int((size.y - 6.0) * 0.5))
			draw_style_box(fill, Rect2(3, 3, maxf(w, size.y - 6.0), size.y - 6.0))
			draw_rect(Rect2(10, 5, maxf(w - 14.0, 0.0), 3), Color(1, 1, 1, 0.3))
		if text != "":
			Art.text(self, Vector2(0, size.y * 0.5 + 6.0), text, 15, Color.WHITE, size.x)

class MiniMap extends Control:
	const HOVER_ALPHA := 0.12   # opacidad del minimapa con el cursor encima (1.0 = normal)
	var lv: Node = null
	var _acc := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(250, 150)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if not visible:
			return
		# Si el cursor esta encima del minimapa, se vuelve casi invisible para no tapar el juego
		var hover := get_global_rect().has_point(get_viewport().get_mouse_position())
		modulate.a = lerpf(modulate.a, HOVER_ALPHA if hover else 1.0, 1.0 - exp(-14.0 * delta))
		_acc += delta
		if _acc >= 0.05:   # 20 fps es suficiente
			_acc = 0.0
			queue_redraw()

	func _draw() -> void:
		if lv == null or lv.layout == null:
			return
		var lay: RoomLayout = lv.layout
		var sc := minf(size.x / Cfg.ROOM_SIZE.x, size.y / Cfg.ROOM_SIZE.y)
		var off := (size - Cfg.ROOM_SIZE * sc) * 0.5
		# Fondo casi transparente: deja ver el cuarto que hay debajo
		draw_rect(Rect2(off, Cfg.ROOM_SIZE * sc), Color(0.05, 0.04, 0.07, 0.22))
		if lay.rug.size != Vector2.ZERO:
			draw_rect(Rect2(off + lay.rug.position * sc, lay.rug.size * sc), Color(0.7, 0.4, 0.42, 0.28))
		for dz in lay.dirt:
			draw_rect(Rect2(off + dz.position * sc, dz.size * sc), Color(0.35, 0.22, 0.1, 0.6))
		for lk in lay.leaks:
			var lr: Rect2 = lk["r"]
			draw_rect(Rect2(off + lr.position * sc, lr.size * sc), Color(0.3, 0.6, 1.0, 0.65))
			draw_line(off + lk["o"] * sc, off + (lk["o"] + lk["dir"] * minf(lk["len"], 70.0)) * sc, Color(1, 1, 1, 0.9), 2.0)
		for o in lay.obstacles:
			var r: Rect2 = o["r"]
			var under: bool = RoomLayout.UNDER.has(o["k"])
			draw_rect(Rect2(off + r.position * sc, r.size * sc), Color(0.38, 0.27, 0.2, 0.2 if under else 0.55))
			if o["k"] == "wall":
				draw_rect(Rect2(off + r.position * sc, r.size * sc), Color(0.8, 0.78, 0.74, 0.8))
		for i in lay.holes.size():
			var hc: Color = RoomData.PAIR_COLORS[i >> 1]
			draw_circle(off + lay.holes[i] * sc, 3.5, Color(hc.r, hc.g, hc.b, 0.85))
		draw_rect(Rect2(off + lay.home * sc - Vector2(6, 5), Vector2(12, 10)), Color(0.9, 0.35, 0.3, 0.9))
		for c in lv.cheeses:
			if c.visible:
				draw_circle(off + c.position * sc, 2.5 + float(c.weight), Color(1.0, 0.9, 0.2, 0.95))
		draw_circle(off + lv.cat.position * sc, 5.0, Color(1.0, 0.35, 0.15, 0.95))
		if not lv.mouse.in_tunnel:
			draw_circle(off + lv.mouse.position * sc, 4.0, Color(1, 1, 1, 0.95))
			draw_arc(off + lv.mouse.position * sc, 6.0, 0.0, TAU, 14, Color(0.3, 0.6, 1.0, 0.95), 2.0)
		var vr: Rect2 = lv.view_rect()
		draw_rect(Rect2(off + vr.position * sc, vr.size * sc), Color(1, 1, 1, 0.55), false, 1.2)
		draw_rect(Rect2(off, Cfg.ROOM_SIZE * sc), Color(0.95, 0.72, 0.2, 0.6), false, 1.5)

class RouteLayer extends Node2D:
	var opt_segments: Array = []
	var trail: Array = []          # Array de PackedVector2Array (un tramo entre túneles)
	var cheese_pos: Array[Vector2] = []
	var opt_order: Array[int] = []

	func _draw() -> void:
		var green := Color(0.2, 0.95, 0.45, 0.95)
		var orange := Color(1.0, 0.5, 0.1, 0.95)
		for s in opt_segments:
			var pts: PackedVector2Array = s["pts"]
			if s["tunnel"]:
				draw_dashed_line(pts[0], pts[1], green, 4.0, 10.0)
			elif pts.size() >= 2:
				draw_polyline(pts, green, 6.0, true)
		for i in trail.size():
			var seg: PackedVector2Array = trail[i]
			if seg.size() >= 2:
				draw_polyline(seg, orange, 3.0, true)
			if i > 0 and trail[i - 1].size() > 0 and seg.size() > 0:
				draw_dashed_line(trail[i - 1][trail[i - 1].size() - 1], seg[0], orange, 3.0, 10.0)
		for k in opt_order.size():
			var p := cheese_pos[opt_order[k]]
			draw_circle(p + Vector2(0, -34), 13, Color(0.1, 0.5, 0.25))
			Art.text(self, p + Vector2(-13, -28), str(k + 1), 17, Color.WHITE, 26.0)
