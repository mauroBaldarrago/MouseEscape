extends RefCounted
class_name GreedyTarget
static func nearest(position: Vector2, targets: Array) -> Dictionary:
    var best := {}
    var distance := INF
    for t in targets:
        if t.visited: continue
        var d: float = position.distance_to(t.position)
        if d < distance:
            distance = d
            best = t
    return best
