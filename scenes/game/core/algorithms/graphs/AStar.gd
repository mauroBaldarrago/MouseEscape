extends RefCounted
class_name AStar

static func heuristic(a: Vector2i, b: Vector2i) -> float:
    return abs(a.x - b.x) + abs(a.y - b.y)

static func find_path(graph: Graph, start: Vector2i, goal: Vector2i, carrying: int = 0) -> Array[Vector2i]:
    var heap := MinHeap.new()
    var g_score := {start: 0.0}
    var previous := {}
    heap.push(heuristic(start, goal), start)
    while not heap.is_empty():
        var item = heap.pop()
        var current: Vector2i = item.value
        if current == goal:
            return _reconstruct(previous, current)
        for next in graph.neighbors(current):
            var tentative: float = g_score[current] + graph.movement_cost(next, carrying)
            if tentative < g_score.get(next, INF):
                g_score[next] = tentative
                previous[next] = current
                heap.push(tentative + heuristic(next, goal), next)
    return []

static func _reconstruct(previous: Dictionary, current: Vector2i) -> Array[Vector2i]:
    var path: Array[Vector2i] = [current]
    while previous.has(current):
        current = previous[current]
        path.push_front(current)
    return path
