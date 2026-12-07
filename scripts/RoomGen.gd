class_name RoomGen
extends RefCounted
## Generador aleatorio de cuartos con sentido: cama con mesitas, escritorio con silla,
## sala (TV + mesa + sofá sobre una alfombra), armarios contra las paredes, plantas en esquinas,
## agujeros en el zócalo o junto a los muebles. Todo se valida: el cuarto debe ser conectado.

const GAP := 72.0       # pasillo mínimo entre muebles (el gato mide ~52 px)
const TOP := 0
const BOTTOM := 1
const LEFT := 2
const RIGHT := 3

var rng := RandomNumberGenerator.new()
var lay: RoomLayout
var inner: Rect2
var reserved: Array[Rect2] = []

static func generate(seed_value: int, cfg: Dictionary) -> RoomLayout:
	var last: RoomLayout = null
	for attempt in 80:
		var g := RoomGen.new()
		var l := g._build(seed_value + attempt * 7919, cfg)
		if l != null:
			return l
	# Último recurso: un cuarto casi vacío (siempre válido)
	var g2 := RoomGen.new()
	return g2._build(seed_value, cfg, true)

# ------------------------------------------------------------------ utilidades
func _wall_rect(wall: int, ca: float, along: float, dist: float, depth: float) -> Rect2:
	## ca = coordenada absoluta del centro a lo largo de la pared
	match wall:
		TOP:
			return Rect2(ca - along * 0.5, inner.position.y + dist, along, depth)
		BOTTOM:
			return Rect2(ca - along * 0.5, inner.end.y - dist - depth, along, depth)
		LEFT:
			return Rect2(inner.position.x + dist, ca - along * 0.5, depth, along)
		_:
			return Rect2(inner.end.x - dist - depth, ca - along * 0.5, depth, along)

func _wall_span(wall: int) -> Vector2:
	if wall == TOP or wall == BOTTOM:
		return Vector2(inner.position.x, inner.end.x)
	return Vector2(inner.position.y, inner.end.y)

func _along_range(rc: Rect2, wall: int) -> Vector2:
	if wall == TOP or wall == BOTTOM:
		return Vector2(rc.position.x, rc.end.x)
	return Vector2(rc.position.y, rc.end.y)

func _free(rc: Rect2, gap: float, ignore: Rect2 = Rect2()) -> bool:
	if not inner.grow(0.5).encloses(rc):
		return false
	for o in lay.obstacles:
		var r: Rect2 = o["r"]
		if ignore.size != Vector2.ZERO and r == ignore:
			continue
		if r.grow(gap).intersects(rc):
			return false
	for z in reserved:
		if z.intersects(rc):
			return false
	return true

func _add(kind: String, rc: Rect2) -> void:
	lay.obstacles.append({"r": rc, "k": kind})

func _try_wall(kind: String, along: float, depth: float, walls: Array, gap: float = GAP) -> Dictionary:
	for _i in 50:
		var w: int = walls[rng.randi() % walls.size()]
		var sp := _wall_span(w)
		var ca := rng.randf_range(sp.x + along * 0.5, sp.y - along * 0.5)
		var rc := _wall_rect(w, ca, along, 0.0, depth)
		if _free(rc, gap):
			_add(kind, rc)
			return {"r": rc, "w": w, "ca": ca}
	return {}

func _chance(p: float) -> bool:
	return rng.randf() < p

# ------------------------------------------------------------------ construcción
func _build(seed_value: int, cfg: Dictionary, bare: bool = false) -> RoomLayout:
	rng.seed = seed_value
	lay = RoomLayout.new()
	lay.seed_value = seed_value
	var W := Cfg.ROOM_SIZE
	inner = Rect2(Cfg.WALL, Cfg.WALL, W.x - 2.0 * Cfg.WALL, W.y - 2.0 * Cfg.WALL)

	# 1) Casita y arranque en una esquina; el gato en la esquina opuesta
	var sx := 1.0 if _chance(0.5) else -1.0
	var sy := 1.0 if _chance(0.5) else -1.0
	var corner := Vector2(inner.position.x if sx > 0 else inner.end.x, inner.position.y if sy > 0 else inner.end.y)
	lay.home = corner + Vector2(sx * 75.0, sy * 75.0)
	lay.start = corner + Vector2(sx * 215.0, sy * 100.0)
	var cc := Vector2(inner.end.x if sx > 0 else inner.position.x, inner.end.y if sy > 0 else inner.position.y)
	lay.cat_spawn = cc + Vector2(-sx * 120.0, -sy * 120.0)
	reserved.append(Rect2(corner.x if sx > 0 else corner.x - 340.0, corner.y if sy > 0 else corner.y - 340.0, 340, 340))
	reserved.append(Rect2(cc.x if sx < 0 else cc.x - 300.0, cc.y if sy < 0 else cc.y - 300.0, 300, 300))
	lay.window_x = rng.randf_range(200.0, W.x - 380.0)

	if not bare:
		_living_zone()
		_bedroom()
		_office()
		_storage()
		_dining()
		_walls(int(cfg.get("walls", 2)))
		_pillars(int(cfg.get("pillars", 1)))
		_small_items()
		_zones(int(cfg.get("dirt", 2)))
		_leaks(int(cfg.get("leaks", 1)))
	else:
		_try_wall("bed", 340, 230, [TOP, BOTTOM, LEFT, RIGHT])
		lay.rug = Rect2(W.x * 0.5 - 200, W.y * 0.5 - 150, 400, 300)

	_make_holes(int(cfg["pairs"]))
	if lay.holes.size() < 2 * int(cfg["pairs"]) and not bare:
		return null
	if not _validate():
		return null
	_make_cheeses(rng.randi_range(int(cfg["min_ch"]), int(cfg["max_ch"])))
	if lay.cheese_pos.size() < int(cfg["min_ch"]):
		return null
	return lay

func _living_zone() -> void:
	var tv_wall: int = [TOP, BOTTOM, LEFT, RIGHT][rng.randi() % 4]
	var sp := _wall_span(tv_wall)
	var ca := rng.randf_range(sp.x + 420.0, sp.y - 420.0)
	var tv := _wall_rect(tv_wall, ca, 300.0, 0.0, 56.0)
	var table := _wall_rect(tv_wall, ca, 170.0, 246.0, 90.0)
	var sofa := _wall_rect(tv_wall, ca, 330.0, 456.0, 100.0)
	var rug := _wall_rect(tv_wall, ca, 500.0, 170.0, 430.0)
	var zone := tv.merge(sofa).merge(rug)
	for _i in 1:
		if not _free(zone, 0.0):
			# reintento en otra pared
			tv_wall = [TOP, BOTTOM, LEFT, RIGHT][rng.randi() % 4]
			sp = _wall_span(tv_wall)
			ca = rng.randf_range(sp.x + 420.0, sp.y - 420.0)
			tv = _wall_rect(tv_wall, ca, 300.0, 0.0, 56.0)
			table = _wall_rect(tv_wall, ca, 170.0, 246.0, 90.0)
			sofa = _wall_rect(tv_wall, ca, 330.0, 456.0, 100.0)
			rug = _wall_rect(tv_wall, ca, 500.0, 170.0, 430.0)
			zone = tv.merge(sofa).merge(rug)
	if not _free(zone, 0.0):
		return
	_add("tv", tv)
	_add("table", table)
	_add("sofa", sofa)
	lay.rug = rug
	if _chance(0.75):
		var side := 1.0 if _chance(0.5) else -1.0
		var ac := _wall_rect(tv_wall, ca + side * 270.0, 110.0, 456.0, 110.0)
		if _free(ac, 30.0, sofa):
			_add("armchair", ac)
	if _chance(0.5):
		var side2 := 1.0 if _chance(0.5) else -1.0
		var pf := _wall_rect(tv_wall, ca + side2 * 300.0, 70.0, 280.0, 70.0)
		if _free(pf, 30.0):
			_add("pouf", pf)
	reserved.append(zone.grow(GAP * 0.6))

func _bedroom() -> void:
	var bed := _try_wall("bed", 340.0, 230.0, [TOP, BOTTOM, LEFT, RIGHT])
	if bed.is_empty():
		return
	var rng_a := _along_range(bed["r"], bed["w"])
	for side in [-1.0, 1.0]:
		if _chance(0.85):
			var c: float = rng_a.x - 40.0 if side < 0 else rng_a.y + 40.0
			var ns := _wall_rect(bed["w"], c, 56.0, 0.0, 56.0)
			if _free(ns, 20.0, bed["r"]):
				_add("nightstand", ns)

func _office() -> void:
	var desk := _try_wall("desk", 280.0, 110.0, [TOP, BOTTOM])
	if not desk.is_empty() and _chance(0.9):
		var c: float = float(desk["ca"]) + rng.randf_range(-70.0, 70.0)
		var ch := _wall_rect(desk["w"], c, 56.0, 120.0, 56.0)
		if _free(ch, 20.0, desk["r"]):
			_add("chair", ch)
	if _chance(0.85):
		_try_wall("bookshelf", 260.0, 58.0, [TOP, BOTTOM, LEFT, RIGHT])

func _storage() -> void:
	_try_wall("wardrobe", 220.0, 100.0, [TOP, BOTTOM, LEFT, RIGHT])
	if _chance(0.75):
		_try_wall("dresser", 180.0, 90.0, [TOP, BOTTOM, LEFT, RIGHT])
	if _chance(0.6):
		_try_wall("boxes", 130.0, 110.0, [TOP, BOTTOM, LEFT, RIGHT])

func _small_items() -> void:
	if _chance(0.85):
		var cs := [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]
		cs.shuffle()
		for c in cs:
			var px := inner.position.x if c.x > 0 else inner.end.x - 70.0
			var py := inner.position.y if c.y > 0 else inner.end.y - 70.0
			var rc := Rect2(px, py, 70, 70)
			if _free(rc, 40.0):
				_add("plant", rc)
				break
	if _chance(0.6):
		_try_wall("bin", 60.0, 60.0, [TOP, BOTTOM, LEFT, RIGHT], 50.0)
	# Un par de objetos sueltos para variar el recorrido
	for i in rng.randi_range(0, 2):
		for _t in 30:
			var rc2 := Rect2(rng.randf_range(inner.position.x + 100, inner.end.x - 200), rng.randf_range(inner.position.y + 100, inner.end.y - 200), 70, 70)
			if _free(rc2, GAP) and not lay.rug.grow(GAP * 0.5).intersects(rc2):
				_add("pouf", rc2)
				break

## Mesa de comedor: el ratón puede pasar por debajo (pero no esconderse mucho rato).
func _dining() -> void:
	for _t in 60:
		var rc := Rect2(rng.randf_range(inner.position.x + 200.0, inner.end.x - 500.0), rng.randf_range(inner.position.y + 200.0, inner.end.y - 380.0), 280.0, 150.0)
		if _free(rc, GAP) and not lay.rug.grow(GAP * 0.5).intersects(rc):
			_add("dining", rc)
			return

## Muros interiores: tabiques con puerta (dividen el cuarto en zonas) y muretes sueltos.
func _walls(n: int) -> void:
	for _k in n:
		var done := false
		if _chance(0.65):
			done = _partition()
		if not done:
			_stub_wall()

## Tabique que sale de una pared exterior y tiene una puerta: el gato y tú deben pasar por ella o rodearlo.
func _partition() -> bool:
	var th := 28.0
	var door := rng.randf_range(135.0, 160.0)
	for _t in 60:
		var side: int = rng.randi() % 4
		var total := rng.randf_range(640.0, 900.0)
		var d := rng.randf_range(160.0, total - door - 160.0)   # donde empieza la puerta
		var p1: Rect2
		var p2: Rect2
		match side:
			TOP:
				var x := rng.randf_range(inner.position.x + 320.0, inner.end.x - 320.0)
				p1 = Rect2(x, inner.position.y, th, d)
				p2 = Rect2(x, inner.position.y + d + door, th, total - d - door)
			BOTTOM:
				var x2 := rng.randf_range(inner.position.x + 320.0, inner.end.x - 320.0)
				p1 = Rect2(x2, inner.end.y - d, th, d)
				p2 = Rect2(x2, inner.end.y - total, th, total - d - door)
			LEFT:
				var y := rng.randf_range(inner.position.y + 300.0, inner.end.y - 300.0)
				p1 = Rect2(inner.position.x, y, d, th)
				p2 = Rect2(inner.position.x + d + door, y, total - d - door, th)
			_:
				var y2 := rng.randf_range(inner.position.y + 300.0, inner.end.y - 300.0)
				p1 = Rect2(inner.end.x - d, y2, d, th)
				p2 = Rect2(inner.end.x - total, y2, total - d - door, th)
		if _free(p1, GAP) and _free(p2, GAP):
			_add("wall", p1)
			_add("wall", p2)
			return true
	return false

## Murete suelto (como los de antes), apoyado o no en una pared.
func _stub_wall() -> void:
	for _t in 80:
		var horiz := _chance(0.5)
		var length := rng.randf_range(340.0, 560.0)
		var th := 28.0
		var attached := _chance(0.55)
		var rc: Rect2
		if horiz:
			var y := rng.randf_range(inner.position.y + 260.0, inner.end.y - 260.0)
			var x := rng.randf_range(inner.position.x + 200.0, inner.end.x - 200.0 - length)
			if attached:
				x = inner.position.x if _chance(0.5) else inner.end.x - length
			rc = Rect2(x, y, length, th)
		else:
			var x2 := rng.randf_range(inner.position.x + 260.0, inner.end.x - 260.0)
			var y2 := rng.randf_range(inner.position.y + 160.0, inner.end.y - 160.0 - length)
			if attached:
				y2 = inner.position.y if _chance(0.5) else inner.end.y - length
			rc = Rect2(x2, y2, th, length)
		if _free(rc, GAP):
			_add("wall", rc)
			return

## Columnas sueltas: obligan a esquivar y dan sitio para que el gato te corte el paso.
func _pillars(n: int) -> void:
	for _k in n:
		for _t in 60:
			var rc := Rect2(rng.randf_range(inner.position.x + 200.0, inner.end.x - 260.0), rng.randf_range(inner.position.y + 200.0, inner.end.y - 260.0), 60.0, 60.0)
			if _free(rc, GAP) and not lay.rug.grow(GAP * 0.5).intersects(rc):
				_add("pillar", rc)
				break

## Charcos de suciedad (frenan) y placas de hielo (resbalan).
func _zone_free(rc: Rect2) -> bool:
	if not inner.grow(-50.0).encloses(rc):
		return false
	for o in lay.obstacles:
		if (o["r"] as Rect2).grow(16.0).intersects(rc):
			return false
	for z in reserved:
		if z.intersects(rc):
			return false
	if lay.rug.grow(20.0).intersects(rc):
		return false
	for d in lay.dirt:
		if d.grow(20.0).intersects(rc):
			return false
	for l in lay.leaks:
		if (l["r"] as Rect2).grow(20.0).intersects(rc):
			return false
	return true

func _zones(dirt_n: int) -> void:
	for _k in dirt_n:
		for _t in 60:
			var sz := Vector2(rng.randf_range(120.0, 190.0), rng.randf_range(90.0, 140.0))
			var rc := Rect2(Vector2(rng.randf_range(inner.position.x + 60.0, inner.end.x - 60.0 - sz.x), rng.randf_range(inner.position.y + 60.0, inner.end.y - 60.0 - sz.y)), sz)
			if _zone_free(rc):
				lay.dirt.append(rc)
				break

## Tuberías rotas: nacen en una pared y el agua corre hacia dentro del cuarto (empuja al ratón; al gato no le gusta mojarse).
func _leak_free(rc: Rect2) -> bool:
	if not inner.grow(1.0).encloses(rc):
		return false
	for o in lay.obstacles:
		if (o["r"] as Rect2).grow(20.0).intersects(rc):
			return false
	for z in reserved:
		if z.intersects(rc):
			return false
	if lay.rug.grow(20.0).intersects(rc):
		return false
	for d in lay.dirt:
		if d.grow(20.0).intersects(rc):
			return false
	for l in lay.leaks:
		if (l["r"] as Rect2).grow(40.0).intersects(rc):
			return false
	return true

func _leaks(n: int) -> void:
	for _k in n:
		for _t in 60:
			var w: int = rng.randi() % 4
			var sp := _wall_span(w)
			var wid := rng.randf_range(90.0, 120.0)
			var length := rng.randf_range(380.0, 520.0)
			var ca := rng.randf_range(sp.x + 160.0, sp.y - 160.0)
			var rc := _wall_rect(w, ca, wid, 0.0, length)
			if not _leak_free(rc):
				continue
			var dir := Vector2.DOWN
			var o := Vector2(ca, inner.position.y)
			match w:
				BOTTOM:
					dir = Vector2.UP
					o = Vector2(ca, inner.end.y)
				LEFT:
					dir = Vector2.RIGHT
					o = Vector2(inner.position.x, ca)
				RIGHT:
					dir = Vector2.LEFT
					o = Vector2(inner.end.x, ca)
			lay.leaks.append({"r": rc, "dir": dir, "o": o, "len": length, "wid": wid})
			break

# ------------------------------------------------------------------ agujeros
func _hole_candidate() -> Vector2:
	if lay.obstacles.size() > 0 and _chance(0.35):
		var o: Dictionary = lay.obstacles[rng.randi() % lay.obstacles.size()]
		var r: Rect2 = o["r"]
		match rng.randi() % 4:
			0: return Vector2(rng.randf_range(r.position.x, r.end.x), r.position.y - 44.0)
			1: return Vector2(rng.randf_range(r.position.x, r.end.x), r.end.y + 44.0)
			2: return Vector2(r.position.x - 44.0, rng.randf_range(r.position.y, r.end.y))
			_: return Vector2(r.end.x + 44.0, rng.randf_range(r.position.y, r.end.y))
	var w := rng.randi() % 4
	var sp := _wall_span(w)
	var a := rng.randf_range(sp.x + 60.0, sp.y - 60.0)
	match w:
		TOP: return Vector2(a, inner.position.y + 36.0)
		BOTTOM: return Vector2(a, inner.end.y - 36.0)
		LEFT: return Vector2(inner.position.x + 36.0, a)
		_: return Vector2(inner.end.x - 36.0, a)

func _hole_ok(p: Vector2, min_from: float) -> bool:
	if not inner.grow(-30.0).has_point(p):
		return false
	for o in lay.obstacles:
		if (o["r"] as Rect2).grow(34.0).has_point(p):
			return false
	for z in reserved:
		if z.has_point(p) and z.size.x < 400.0:
			return false
	if lay.rug.has_point(p):
		return false
	for dz in lay.dirt:
		if dz.grow(30.0).has_point(p):
			return false
	for lk in lay.leaks:
		if (lk["r"] as Rect2).grow(30.0).has_point(p):
			return false
	for h in lay.holes:
		if h.distance_to(p) < min_from:
			return false
	return true

func _make_holes(pairs: int) -> void:
	for _p in pairs:
		var a := Vector2.ZERO
		var ok_a := false
		for _i in 200:
			a = _hole_candidate()
			if _hole_ok(a, 280.0):
				ok_a = true
				break
		if not ok_a:
			return
		lay.holes.append(a)
		var ok_b := false
		var b := Vector2.ZERO
		for _i in 400:
			b = _hole_candidate()
			var db := b.distance_to(a)
			if db >= Cfg.HOLE_PAIR_MIN and db <= Cfg.HOLE_PAIR_MAX and _hole_ok(b, 280.0):
				ok_b = true
				break
		if not ok_b:
			lay.holes.remove_at(lay.holes.size() - 1)
			return
		lay.holes.append(b)

# ------------------------------------------------------------------ validación y quesos
func _validate() -> bool:
	var cat := NavGrid.build(lay, Cfg.CAT_R + 3.0, false)  # el gato no pasa bajo muebles
	var reach := cat.reachable(cat.cell_of(lay.start))
	var free := 0
	var seen := 0
	for i in cat.solid.size():
		if cat.solid[i] == 0:
			free += 1
			if reach[i] == 1:
				seen += 1
	if float(seen) < float(free) * 0.985:
		return false
	if reach[cat.idx(cat.cell_of(lay.cat_spawn))] == 0 or reach[cat.idx(cat.cell_of(lay.home))] == 0:
		return false
	var g := NavGrid.build(lay, Cfg.MOUSE_R + 2.0, true)
	var mr := g.reachable(g.cell_of(lay.start))
	for h in lay.holes:
		if mr[g.idx(g.cell_of(h))] == 0:
			return false
	return mr[g.idx(g.cell_of(lay.home))] == 1

func _make_cheeses(n: int) -> void:
	var g := NavGrid.build(lay, Cfg.MOUSE_R + 2.0, true)
	var reach := g.reachable(g.cell_of(lay.start))
	# Pesos 1..3; el total siempre supera la capacidad para obligar a hacer varios viajes
	var ws: Array[int] = []
	for _t in 40:
		ws.clear()
		var tot := 0
		for i in n:
			var r := rng.randf()
			var w := 1 if r < 0.35 else (2 if r < 0.75 else 3)
			ws.append(w)
			tot += w
		if tot >= Cfg.CAP + 3:
			break
	var tot2 := 0
	for w in ws:
		tot2 += w
	var k := 0
	while tot2 < Cfg.CAP + 3:
		if ws[k % n] < 3:
			ws[k % n] += 1
			tot2 += 1
		k += 1
	var tries := 0
	var min_d := 280.0
	while lay.cheese_pos.size() < n and tries < 40000:
		tries += 1
		if tries % 600 == 0:
			min_d *= 0.85
		var p := Vector2(rng.randf_range(90.0, Cfg.ROOM_SIZE.x - 90.0), rng.randf_range(90.0, Cfg.ROOM_SIZE.y - 90.0))
		var ci := g.idx(g.cell_of(p))
		if g.solid[ci] == 1 or reach[ci] == 0:
			continue
		if lay.under_at(p) != -1 and rng.randf() < 0.6:
			continue
		if p.distance_to(lay.start) < 260.0 or p.distance_to(lay.home) < 220.0 or p.distance_to(lay.cat_spawn) < 450.0:
			continue
		var ok := true
		for q in lay.cheese_pos:
			if q.distance_to(p) < min_d:
				ok = false
				break
		if ok:
			for h in lay.holes:
				if h.distance_to(p) < 80.0:
					ok = false
					break
		if ok:
			lay.cheese_pos.append(p)
			lay.cheese_w.append(ws[lay.cheese_pos.size() - 1])
