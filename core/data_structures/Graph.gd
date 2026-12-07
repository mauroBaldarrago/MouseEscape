extends RefCounted
class_name Graph

var width: int
var height: int
var nodes: Array = []

func _init(w: int = 20, h: int = 12) -> void:
    width = w
    height = h
    nodes.resize(width * height)
    for y in range(height):
        for x in range(width):
            nodes[index(Vector2i(x, y))] = GridNode.new(Vector2i(x, y))

func index(p: Vector2i) -> int:
    return p.y * width + p.x

func in_bounds(p: Vector2i) -> bool:
    return p.x >= 0 and p.y >= 0 and p.x < width and p.y < height

func get_node(p: Vector2i) -> GridNode:
    if not in_bounds(p):
        return null
    return nodes[index(p)]

func is_walkable(p: Vector2i) -> bool:
    var n = get_node(p)
    return n != null and not n.blocked

func neighbors(p: Vector2i) -> Array[Vector2i]:
    var result: Array[Vector2i] = []
    for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
        var q = p + d
        if is_walkable(q):
            result.append(q)
    return result

func movement_cost(p: Vector2i, carrying: int = 0) -> float:
    var n = get_node(p)
    if n == null:
        return INF
    return n.terrain_cost * (1.0 + float(carrying) * 0.12)
