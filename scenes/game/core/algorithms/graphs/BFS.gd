extends RefCounted
class_name BFS

static func run(graph: Graph, start: Vector2i) -> Array[Vector2i]:
    var visited: Array[Vector2i] = []
    if not graph.is_walkable(start):
        return visited
    var queue: Array[Vector2i] = [start]
    var seen := {start: true}
    while not queue.is_empty():
        var current = queue.pop_front()
        visited.append(current)
        for next in graph.neighbors(current):
            if not seen.has(next):
                seen[next] = true
                queue.append(next)
    return visited

static func reachable(graph: Graph, start: Vector2i, goal: Vector2i) -> bool:
    return run(graph, start).has(goal)
