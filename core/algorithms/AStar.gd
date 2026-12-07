extends RefCounted
class_name AStarPath
## A* sobre una malla interna. La malla nunca se dibuja.
static func find_path(start: Vector2i, goal: Vector2i, cols: int, rows: int, blocked: Dictionary) -> Array[Vector2i]:
    var open: Array = [{"p": start, "f": _h(start, goal)}]
    var came := {}
    var g := {start: 0.0}
    var closed := {}
    while not open.is_empty():
        open.sort_custom(func(a, b): return a.f < b.f)
        var current: Vector2i = open.pop_front().p
        if closed.has(current): continue
        closed[current] = true
        if current == goal:
            var path: Array[Vector2i] = [current]
            while came.has(current):
                current = came[current]
                path.push_front(current)
            return path
        for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
            var n: Vector2i = current + d
            if n.x < 0 or n.y < 0 or n.x >= cols or n.y >= rows or blocked.has(n) or closed.has(n): continue
            var ng: float = g[current] + 1.0
            if ng < g.get(n, INF):
                g[n] = ng
                came[n] = current
                open.append({"p": n, "f": ng + _h(n, goal)})
    return []
static func _h(a: Vector2i, b: Vector2i) -> float:
    return abs(a.x-b.x) + abs(a.y-b.y)
