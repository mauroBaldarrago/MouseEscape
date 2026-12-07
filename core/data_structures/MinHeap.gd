extends RefCounted
class_name MinHeap

var data: Array = []

func is_empty() -> bool:
    return data.is_empty()

func push(priority: float, value: Vector2i) -> void:
    data.append({"priority": priority, "value": value})
    var i := data.size() - 1
    while i > 0:
        var parent := floori((i - 1) / 2.0)
        if data[parent].priority <= data[i].priority:
            break
        var tmp = data[parent]
        data[parent] = data[i]
        data[i] = tmp
        i = parent

func pop() -> Dictionary:
    if data.is_empty():
        return {}
    var result: Dictionary = data[0]
    var last = data.pop_back()
    if not data.is_empty():
        data[0] = last
        var i := 0
        while true:
            var left := i * 2 + 1
            var right := left + 1
            var smallest := i
            if left < data.size() and data[left].priority < data[smallest].priority:
                smallest = left
            if right < data.size() and data[right].priority < data[smallest].priority:
                smallest = right
            if smallest == i:
                break
            var tmp = data[i]
            data[i] = data[smallest]
            data[smallest] = tmp
            i = smallest
    return result
