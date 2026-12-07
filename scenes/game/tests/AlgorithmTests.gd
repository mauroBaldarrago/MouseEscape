extends SceneTree

func _initialize() -> void:
    var graph := Graph.new(8, 6)
    var bfs_result := BFS.run(graph, Vector2i(0, 0))
    var path := AStar.find_path(graph, Vector2i(0, 0), Vector2i(7, 5))
    print("BFS visitados: ", bfs_result.size())
    print("A* longitud: ", path.size())
    quit()
