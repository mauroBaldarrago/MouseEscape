extends RefCounted
class_name GridNode

var position: Vector2i
var terrain_cost: float = 1.0
var blocked: bool = false
var cheese: bool = false
var hole_id: int = -1
var is_home: bool = false

func _init(p: Vector2i = Vector2i.ZERO) -> void:
    position = p
