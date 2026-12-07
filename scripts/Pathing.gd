class_name Pathing
extends RefCounted
## Dijkstra (tiempos desde un origen) y A* (ruta punto a punto) sobre NavGrid.

const DX := [1, -1, 0, 0, 1, 1, -1, -1]
const DY := [0, 0, 1, -1, 1, -1, 1, -1]
const BIG := 1.0e9

static var last_expanded := 0

## Devuelve {dist: tiempo en segundos a velocidad base, prev: celda anterior}
static func dijkstra(g: NavGrid, src: int) -> Dictionary:
	var n := g.cols * g.rows
	var dist := PackedFloat32Array()
	dist.resize(n)
	dist.fill(BIG)
	var prev := PackedInt32Array()
	prev.resize(n)
	prev.fill(-1)
	var heap := MinHeap.new()
	dist[src] = 0.0
	heap.push(0.0, src)
	var cols := g.cols
	var rows := g.rows
	var expanded := 0
	while heap.size > 0:
		var u := heap.pop()
		if heap.last_key > dist[u]:
			continue
		expanded += 1
		var ux := u % cols
		var uy := u / cols
		for k in 8:
			var nx: int = ux + DX[k]
			var ny: int = uy + DY[k]
			if nx < 0 or ny < 0 or nx >= cols or ny >= rows:
				continue
			var v := ny * cols + nx
			if g.solid[v] == 1:
				continue
			var step := float(Cfg.CELL)
			if k >= 4:
				if g.solid[uy * cols + nx] == 1 or g.solid[ny * cols + ux] == 1:
					continue
				step *= 1.41421
			var nd := dist[u] + step * (g.cost[u] + g.cost[v]) * 0.5 / Cfg.MOUSE_SPEED
			if nd < dist[v]:
				dist[v] = nd
				prev[v] = u
				heap.push(nd, v)
	last_expanded = expanded
	return {"dist": dist, "prev": prev}

## A* con heurística octil. Devuelve centros de celda (vacío si no hay ruta).
static func astar(g: NavGrid, s: int, t: int, use_cost: bool = false) -> PackedVector2Array:
	var n := g.cols * g.rows
	var gs := PackedFloat32Array()
	gs.resize(n)
	gs.fill(BIG)
	var prev := PackedInt32Array()
	prev.resize(n)
	prev.fill(-1)
	var heap := MinHeap.new()
	var cols := g.cols
	var rows := g.rows
	var tx := t % cols
	var ty := t / cols
	gs[s] = 0.0
	heap.push(0.0, s)
	var expanded := 0
	var found := false
	while heap.size > 0:
		var u := heap.pop()
		if u == t:
			found = true
			break
		var ux := u % cols
		var uy := u / cols
		if heap.last_key > gs[u] + _h(ux, uy, tx, ty) + 0.001:
			continue
		expanded += 1
		for k in 8:
			var nx: int = ux + DX[k]
			var ny: int = uy + DY[k]
			if nx < 0 or ny < 0 or nx >= cols or ny >= rows:
				continue
			var v := ny * cols + nx
			if g.solid[v] == 1:
				continue
			var step := float(Cfg.CELL)
			if k >= 4:
				if g.solid[uy * cols + nx] == 1 or g.solid[ny * cols + ux] == 1:
					continue
				step *= 1.41421
			if use_cost:
				step *= (g.cost[u] + g.cost[v]) * 0.5
			var ng := gs[u] + step
			if ng < gs[v]:
				gs[v] = ng
				prev[v] = u
				heap.push(ng + _h(nx, ny, tx, ty), v)
	last_expanded = expanded
	if not found:
		return PackedVector2Array()
	return reconstruct(g, prev, s, t)

static func _h(x: int, y: int, tx: int, ty: int) -> float:
	var dx := absi(x - tx)
	var dy := absi(y - ty)
	return float(Cfg.CELL) * (float(dx + dy) - 0.58579 * float(mini(dx, dy)))

static func reconstruct(g: NavGrid, prev: PackedInt32Array, s: int, t: int) -> PackedVector2Array:
	var cells: Array[int] = []
	var cur := t
	while cur != -1 and cur != s:
		cells.append(cur)
		cur = prev[cur]
	cells.append(s)
	cells.reverse()
	var out := PackedVector2Array()
	for c in cells:
		out.append(g.center(Vector2i(c % g.cols, c / g.cols)))
	return out

## Quita zigzags: salta a la celda más lejana con visión directa.
static func smooth(g: NavGrid, pts: PackedVector2Array) -> PackedVector2Array:
	if pts.size() <= 2:
		return pts
	var out := PackedVector2Array()
	out.append(pts[0])
	var i := 0
	var n := pts.size()
	while i < n - 1:
		var j := mini(n - 1, i + 14)
		while j > i + 1 and not g.line_clear(pts[i], pts[j]):
			j -= 1
		out.append(pts[j])
		i = j
	return out
