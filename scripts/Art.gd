class_name Art
extends RefCounted
## Dibujo vectorial de personajes y muebles (sin imágenes externas -> nada que importar, nada que pese).

static func ellipse(rx: float, ry: float, n: int = 22) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	return pts

static func fill_ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := ellipse(rx, ry)
	for i in pts.size():
		pts[i] += c
	ci.draw_colored_polygon(pts, col)

static func box(ci: CanvasItem, rc: Rect2, col: Color, rad: int = 10, shadow: bool = true) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(rad)
	sb.set_border_width_all(2)
	sb.border_color = col.darkened(0.35)
	if shadow:
		sb.shadow_size = 9
		sb.shadow_color = Color(0, 0, 0, 0.28)
		sb.shadow_offset = Vector2(4, 6)
	ci.draw_style_box(sb, rc)

static func text(ci: CanvasItem, pos: Vector2, s: String, size: int, col: Color, width: float = -1.0) -> void:
	var f := ThemeDB.fallback_font
	ci.draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_CENTER, width, size, col)

# ---------------------------------------------------------------- personajes

static func draw_mouse(ci: CanvasItem, p: Vector2, ang: float, t: float, s: float = 1.0, alpha: float = 1.0) -> void:
	ci.draw_set_transform(p, ang, Vector2(s, s))
	var gray := Color(0.66, 0.66, 0.72, alpha)
	var pink := Color(1.0, 0.68, 0.74, alpha)
	fill_ellipse(ci, Vector2(-1, 3), 16, 10, Color(0, 0, 0, 0.22 * alpha))
	# cola
	var tail := PackedVector2Array()
	for i in 8:
		var k := float(i) / 7.0
		tail.append(Vector2(-12.0 - 20.0 * k, sin(t * 7.0 + k * 3.0) * 5.0 * k))
	ci.draw_polyline(tail, pink, 2.6, true)
	# cuerpo y cabeza
	fill_ellipse(ci, Vector2(-1, 0), 15, 9.5, gray)
	fill_ellipse(ci, Vector2(0, 0), 10, 6.0, Color(0.85, 0.85, 0.9, alpha))
	fill_ellipse(ci, Vector2(11, 0), 8.5, 6.5, gray)
	# orejas
	for sy in [-1.0, 1.0]:
		ci.draw_circle(Vector2(6, 8.0 * sy), 5.6, gray)
		ci.draw_circle(Vector2(6, 8.0 * sy), 3.3, pink)
	# hocico, ojos, bigotes
	ci.draw_circle(Vector2(19, 0), 2.2, pink)
	for sy in [-1.0, 1.0]:
		ci.draw_circle(Vector2(14.5, 3.2 * sy), 1.5, Color(0.1, 0.1, 0.12, alpha))
		ci.draw_line(Vector2(17, 1.5 * sy), Vector2(23, 5.0 * sy), Color(0.3, 0.3, 0.35, alpha * 0.8), 1.0, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func draw_cat(ci: CanvasItem, p: Vector2, ang: float, t: float, alert: bool, sc: float = 1.0) -> void:
	ci.draw_set_transform(p, ang, Vector2(sc, sc))
	var orange := Color(0.93, 0.58, 0.22)
	var dark := Color(0.72, 0.4, 0.12)
	fill_ellipse(ci, Vector2(-2, 5), 28, 17, Color(0, 0, 0, 0.25))
	# cola
	var tail := PackedVector2Array()
	for i in 10:
		var k := float(i) / 9.0
		tail.append(Vector2(-20.0 - 26.0 * k, sin(t * 3.0 + k * 3.5) * 8.0 * k))
	ci.draw_polyline(tail, orange, 7.0, true)
	# cuerpo
	fill_ellipse(ci, Vector2(-2, 0), 25, 15.5, orange)
	for i in 4:
		var x := -12.0 + 8.0 * float(i)
		ci.draw_line(Vector2(x, -13), Vector2(x + 2, -5), dark, 3.0, true)
		ci.draw_line(Vector2(x, 13), Vector2(x + 2, 5), dark, 3.0, true)
	# patas
	for sy in [-1.0, 1.0]:
		ci.draw_circle(Vector2(12, 14.0 * sy), 5.0, orange.lightened(0.15))
		ci.draw_circle(Vector2(-14, 14.0 * sy), 5.0, orange.lightened(0.15))
	# cabeza y orejas
	ci.draw_circle(Vector2(22, 0), 12.5, orange)
	for sy in [-1.0, 1.0]:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(15, 7.0 * sy), Vector2(20, 17.0 * sy), Vector2(26, 8.0 * sy)]), orange)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(17, 8.5 * sy), Vector2(20, 14.0 * sy), Vector2(23, 9.0 * sy)]), Color(1, 0.7, 0.7))
	# ojos
	var eye := Color(1.0, 0.25, 0.2) if alert else Color(0.75, 0.95, 0.3)
	for sy in [-1.0, 1.0]:
		fill_ellipse(ci, Vector2(27, 5.0 * sy), 3.4, 2.6, eye)
		ci.draw_line(Vector2(27, 3.2 * sy), Vector2(27, 6.8 * sy), Color(0.05, 0.05, 0.05), 1.4, true)
	ci.draw_circle(Vector2(33, 0), 2.0, Color(1, 0.55, 0.6))
	for sy in [-1.0, 1.0]:
		ci.draw_line(Vector2(31, 2.0 * sy), Vector2(39, 6.0 * sy), Color(1, 1, 1, 0.8), 1.0, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func draw_cheese(ci: CanvasItem, p: Vector2, s: float = 1.0, rot: float = 0.0) -> void:
	ci.draw_set_transform(p, rot, Vector2(s, s))
	fill_ellipse(ci, Vector2(2, 6), 17, 9, Color(0, 0, 0, 0.22))
	var side := PackedVector2Array([Vector2(-15, 9), Vector2(15, 9), Vector2(15, -1), Vector2(-15, -1)])
	ci.draw_colored_polygon(side, Color(0.95, 0.72, 0.16))
	var top := PackedVector2Array([Vector2(-15, -1), Vector2(15, -1), Vector2(15, -11)])
	ci.draw_colored_polygon(top, Color(1.0, 0.88, 0.34))
	ci.draw_polyline(PackedVector2Array([Vector2(-15, 9), Vector2(15, 9), Vector2(15, -11), Vector2(-15, -1), Vector2(-15, 9)]), Color(0.7, 0.45, 0.08), 1.6, true)
	ci.draw_circle(Vector2(-6, 4), 2.6, Color(0.82, 0.55, 0.1))
	ci.draw_circle(Vector2(5, 5), 2.0, Color(0.82, 0.55, 0.1))
	ci.draw_circle(Vector2(9, -2), 1.7, Color(0.9, 0.65, 0.15))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ---------------------------------------------------------------- escenario

static func draw_floor(ci: CanvasItem, area: Rect2) -> void:
	ci.draw_rect(area, Color(0.80, 0.62, 0.42))
	var plank_h := 40.0
	var rows := int(area.size.y / plank_h) + 1
	for r in rows:
		var y := area.position.y + float(r) * plank_h
		if r % 2 == 1:
			ci.draw_rect(Rect2(area.position.x, y, area.size.x, plank_h), Color(0.74, 0.56, 0.37, 0.55))
		ci.draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), Color(0.5, 0.35, 0.22, 0.55), 1.5)
		var off := float((r * 97) % 230)
		var x := area.position.x - off
		while x < area.end.x:
			if x > area.position.x:
				ci.draw_line(Vector2(x, y), Vector2(x, y + plank_h), Color(0.5, 0.35, 0.22, 0.4), 1.2)
			x += 230.0

static func draw_furniture(ci: CanvasItem, rc: Rect2, kind: String) -> void:
	var x := rc.position.x
	var y := rc.position.y
	var w := rc.size.x
	var h := rc.size.y
	match kind:
		"bed":
			box(ci, rc, Color(0.55, 0.36, 0.22), 14)
			box(ci, rc.grow(-9), Color(0.93, 0.93, 0.97), 10, false)
			box(ci, Rect2(x + 9, y + h * 0.36, w - 18, h * 0.64 - 9), Color(0.3, 0.5, 0.82), 10, false)
			box(ci, Rect2(x + 24, y + 20, w * 0.4, 52), Color(1, 1, 1), 14, false)
			box(ci, Rect2(x + w * 0.5 + 8, y + 20, w * 0.4, 52), Color(1, 1, 1), 14, false)
		"sofa":
			box(ci, rc, Color(0.22, 0.52, 0.53), 16)
			box(ci, Rect2(x + 6, y + 6, w - 12, 28), Color(0.17, 0.42, 0.44), 10, false)
			for i in 3:
				box(ci, Rect2(x + 10 + float(i) * (w - 20) / 3.0, y + 38, (w - 20) / 3.0 - 4, h - 48), Color(0.3, 0.62, 0.62), 10, false)
		"desk":
			box(ci, rc, Color(0.62, 0.43, 0.26), 8)
			box(ci, Rect2(x + w * 0.5 - 55, y + 22, 110, 64), Color(0.25, 0.27, 0.32), 6, false)
			box(ci, Rect2(x + w * 0.5 - 48, y + 28, 96, 40), Color(0.5, 0.75, 0.95), 4, false)
			ci.draw_circle(Vector2(x + 50, y + 55), 13, Color(0.95, 0.95, 0.95))
			ci.draw_circle(Vector2(x + 50, y + 55), 9, Color(0.45, 0.25, 0.15))
		"chair":
			box(ci, rc, Color(0.72, 0.3, 0.3), 26)
			box(ci, rc.grow(-12), Color(0.82, 0.4, 0.4), 18, false)
		"table":
			box(ci, rc, Color(0.7, 0.5, 0.3), 16)
			box(ci, rc.grow(-10), Color(0.78, 0.58, 0.36), 10, false)
			ci.draw_circle(rc.get_center(), 14, Color(0.9, 0.9, 0.95))
		"wardrobe":
			box(ci, rc, Color(0.45, 0.3, 0.2), 8)
			ci.draw_line(Vector2(x + w * 0.5, y + 8), Vector2(x + w * 0.5, y + h - 8), Color(0.25, 0.16, 0.1), 3)
			ci.draw_circle(Vector2(x + w * 0.5 - 10, y + h * 0.5), 4, Color(0.9, 0.8, 0.4))
			ci.draw_circle(Vector2(x + w * 0.5 + 10, y + h * 0.5), 4, Color(0.9, 0.8, 0.4))
		"bookshelf":
			box(ci, rc, Color(0.5, 0.33, 0.2), 6)
			var bx := x + 8.0
			var i := 0
			while bx < x + w - 14.0:
				var bw := 10.0 + float((i * 7) % 9)
				ci.draw_rect(Rect2(bx, y + 9, bw, h - 18), Color.from_hsv(fmod(float(i) * 0.137, 1.0), 0.55, 0.85))
				bx += bw + 2.0
				i += 1
		"dresser":
			box(ci, rc, Color(0.58, 0.4, 0.28), 8)
			for i in 3:
				var dy := y + 8.0 + float(i) * (h - 16.0) / 3.0
				box(ci, Rect2(x + 8, dy, w - 16, (h - 16.0) / 3.0 - 5.0), Color(0.66, 0.47, 0.33), 5, false)
				ci.draw_circle(Vector2(x + w * 0.5, dy + (h - 16.0) / 6.0), 3.5, Color(0.9, 0.8, 0.4))
		"plant":
			box(ci, rc, Color(0.72, 0.42, 0.3), 30)
			var c := rc.get_center()
			for i in 7:
				var a := TAU * float(i) / 7.0
				fill_ellipse(ci, c + Vector2.from_angle(a) * 14.0, 11, 6, Color(0.25, 0.62, 0.3))
			ci.draw_circle(c, 9, Color(0.32, 0.72, 0.36))
		"boxes":
			box(ci, rc, Color(0.76, 0.58, 0.38), 5)
			ci.draw_rect(Rect2(x + w * 0.5 - 7, y, 14, h), Color(0.9, 0.82, 0.62, 0.8))
			box(ci, Rect2(x + 10, y + 10, 36, 28), Color(0.7, 0.52, 0.33), 3, false)
		"tv":
			box(ci, rc, Color(0.14, 0.14, 0.17), 6)
			box(ci, Rect2(x + 10, y + 8, w - 20, h - 22), Color(0.18, 0.34, 0.5), 3, false)
		"armchair":
			box(ci, rc, Color(0.8, 0.48, 0.26), 20)
			box(ci, rc.grow(-16), Color(0.9, 0.6, 0.36), 14, false)
		"pouf":
			box(ci, rc, Color(0.55, 0.4, 0.72), 35)
			box(ci, rc.grow(-12), Color(0.65, 0.5, 0.82), 25, false)
		"bin":
			box(ci, rc, Color(0.5, 0.55, 0.6), 30)
			box(ci, rc.grow(-10), Color(0.3, 0.33, 0.38), 20, false)
		"wall":
			box(ci, rc, Color(0.62, 0.58, 0.56), 3)
			box(ci, rc.grow(-4), Color(0.8, 0.76, 0.7), 2, false)
			var horiz := w >= h
			var span := w if horiz else h
			var k := 1
			while float(k) * 36.0 < span:
				var o := float(k) * 36.0
				if horiz:
					ci.draw_line(Vector2(x + o, y + 4), Vector2(x + o, y + h - 4), Color(0.55, 0.5, 0.46, 0.55), 1.5)
				else:
					ci.draw_line(Vector2(x + 4, y + o), Vector2(x + w - 4, y + o), Color(0.55, 0.5, 0.46, 0.55), 1.5)
				k += 1
		"pillar":
			box(ci, rc, Color(0.66, 0.64, 0.62), 8)
			box(ci, rc.grow(-7), Color(0.8, 0.78, 0.75), 6, false)
			ci.draw_line(Vector2(x + 12, y + 12), Vector2(x + w - 12, y + h - 12), Color(0.55, 0.52, 0.5, 0.45), 2.0)
			ci.draw_line(Vector2(x + w - 12, y + 12), Vector2(x + 12, y + h - 12), Color(0.55, 0.52, 0.5, 0.45), 2.0)
		"dining":
			box(ci, rc, Color(0.66, 0.46, 0.28), 14)
			box(ci, rc.grow(-9), Color(0.74, 0.54, 0.34), 10, false)
			for px in [0.25, 0.75]:
				ci.draw_circle(Vector2(x + w * px, y + h * 0.5), 20, Color(0.95, 0.95, 0.97))
				ci.draw_circle(Vector2(x + w * px, y + h * 0.5), 13, Color(0.85, 0.88, 0.95))
		"nightstand":
			box(ci, rc, Color(0.6, 0.42, 0.26), 6)
			ci.draw_circle(rc.get_center(), 14, Color(1.0, 0.9, 0.55))
		_:
			box(ci, rc, Color(0.6, 0.5, 0.4), 6)

static func draw_hole(ci: CanvasItem, p: Vector2, col: Color, label: String) -> void:
	fill_ellipse(ci, p, 27, 21, col.darkened(0.45))
	fill_ellipse(ci, p, 22, 16, col)
	fill_ellipse(ci, p + Vector2(0, 1), 18, 12, Color(0.07, 0.05, 0.05))
	fill_ellipse(ci, p + Vector2(0, 3), 12, 7, Color(0, 0, 0))
	text(ci, p + Vector2(-20, -26), label, 16, col.lightened(0.3), 40.0)

static func draw_home(ci: CanvasItem, p: Vector2) -> void:
	var rc := Rect2(p - Vector2(52, 40), Vector2(104, 80))
	box(ci, rc, Color(0.85, 0.35, 0.3), 10)
	box(ci, Rect2(rc.position.x + 8, rc.position.y + 8, rc.size.x - 16, 24), Color(0.95, 0.5, 0.4), 6, false)
	fill_ellipse(ci, p + Vector2(0, 14), 18, 22, Color(0.1, 0.06, 0.05))
	fill_ellipse(ci, p + Vector2(0, 20), 12, 14, Color.BLACK)
	text(ci, p + Vector2(-30, -45), "CASITA", 15, Color(1, 0.95, 0.85), 60.0)


# ---------------------------------------------------------------- superficies y señales

static func draw_dirt(ci: CanvasItem, rc: Rect2) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(rc.position.x * 7.0 + rc.position.y * 13.0)
	var c := rc.get_center()
	for i in 9:
		var q := c + Vector2(r.randf_range(-0.38, 0.38) * rc.size.x, r.randf_range(-0.34, 0.34) * rc.size.y)
		fill_ellipse(ci, q, r.randf_range(0.18, 0.3) * rc.size.x, r.randf_range(0.2, 0.32) * rc.size.y, Color(0.34, 0.24, 0.14, 0.55))
	for i in 7:
		var q2 := c + Vector2(r.randf_range(-0.3, 0.3) * rc.size.x, r.randf_range(-0.28, 0.28) * rc.size.y)
		fill_ellipse(ci, q2, r.randf_range(0.1, 0.18) * rc.size.x, r.randf_range(0.1, 0.18) * rc.size.y, Color(0.22, 0.15, 0.09, 0.7))
	for i in 14:
		ci.draw_circle(c + Vector2(r.randf_range(-0.5, 0.5) * rc.size.x, r.randf_range(-0.5, 0.5) * rc.size.y), r.randf_range(2.0, 4.5), Color(0.2, 0.14, 0.08, 0.8))

## Círculo de puntos alrededor de un agujero: marca la zona segura donde el gato no entra.
static func draw_safe_ring(ci: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	var n := 22
	for i in n:
		var a := TAU * float(i) / float(n)
		ci.draw_arc(p, r, a, a + TAU / float(n) * 0.55, 5, Color(col.r, col.g, col.b, 0.55), 3.0, true)
	fill_ellipse(ci, p, r - 4.0, r - 4.0, Color(col.r, col.g, col.b, 0.07))

## Insignia de peso: círculo con borde, color según el peso (1 verde, 2 naranja, 3 rojo).
static func weight_color(w: int) -> Color:
	match w:
		1: return Color(0.3, 0.72, 0.38)
		2: return Color(0.96, 0.6, 0.14)
		_: return Color(0.9, 0.27, 0.24)

static func draw_weight_badge(ci: CanvasItem, c: Vector2, w: int, blocked: bool, pulse: float = 0.0) -> void:
	var col := Color(0.45, 0.45, 0.5) if blocked else weight_color(w)
	var r := 17.0 + pulse
	# cola del globo apuntando al queso
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-7, r - 3), c + Vector2(7, r - 3), c + Vector2(0, r + 9)]), Color(1, 1, 1))
	ci.draw_circle(c + Vector2(1, 3), r + 3.0, Color(0, 0, 0, 0.3))
	ci.draw_circle(c, r + 3.0, Color(1, 1, 1))
	ci.draw_circle(c, r, col.darkened(0.25))
	ci.draw_circle(c, r - 3.0, col)
	ci.draw_arc(c, r - 6.0, PI * 1.1, PI * 1.75, 8, Color(1, 1, 1, 0.45), 2.0, true)
	text(ci, c + Vector2(-r, 8.0), "x" if blocked else str(w), 24, Color.WHITE, r * 2.0)
