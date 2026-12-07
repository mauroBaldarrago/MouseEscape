extends RefCounted
class_name GreedyBaseline

## Baseline: elige el queso más cercano por distancia Manhattan.
static func choose_cheese(mouse: Vector2i, cheeses: Array[Vector2i]) -> Vector2i:
    var best := Vector2i(-1, -1)
    var best_distance := INF
    for cheese in cheeses:
        var d := abs(mouse.x - cheese.x) + abs(mouse.y - cheese.y)
        if d < best_distance:
            best_distance = d
            best = cheese
    return best
