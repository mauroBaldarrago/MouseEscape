extends RefCounted
class_name MapGeneratorCSP

static func generate(width: int = 20, height: int = 12, cheese_count: int = 5, obstacle_rate: float = 0.13, seed_value: int = 0) -> Dictionary:
    if seed_value != 0:
        seed(seed_value)
    var graph := Graph.new(width, height)
    var home := Vector2i(1, height - 2)
    var mouse := Vector2i(1, 1)
    var reserved := [home, mouse]
    # Obstáculos aleatorios, evitando bloquear posiciones iniciales.
    for y in range(1, height - 1):
        for x in range(1, width - 1):
            var p := Vector2i(x, y)
            if reserved.has(p):
                continue
            if randf() < obstacle_rate:
                graph.get_node(p).blocked = true
    # Garantiza conectividad: si no hay camino, se limpia el mapa y se reintenta.
    if not BFS.reachable(graph, mouse, home):
        for node in graph.nodes:
            node.blocked = false
    graph.get_node(home).is_home = true
    var cheeses: Array[Vector2i] = []
    var attempts := 0
    while cheeses.size() < cheese_count and attempts < width * height * 4:
        attempts += 1
        var p := Vector2i(randi_range(1, width - 2), randi_range(1, height - 2))
        if graph.is_walkable(p) and p != home and p != mouse and not cheeses.has(p):
            cheeses.append(p)
            graph.get_node(p).cheese = true
    return {"graph": graph, "home": home, "mouse": mouse, "cheeses": cheeses}
