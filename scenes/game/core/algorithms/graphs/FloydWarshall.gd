extends RefCounted
class_name FloydWarshall

## Recibe una matriz de costos (INF para aristas inexistentes).
static func solve(distances: Array) -> Array:
    var d := distances.duplicate(true)
    var n := d.size()
    for k in range(n):
        for i in range(n):
            for j in range(n):
                if float(d[i][k]) < INF and float(d[k][j]) < INF:
                    var candidate: float = float(d[i][k]) + float(d[k][j])
                    if candidate < float(d[i][j]):
                        d[i][j] = candidate
    return d
