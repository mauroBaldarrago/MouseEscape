class_name Planner
extends RefCounted
## Planificador de la ruta óptima de cada partida:
## Dijkstra desde cada punto clave -> Floyd-Warshall (con túneles) -> Held-Karp.

var keys: Array[Vector2] = []
var n_cheese := 0
var W: Array = []
var tun: Array = []
var D: Array = []
var nxt: Array = []

var opt_time := 0.0
var opt_order: Array[int] = []
var opt_trips: Array = []     # viajes: cada uno es una lista de índices de queso
var greedy_trips: Array = []
var opt_segments: Array = []   # [{pts: PackedVector2Array, tunnel: bool}]
var opt_tunnels := 0
var greedy_time := 0.0
var greedy_order: Array[int] = []
var ms_dijkstra := 0.0
var us_floyd := 0
var us_hk := 0
var us_greedy := 0
var m_nodes := 0

## Llamar con await. on_progress(p: float, texto: String)
func run(tree: SceneTree, g: NavGrid, lay: RoomLayout, on_progress: Callable) -> void:
	var start := lay.start
	var cheeses := lay.cheese_pos
	var home := lay.home
	var holes := lay.holes
	n_cheese = cheeses.size()
	keys.clear()
	keys.append(start)
	for c in cheeses:
		keys.append(c)
	keys.append(home)
	for h in holes:
		keys.append(h)
	var m := keys.size()
	m_nodes = m
	var home_i := n_cheese + 1
	var kc: Array[int] = []
	for p in keys:
		kc.append(g.idx(g.nearest_free(g.cell_of(p))))

	# 1) Dijkstra desde cada punto clave
	W.clear()
	tun.clear()
	var prevs: Array = []
	var spent := 0
	for i in m:
		var t1 := Time.get_ticks_usec()
		var r := Pathing.dijkstra(g, kc[i])
		spent += Time.get_ticks_usec() - t1
		var dist: PackedFloat32Array = r["dist"]
		prevs.append(r["prev"])
		var row: Array = []
		var trow: Array = []
		for j in m:
			var dj := float(dist[kc[j]])
			row.append(dj if dj < Pathing.BIG * 0.5 else Algos.INF)
			trow.append(false)
		W.append(row)
		tun.append(trow)
		on_progress.call(float(i + 1) / float(m), "Dijkstra: tiempos desde el punto %d de %d" % [i + 1, m])
		await tree.process_frame
	ms_dijkstra = float(spent) / 1000.0

	# 2) Túneles: arista de coste TUNNEL_TIME entre agujeros emparejados
	for h in holes.size():
		var a := n_cheese + 2 + h
		var b := n_cheese + 2 + RoomData.pair_of(h)
		if Cfg.TUNNEL_TIME < float(W[a][b]):
			W[a][b] = Cfg.TUNNEL_TIME
			tun[a][b] = true

	# 3) Floyd-Warshall entre todos los puntos clave
	on_progress.call(0.0, "Floyd-Warshall: distancias mínimas con atajos")
	await tree.process_frame
	var fw := Algos.floyd(W)
	D = fw["d"]
	nxt = fw["nxt"]
	us_floyd = fw["usec"]

	# 4) Held-Karp con peso y capacidad (varios viajes) y comparación con el voraz
	on_progress.call(0.0, "Held-Karp: mejor orden y viajes de recolección")
	await tree.process_frame
	var cs: Array[int] = []
	for i in n_cheese:
		cs.append(1 + i)
	var ws: Array = lay.cheese_w
	var hk := Algos.held_karp_cap(D, 0, cs, ws, Cfg.CAP, home_i, Cfg.CARRY_SLOW)
	opt_time = hk["cost"]
	opt_trips = hk["trips"]
	opt_order.clear()
	for tr in opt_trips:
		for o in tr:
			opt_order.append(o)
	us_hk = hk["usec"]
	var gr := Algos.greedy_cap(D, 0, cs, ws, Cfg.CAP, home_i, Cfg.CARRY_SLOW)
	greedy_time = gr["cost"]
	greedy_trips = gr["trips"]
	greedy_order.clear()
	for tr in greedy_trips:
		for o in tr:
			greedy_order.append(o)
	us_greedy = gr["usec"]

	# 5) Reconstruir la ruta óptima como polilíneas para dibujarla
	var seq: Array[int] = [0]
	for tr in opt_trips:
		for o in tr:
			seq.append(1 + o)
		seq.append(home_i)
	opt_segments.clear()
	opt_tunnels = 0
	for si in range(seq.size() - 1):
		var u := seq[si]
		var goal := seq[si + 1]
		while u != goal:
			var v: int = nxt[u][goal]
			if tun[u][v]:
				opt_segments.append({"pts": PackedVector2Array([keys[u], keys[v]]), "tunnel": true})
				opt_tunnels += 1
			else:
				var cells := Pathing.reconstruct(g, prevs[u], kc[u], kc[v])
				var sm := Pathing.smooth(g, cells)
				var pts := PackedVector2Array([keys[u]])
				pts.append_array(sm)
				pts.append(keys[v])
				opt_segments.append({"pts": pts, "tunnel": false})
			u = v
	on_progress.call(1.0, "Ruta óptima lista")
	await tree.process_frame
