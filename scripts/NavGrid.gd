class_name NavGrid
extends RefCounted
## Rejilla de navegación interna (el jugador se mueve de forma continua, la rejilla solo sirve a los algoritmos).

var cols := Cfg.COLS
var rows := Cfg.ROWS
var solid := PackedByteArray()
var cost := PackedFloat32Array()

func _init() -> void:
	solid.resize(cols * rows)
	cost.resize(cols * rows)
	cost.fill(1.0)

static func build(lay: RoomLayout, pad: float, use_rug: bool) -> NavGrid:
	var g := NavGrid.new()
	var rects := lay.rects(use_rug)   # use_rug == rejilla del ratón: puede pasar bajo mesas y camas
	var inner := Rect2(Cfg.WALL, Cfg.WALL, Cfg.ROOM_SIZE.x - 2.0 * Cfg.WALL, Cfg.ROOM_SIZE.y - 2.0 * Cfg.WALL).grow(-pad)
	for y in g.rows:
		for x in g.cols:
			var c := g.center(Vector2i(x, y))
			var s := not inner.has_point(c)
			if not s:
				for rc in rects:
					if rc.grow(pad).has_point(c):
						s = true
						break
			g.solid[y * g.cols + x] = 1 if s else 0
			if use_rug and lay.rug.has_point(c):
				g.cost[y * g.cols + x] = Cfg.RUG_COST
			if use_rug and lay.on_dirt(c):
				g.cost[y * g.cols + x] = maxf(g.cost[y * g.cols + x], Cfg.DIRT_COST)
	return g

func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(p.x / Cfg.CELL), 0, cols - 1), clampi(int(p.y / Cfg.CELL), 0, rows - 1))

func center(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * Cfg.CELL

func idx(c: Vector2i) -> int:
	return c.y * cols + c.x

func is_solid_at(p: Vector2) -> bool:
	return solid[idx(cell_of(p))] == 1

func mark_circle(p: Vector2, r: float) -> void:
	for y in rows:
		for x in cols:
			if center(Vector2i(x, y)).distance_to(p) <= r:
				solid[y * cols + x] = 1

func nearest_free(c: Vector2i) -> Vector2i:
	if solid[idx(c)] == 0:
		return c
	for r in range(1, 12):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var n := Vector2i(c.x + dx, c.y + dy)
				if n.x < 0 or n.y < 0 or n.x >= cols or n.y >= rows:
					continue
				if solid[idx(n)] == 0:
					return n
	return c

func clone() -> NavGrid:
	var g := NavGrid.new()
	g.solid = solid.duplicate()
	g.cost = cost.duplicate()
	return g

## Visibilidad directa entre dos puntos (muestreo cada 8 px).
func line_clear(a: Vector2, b: Vector2) -> bool:
	var d := a.distance_to(b)
	var n := int(d / 8.0)
	for i in range(1, n + 1):
		if is_solid_at(a.lerp(b, float(i) / float(n + 1))):
			return false
	return true

## Cuántas celdas son alcanzables desde 'start' (para validar mapas).
func reachable(start: Vector2i) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(cols * rows)
	var stack: Array[int] = [idx(start)]
	seen[stack[0]] = 1
	while not stack.is_empty():
		var u: int = stack.pop_back()
		var ux := u % cols
		var uy := u / cols
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = ux + d.x
			var ny: int = uy + d.y
			if nx < 0 or ny < 0 or nx >= cols or ny >= rows:
				continue
			var v := ny * cols + nx
			if solid[v] == 0 and seen[v] == 0:
				seen[v] = 1
				stack.append(v)
	return seen
