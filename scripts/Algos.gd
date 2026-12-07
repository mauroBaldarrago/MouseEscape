class_name Algos
extends RefCounted
## Floyd-Warshall, Held-Karp (con peso de carga) y vecino más cercano (voraz).

const INF := 1.0e18

static func _popcount(m: int) -> int:
	var c := 0
	while m > 0:
		c += m & 1
		m >>= 1
	return c

## W: matriz de adyacencia (INF si no hay arista). Devuelve {d, nxt, usec}
static func floyd(W: Array) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var n := W.size()
	var d: Array = []
	var nx: Array = []
	for i in n:
		d.append((W[i] as Array).duplicate())
		var row: Array = []
		row.resize(n)
		for j in n:
			row[j] = j if W[i][j] < INF else -1
		nx.append(row)
		d[i][i] = 0.0
		nx[i][i] = i
	for k in n:
		for i in n:
			var dik: float = d[i][k]
			if dik >= INF:
				continue
			for j in n:
				var c: float = dik + d[k][j]
				if c < d[i][j]:
					d[i][j] = c
					nx[i][j] = nx[i][k]
	return {"d": d, "nxt": nx, "usec": Time.get_ticks_usec() - t0}

## Held-Karp: visita todas las 'cs' (índices en D) saliendo de s y terminando en e.
## slow = fracción de velocidad perdida por cada ciudad ya visitada (queso cargado).
static func held_karp(D: Array, s: int, cs: Array, e: int, slow: float) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var n := cs.size()
	var full := (1 << n) - 1
	var dp: Array = []
	var par: Array = []
	for m in (1 << n):
		var a: Array = []
		a.resize(n)
		a.fill(INF)
		dp.append(a)
		var b: Array = []
		b.resize(n)
		b.fill(-1)
		par.append(b)
	for j in n:
		dp[1 << j][j] = D[s][cs[j]]
	for m in range(1, full + 1):
		var f := maxf(1.0 - slow * float(_popcount(m)), 0.3)
		for j in n:
			if ((m >> j) & 1) == 0:
				continue
			var cur: float = dp[m][j]
			if cur >= INF:
				continue
			for q in n:
				if ((m >> q) & 1) == 1:
					continue
				var nm := m | (1 << q)
				var c: float = cur + float(D[cs[j]][cs[q]]) / f
				if c < dp[nm][q]:
					dp[nm][q] = c
					par[nm][q] = j
	var ff := maxf(1.0 - slow * float(n), 0.3)
	var best := INF
	var bj := -1
	for j in n:
		var c: float = float(dp[full][j]) + float(D[cs[j]][e]) / ff
		if c < best:
			best = c
			bj = j
	var order: Array[int] = []
	var m := full
	var j := bj
	while j != -1:
		order.append(j)
		var pj: int = par[m][j]
		m &= ~(1 << j)
		j = pj
	order.reverse()
	return {"cost": best, "order": order, "usec": Time.get_ticks_usec() - t0}

## Vecino más cercano (aproximación voraz) con la misma función de coste.
static func greedy(D: Array, s: int, cs: Array, e: int, slow: float) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var left: Array[int] = []
	for i in cs.size():
		left.append(i)
	var cur := s
	var total := 0.0
	var k := 0
	var order: Array[int] = []
	while not left.is_empty():
		var f := maxf(1.0 - slow * float(k), 0.3)
		var bi := 0
		for i in left.size():
			if D[cur][cs[left[i]]] < D[cur][cs[left[bi]]]:
				bi = i
		var pick: int = left[bi]
		total += float(D[cur][cs[pick]]) / f
		cur = cs[pick]
		order.append(pick)
		left.remove_at(bi)
		k += 1
	total += float(D[cur][e]) / maxf(1.0 - slow * float(k), 0.3)
	return {"cost": total, "order": order, "usec": Time.get_ticks_usec() - t0}

# ======================================================================
# Versión con peso y capacidad (varios viajes a la casita)
# ======================================================================

static func _factor(load: int, slow: float) -> float:
	return maxf(1.0 - slow * float(load), 0.3)

## Tabla de viajes únicos saliendo de 'origin', recogiendo un subconjunto de peso <= cap y volviendo a 'e'.
## best[m] = mínimo coste del viaje que recoge exactamente el subconjunto m (Held-Karp restringido por peso).
static func _trip_table(D: Array, origin: int, cs: Array, ws: Array, cap: int, e: int, slow: float, wsum: PackedInt32Array) -> Dictionary:
	var n := cs.size()
	var N := 1 << n
	var dp := PackedFloat64Array()
	dp.resize(N * n)
	dp.fill(INF)
	var par := PackedInt32Array()
	par.resize(N * n)
	par.fill(-1)
	var best := PackedFloat64Array()
	best.resize(N)
	best.fill(INF)
	var bl := PackedInt32Array()
	bl.resize(N)
	bl.fill(-1)
	for j in n:
		if int(ws[j]) <= cap:
			dp[(1 << j) * n + j] = float(D[origin][cs[j]])
	for m in range(1, N):
		if wsum[m] > cap:
			continue
		var f := _factor(wsum[m], slow)
		for j in n:
			if ((m >> j) & 1) == 0:
				continue
			var cur := dp[m * n + j]
			if cur >= INF:
				continue
			var c := cur + float(D[cs[j]][e]) / f
			if c < best[m]:
				best[m] = c
				bl[m] = j
			for q in n:
				if ((m >> q) & 1) == 1:
					continue
				var nm := m | (1 << q)
				if wsum[nm] > cap:
					continue
				var c2 := cur + float(D[cs[j]][cs[q]]) / f
				if c2 < dp[nm * n + q]:
					dp[nm * n + q] = c2
					par[nm * n + q] = j
	return {"best": best, "bl": bl, "par": par}

static func _trip_order(tb: Dictionary, n: int, m: int) -> Array[int]:
	var order: Array[int] = []
	var j: int = tb["bl"][m]
	var mm := m
	while j != -1:
		order.append(j)
		var pj: int = tb["par"][mm * n + j]
		mm &= ~(1 << j)
		j = pj
	order.reverse()
	return order

## Planificación óptima con capacidad: Held-Karp por viaje + partición óptima de subconjuntos en viajes.
## Devuelve {cost, trips: Array de Array[int] (índices en cs), usec}
static func held_karp_cap(D: Array, s: int, cs: Array, ws: Array, cap: int, e: int, slow: float) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var n := cs.size()
	var N := 1 << n
	var full := N - 1
	var wsum := PackedInt32Array()
	wsum.resize(N)
	for m in range(1, N):
		var low := m & -m
		var j := 0
		while (1 << j) != low:
			j += 1
		wsum[m] = wsum[m ^ low] + int(ws[j])
	var t_first := _trip_table(D, s, cs, ws, cap, e, slow, wsum)
	var t_home := _trip_table(D, e, cs, ws, cap, e, slow, wsum)
	var th_best: PackedFloat64Array = t_home["best"]
	# g[m]: coste mínimo de recoger m con viajes que salen de la casita
	var g := PackedFloat64Array()
	g.resize(N)
	g.fill(INF)
	g[0] = 0.0
	var gs := PackedInt32Array()
	gs.resize(N)
	for m in range(1, N):
		var low2 := m & -m
		var sub := m
		while sub > 0:
			if (sub & low2) != 0 and th_best[sub] < INF and g[m ^ sub] < INF:
				var c := g[m ^ sub] + th_best[sub]
				if c < g[m]:
					g[m] = c
					gs[m] = sub
			sub = (sub - 1) & m
	var tf_best: PackedFloat64Array = t_first["best"]
	var best := INF
	var bt := 0
	for t in range(1, N):
		if tf_best[t] < INF and g[full ^ t] < INF:
			var c3 := tf_best[t] + g[full ^ t]
			if c3 < best:
				best = c3
				bt = t
	var trips: Array = []
	if bt != 0:
		trips.append(_trip_order(t_first, n, bt))
		var rem := full ^ bt
		while rem != 0:
			var sb := gs[rem]
			trips.append(_trip_order(t_home, n, sb))
			rem ^= sb
	return {"cost": best, "trips": trips, "usec": Time.get_ticks_usec() - t0}

## Voraz con capacidad: vecino más cercano que aún quepa; si ninguno cabe, vuelve a casa.
static func greedy_cap(D: Array, s: int, cs: Array, ws: Array, cap: int, e: int, slow: float) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var left: Array[int] = []
	for i in cs.size():
		left.append(i)
	var cur := s
	var load := 0
	var total := 0.0
	var trips: Array = []
	var trip: Array[int] = []
	while not left.is_empty():
		var bi := -1
		for i in left.size():
			if load + int(ws[left[i]]) > cap:
				continue
			if bi == -1 or D[cur][cs[left[i]]] < D[cur][cs[left[bi]]]:
				bi = i
		if bi == -1:
			total += float(D[cur][e]) / _factor(load, slow)
			cur = e
			load = 0
			trips.append(trip)
			trip = []
			continue
		var pick: int = left[bi]
		total += float(D[cur][cs[pick]]) / _factor(load, slow)
		cur = cs[pick]
		load += int(ws[pick])
		trip.append(pick)
		left.remove_at(bi)
	total += float(D[cur][e]) / _factor(load, slow)
	trips.append(trip)
	return {"cost": total, "trips": trips, "usec": Time.get_ticks_usec() - t0}
