extends RefCounted
class_name HeldKarp

## TSP exacto para un máximo recomendado de 15 puntos de interés.
## distances[i][j] es el costo de ir de i a j; el índice 0 es el inicio/casita.
static func solve(distances: Array) -> Dictionary:
    var n := distances.size()
    if n <= 1:
        return {"cost": 0.0, "path": [0]}
    if n > 15:
        return {"cost": INF, "path": [], "error": "Held-Karp limitado a 15 puntos para evitar explosión de memoria"}
    var dp := {}
    var parent := {}
    for j in range(1, n):
        var mask := 1 << (j - 1)
        dp[Vector2i(mask, j)] = float(distances[0][j])
        parent[Vector2i(mask, j)] = 0
    for mask in range(1, 1 << (n - 1)):
        for j in range(1, n):
            if (mask & (1 << (j - 1))) == 0:
                continue
            var previous_mask := mask ^ (1 << (j - 1))
            if previous_mask == 0:
                continue
            var best := INF
            var best_prev := -1
            for k in range(1, n):
                if (previous_mask & (1 << (k - 1))) == 0:
                    continue
                var key := Vector2i(previous_mask, k)
                if not dp.has(key):
                    continue
                var candidate: float = float(dp[key]) + float(distances[k][j])
                if candidate < best:
                    best = candidate
                    best_prev = k
            if best_prev >= 0:
                dp[Vector2i(mask, j)] = best
                parent[Vector2i(mask, j)] = best_prev
    var full_mask := (1 << (n - 1)) - 1
    var best_cost := INF
    var last := -1
    for j in range(1, n):
        var key := Vector2i(full_mask, j)
        if dp.has(key) and float(dp[key]) < best_cost:
            best_cost = dp[key]
            last = j
    if last < 0:
        return {"cost": INF, "path": []}
    var path: Array[int] = []
    var mask := full_mask
    var current := last
    while current != 0:
        path.push_front(current)
        var previous: int = parent.get(Vector2i(mask, current), 0)
        mask = mask ^ (1 << (current - 1))
        current = previous
    path.push_front(0)
    return {"cost": best_cost, "path": path}
