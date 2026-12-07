extends RefCounted
class_name DFS

static func run(graph: Graph, start: Vector2i) -> Array[Vector2i]:
    var visited: Array[Vector2i] = []
    var stack: Array[Vector2i] = [start]
    var seen := {}
    while not stack.is_empty():
        var current = stack.pop_back()
        if seen.has(current) or not graph.is_walkable(current):
            continue
        seen[current] = true
        visited.append(current)
        for next in graph.neighbors(current):
            if not seen.has(next):
                stack.append(next)
    return visited
