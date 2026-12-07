extends RefCounted
class_name Dijkstra

static func find_path(graph: Graph, start: Vector2i, goal: Vector2i, carrying: int = 0) -> Array[Vector2i]:
    var heap := MinHeap.new()
    var distance := {start: 0.0}
    var previous := {}
    heap.push(0.0, start)
    while not heap.is_empty():
        var item = heap.pop()
        var current: Vector2i = item.value
        if current == goal:
            return _reconstruct(previous, current)
        if item.priority > distance.get(current, INF):
            continue
        for next in graph.neighbors(current):
            var candidate: float = distance[current] + graph.movement_cost(next, carrying)
            if candidate < distance.get(next, INF):
                distance[next] = candidate
                previous[next] = current
                heap.push(candidate, next)
    return []

static func _reconstruct(previous: Dictionary, current: Vector2i) -> Array[Vector2i]:
    var path: Array[Vector2i] = [current]
    while previous.has(current):
        current = previous[current]
        path.push_front(current)
    return path
