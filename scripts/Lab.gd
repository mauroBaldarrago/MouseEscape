extends Control
## Laboratorio ADA: mide tiempos y memoria reales de los algoritmos del juego.
##  1) Voraz vs Held-Karp (orden de recoleccion)         2) Dijkstra vs A* segun el tamano de la rejilla
##  3) Floyd-Warshall segun el numero de nodos            4) Solucion integrada (Planner) por dificultad
## Memoria: diferencia de OS.get_static_memory_usage() con los resultados aun vivos (solo funciona en el editor / build debug).

var _status: Label
var _box: VBoxContainer
var _run: Button
var _copy: Button
var _csv := ""
var _mem_ok := true

func _ready() -> void:
	theme = Game.theme_main
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.09, 0.15)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var p := PanelContainer.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.offset_left = 40
	p.offset_right = -40
	p.offset_top = 24
	p.offset_bottom = -24
	add_child(p)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	p.add_child(outer)
	var t := Game.label("Laboratorio ADA", 38, Color(1.0, 0.86, 0.3))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(t)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	outer.add_child(sc)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 8)
	sc.add_child(_box)
	_status = Game.label("Pulsa Ejecutar para medir (puede tardar un minuto; la ventana se queda quieta en algunos pasos).", 17, Color(0.7, 0.8, 1.0))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	outer.add_child(_status)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	outer.add_child(row)
	_run = Game.button("Ejecutar", _on_run, Vector2(200, 52))
	row.add_child(_run)
	_copy = Game.button("Copiar tablas", _on_copy, Vector2(200, 52))
	_copy.disabled = true
	row.add_child(_copy)
	row.add_child(Game.button("Volver", func(): Game.go_to("res://scenes/MainMenu.tscn"), Vector2(200, 52)))

# ------------------------------------------------------------------ utilidades de tabla
func _table(title: String, heads: Array, note: String = "") -> GridContainer:
	_box.add_child(Game.label(title, 19, Color(0.85, 0.85, 0.95)))
	if note != "":
		var n := Game.label(note, 14, Color(0.6, 0.65, 0.78))
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.custom_minimum_size = Vector2(900, 0)
		_box.add_child(n)
	var g := GridContainer.new()
	g.columns = heads.size()
	g.add_theme_constant_override("h_separation", 20)
	g.add_theme_constant_override("v_separation", 3)
	_box.add_child(g)
	_csv += "\n# %s\n" % title
	_row(g, heads, true)
	return g

func _row(g: GridContainer, cells: Array, head: bool = false) -> void:
	var parts := PackedStringArray()
	for i in cells.size():
		var l := Game.label(str(cells[i]), 15, Color(1.0, 0.85, 0.3) if head else Color.WHITE)
		if i == cells.size() - 1:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(260, 0)
		else:
			l.custom_minimum_size = Vector2(100, 0)
		g.add_child(l)
		parts.append(str(cells[i]).replace(";", ","))
	_csv += ";".join(parts) + "\n"

func _mem() -> int:
	return OS.get_static_memory_usage()

func _mem_since(before: int) -> String:
	if not _mem_ok:
		return "n/d"
	return _bytes(maxf(float(_mem() - before), 0.0))

func _bytes(b: float) -> String:
	if b < 1024.0:
		return "%d B" % int(b)
	if b < 1048576.0:
		return "%.1f KB" % (b / 1024.0)
	if b < 1073741824.0:
		return "%.1f MB" % (b / 1048576.0)
	return "%.2f GB" % (b / 1073741824.0)

func _time(us: float) -> String:
	if us < 1000.0:
		return "%.0f µs" % us
	if us < 1000000.0:
		return "%.1f ms" % (us / 1000.0)
	if us < 60000000.0:
		return "%.2f s" % (us / 1000000.0)
	if us < 3600000000.0:
		return "%.1f min" % (us / 60000000.0)
	if us < 86400000000.0:
		return "%.1f h" % (us / 3600000000.0)
	return "%.1f días" % (us / 86400000000.0)

func _tick(msg: String) -> void:
	_status.text = msg
	await get_tree().process_frame
	await get_tree().process_frame

# ------------------------------------------------------------------ ejecucion
func _on_copy() -> void:
	DisplayServer.clipboard_set(_csv)
	_status.text = "Tablas copiadas al portapapeles (separadas por ;  -> se pegan bien en Excel)."

func _on_run() -> void:
	_run.disabled = true
	_copy.disabled = true
	for c in _box.get_children():
		c.queue_free()
	_csv = ""
	_mem_ok = OS.get_static_memory_usage() > 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345   # misma semilla -> comparacion justa y repetible
	await _bench_hk(rng)
	await _bench_paths(rng)
	await _bench_floyd(rng)
	await _bench_planner()
	var path := "user://lab_resultados.csv"
	var f := FileAccess.open(path, FileAccess.WRITE)
	var saved := ""
	if f != null:
		f.store_string(_csv)
		f.close()
		saved = "  Guardado en: " + ProjectSettings.globalize_path(path)
	var mem_note := "" if _mem_ok else "  (Memoria no disponible: esta build no es de depuración.)"
	_status.text = "Listo. Misma semilla en cada ejecución: resultados comparables." + mem_note + saved
	_run.disabled = false
	_copy.disabled = false

# ---- 1) Voraz vs Held-Karp
func _bench_hk(rng: RandomNumberGenerator) -> void:
	var g := _table("1) Voraz (vecino más cercano) vs Held-Karp · tamaño = cantidad de quesos (promedio de instancias aleatorias)",
		["Quesos", "Voraz", "Held-Karp", "Costo voraz", "Costo óptimo", "Voraz peor en", "Mem. HK (teórica)", "Observaciones"],
		"Held-Karp es O(n²·2ⁿ) en tiempo y O(n·2ⁿ) en memoria: crece exponencialmente. La memoria de Held-Karp es transitoria (se libera al terminar), por eso se da la estimación teórica de sus dos tablas dp/par (~16 B por celda).")
	for n in [4, 6, 8, 10, 12, 14]:
		await _tick("Held-Karp con %d quesos..." % n)
		var reps := 5 if n <= 8 else (2 if n <= 12 else 1)
		var tg := 0.0
		var th := 0.0
		var cg := 0.0
		var ch := 0.0
		for r in reps:
			var D := _random_matrix(rng, n + 2)
			var cs: Array[int] = []
			for i in n:
				cs.append(1 + i)
			var hk := Algos.held_karp(D, 0, cs, n + 1, Cfg.CARRY_SLOW)
			var gr := Algos.greedy(D, 0, cs, n + 1, Cfg.CARRY_SLOW)
			th += hk["usec"]
			tg += gr["usec"]
			ch += hk["cost"]
			cg += gr["cost"]
		var f := float(reps)
		var theo := 2.0 * float(1 << n) * float(n) * 16.0
		var obs := "caso normal del juego (4 a 10 quesos)" if n <= 10 else "ya se nota el crecimiento exponencial"
		_row(g, [n, _time(tg / f), _time(th / f), "%.1f s" % (cg / f), "%.1f s" % (ch / f), "+%.1f %%" % ((cg / ch - 1.0) * 100.0), "~" + _bytes(theo), obs])
	# tamaños pedidos por la guía que son imposibles para un algoritmo exponencial
	for n2 in [100, 500, 1000, 5000]:
		_row(g, [n2, "—", "inviable", "—", "—", "—", "2^%d estados" % n2, "no ejecutado: 2^%d estados, imposible en tiempo y memoria (caso extremo)" % n2])

# ---- 2) Dijkstra vs A*
func _bench_paths(rng: RandomNumberGenerator) -> void:
	var g := _table("2) Dijkstra vs A* · tamaño = celdas de la rejilla de navegación (obstáculos y terreno lento aleatorios)",
		["Celdas", "Rejilla", "Dijkstra", "A*", "Exp. Dijkstra", "Exp. A*", "Mem. Dijkstra (Δ)", "Observaciones"],
		"Cada medida es el promedio de varias parejas origen-destino alcanzables, de izquierda a derecha de la rejilla. La memoria de Dijkstra es la de sus arreglos dist y prev (8 B por celda). A* devuelve solo la ruta y su memoria interna (gs y prev) es transitoria.")
	for spec in [[100, 10, 10], [500, 25, 20], [1000, 40, 25], [5000, 100, 50]]:
		var cells: int = spec[0]
		var cols: int = spec[1]
		var rows: int = spec[2]
		await _tick("Dijkstra vs A* con %d celdas..." % cells)
		var grid := _make_grid(cols, rows, rng)
		var s0 := grid.idx(grid.nearest_free(Vector2i(0, 0)))
		var reach := grid.reachable(Vector2i(s0 % cols, s0 / cols))
		var left: Array[int] = []
		var right: Array[int] = []
		for i in cols * rows:
			if reach[i] == 1:
				if (i % cols) < cols / 3:
					left.append(i)
				elif (i % cols) >= (cols * 2) / 3:
					right.append(i)
		if left.is_empty() or right.is_empty():
			left = [s0]
			right = [s0]
		var reps := 30 if cells <= 500 else (12 if cells <= 1000 else 5)
		var td := 0.0
		var ta := 0.0
		var nd := 0.0
		var na := 0.0
		var mem := "n/d"
		for r in reps:
			var a: int = left[rng.randi() % left.size()]
			var b: int = right[rng.randi() % right.size()]
			var m0 := _mem()
			var t0 := Time.get_ticks_usec()
			var res := Pathing.dijkstra(grid, a)
			td += Time.get_ticks_usec() - t0
			if r == 0:
				mem = _mem_since(m0)   # res sigue vivo aqui
			nd += Pathing.last_expanded
			t0 = Time.get_ticks_usec()
			Pathing.astar(grid, a, b, true)
			ta += Time.get_ticks_usec() - t0
			na += Pathing.last_expanded
			res = {}
		var f := float(reps)
		var speed := (td / f) / maxf(ta / f, 1.0)
		var obs := "A* %.1f× más rápido y explora %.0f %% de las celdas de Dijkstra" % [speed, 100.0 * na / maxf(nd, 1.0)]
		_row(g, [cells, "%d×%d" % [cols, rows], _time(td / f), _time(ta / f), "%.0f" % (nd / f), "%.0f" % (na / f), mem, obs])

func _make_grid(cols: int, rows: int, rng: RandomNumberGenerator) -> NavGrid:
	var g := NavGrid.new()
	g.cols = cols
	g.rows = rows
	g.solid.resize(cols * rows)
	g.solid.fill(0)
	g.cost.resize(cols * rows)
	g.cost.fill(1.0)
	var blocks := maxi(1, int(float(cols * rows) / 60.0))
	for b in blocks:
		var bw := rng.randi_range(1, maxi(2, cols / 8))
		var bh := rng.randi_range(1, maxi(2, rows / 8))
		var bx := rng.randi_range(0, cols - 1)
		var by := rng.randi_range(0, rows - 1)
		for y in range(by, mini(by + bh, rows)):
			for x in range(bx, mini(bx + bw, cols)):
				g.solid[y * cols + x] = 1
	for i in int(float(cols * rows) / 12.0):
		g.cost[rng.randi_range(0, cols * rows - 1)] = Cfg.DIRT_COST
	return g

# ---- 3) Floyd-Warshall
func _bench_floyd(rng: RandomNumberGenerator) -> void:
	var g := _table("3) Floyd-Warshall · tamaño = nodos del grafo (puntos clave: inicio, quesos, casita y agujeros)",
		["Nodos", "Tiempo", "Memoria", "Origen del dato", "Observaciones"],
		"O(V³) en tiempo y O(V²) en memoria. En el juego V ≈ 20 a 30. Los tamaños grandes no se ejecutan: se extrapolan con V³ (tiempo) y V² (memoria) a partir de la última medición real.")
	var base_t := 0.0
	var base_m := 0.0
	var base_n := 0
	for n in [100, 200]:
		await _tick("Floyd-Warshall con %d nodos..." % n)
		var W := _random_graph(rng, n)
		var m0 := _mem()
		var fw := Algos.floyd(W)
		var mem_b := float(maxi(_mem() - m0, 0)) if _mem_ok else 0.0
		var us := float(fw["usec"])
		fw = {}
		_row(g, [n, _time(us), _bytes(mem_b) if _mem_ok else "n/d", "medido", "resultado: matrices de distancias y de siguiente nodo"])
		base_t = us
		base_m = mem_b
		base_n = n
	for n2 in [500, 1000, 5000]:
		var k := float(n2) / float(base_n)
		var est_t := base_t * k * k * k
		var est_m := base_m * k * k
		var obs := "extrapolado desde n=%d" % base_n
		if est_t > 3600000000.0 or est_m > 4.0e9:
			obs += "; inviable en este programa (demasiado tiempo o memoria)"
		_row(g, [n2, "≈ " + _time(est_t), ("≈ " + _bytes(est_m)) if _mem_ok else "n/d", "estimado", obs])

func _random_graph(rng: RandomNumberGenerator, n: int) -> Array:
	var W: Array = []
	for i in n:
		var row: Array = []
		row.resize(n)
		for j in n:
			row[j] = Algos.INF
		W.append(row)
	for i in n:
		for j in n:
			if i != j and rng.randf() < 0.3:
				W[i][j] = rng.randf_range(1.0, 10.0)
		W[i][(i + 1) % n] = rng.randf_range(1.0, 10.0)   # anillo: grafo conexo
	return W

# ---- 4) Solucion integrada
func _bench_planner() -> void:
	var g := _table("4) Solución integrada (Planner: Dijkstra → Floyd-Warshall → Held-Karp con capacidad) por dificultad",
		["Dificultad", "Puntos clave", "Quesos", "Dijkstra (total)", "Floyd-W.", "Held-Karp", "Memoria (Δ)", "Observaciones"],
		"Datos reales del mapa generado con la semilla 12345. Dijkstra se ejecuta una vez por punto clave. La memoria es lo que retiene el planificador (matrices de distancias, rutas y segmentos).")
	for lv in Cfg.LEVELS.size():
		var cfg: Dictionary = Cfg.LEVELS[lv]
		await _tick("Planificador, dificultad %s..." % cfg["name"])
		var lay := RoomGen.generate(12345, cfg)
		var grid := NavGrid.build(lay, Cfg.MOUSE_R + 2.0, true)
		var pl := Planner.new()
		var m0 := _mem()
		await pl.run(get_tree(), grid, lay, func(_p: float, _t: String) -> void: pass)
		var mem := _mem_since(m0)
		var gain := (pl.greedy_time / maxf(pl.opt_time, 0.001) - 1.0) * 100.0
		_row(g, [cfg["name"], pl.m_nodes, pl.n_cheese, _time(pl.ms_dijkstra * 1000.0), _time(float(pl.us_floyd)), _time(float(pl.us_hk)), mem,
			"óptimo %.1f s · voraz %.1f s (+%.0f %%) · %d viaje(s)" % [pl.opt_time, pl.greedy_time, gain, pl.opt_trips.size()]])

# ------------------------------------------------------------------ datos de prueba
func _random_matrix(rng: RandomNumberGenerator, n: int) -> Array:
	var pts: Array[Vector2] = []
	for i in n:
		pts.append(Vector2(rng.randf_range(60, Cfg.ROOM_SIZE.x - 60), rng.randf_range(60, Cfg.ROOM_SIZE.y - 60)))
	var D: Array = []
	for i in n:
		var row: Array = []
		for j in n:
			row.append(pts[i].distance_to(pts[j]) / Cfg.MOUSE_SPEED)
		D.append(row)
	return D
