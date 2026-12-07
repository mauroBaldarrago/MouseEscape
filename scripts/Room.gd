class_name Room
extends Node2D

var layout: RoomLayout
## Dibuja el cuarto una sola vez (el motor lo cachea; costo por frame ~0).

func _draw() -> void:
	var full := Rect2(Vector2.ZERO, Cfg.ROOM_SIZE)
	var inner := Rect2(Cfg.WALL, Cfg.WALL, Cfg.ROOM_SIZE.x - 2.0 * Cfg.WALL, Cfg.ROOM_SIZE.y - 2.0 * Cfg.WALL)
	draw_rect(full, Color(0.86, 0.78, 0.68))
	Art.draw_floor(self, inner)
	# luz de ventana
	draw_colored_polygon(PackedVector2Array([Vector2(layout.window_x + 10, 40), Vector2(layout.window_x + 170, 40), Vector2(layout.window_x + 100, 400), Vector2(layout.window_x - 120, 400)]), Color(1, 1, 0.8, 0.10))
	# alfombra (frena)
	if layout.rug.size != Vector2.ZERO:
		_rug()
	for d in layout.dirt:
		Art.draw_dirt(self, d)
	_walls()

func _rug() -> void:
	Art.box(self, layout.rug, Color(0.62, 0.3, 0.34), 22, false)
	Art.box(self, layout.rug.grow(-18), Color(0.74, 0.4, 0.42), 14, false)
	Art.box(self, layout.rug.grow(-40), Color(0.62, 0.3, 0.34), 10, false)

func _walls() -> void:
	var full := Rect2(Vector2.ZERO, Cfg.ROOM_SIZE)
	# paredes: zócalo y ventana
	draw_rect(Rect2(0, 0, full.size.x, Cfg.WALL), Color(0.9, 0.84, 0.74))
	draw_rect(Rect2(0, Cfg.WALL - 8, full.size.x, 8), Color(0.55, 0.42, 0.33))
	draw_rect(Rect2(0, full.size.y - Cfg.WALL, full.size.x, Cfg.WALL), Color(0.55, 0.42, 0.33))
	draw_rect(Rect2(0, 0, Cfg.WALL, full.size.y), Color(0.55, 0.42, 0.33))
	draw_rect(Rect2(full.size.x - Cfg.WALL, 0, Cfg.WALL, full.size.y), Color(0.55, 0.42, 0.33))
	draw_rect(Rect2(layout.window_x, 6, 180, 26), Color(0.6, 0.85, 0.98))
	draw_rect(Rect2(layout.window_x, 6, 180, 26), Color(0.4, 0.3, 0.22), false, 3.0)
	# zonas seguras y agujeros
	for i in layout.holes.size():
		var pair := i >> 1
		Art.draw_safe_ring(self, layout.holes[i], Cfg.HOLE_SAFE_R, RoomData.PAIR_COLORS[pair])
	for i in layout.holes.size():
		var pair2 := i >> 1
		Art.draw_hole(self, layout.holes[i], RoomData.PAIR_COLORS[pair2], "%s%d" % [char(65 + pair2), (i & 1) + 1])
	Art.draw_home(self, layout.home)
	for o in layout.obstacles:
		if RoomLayout.UNDER.has(o["k"]):
			continue   # estos los dibuja UnderFurniture encima del ratón
		Art.draw_furniture(self, o["r"], o["k"])
