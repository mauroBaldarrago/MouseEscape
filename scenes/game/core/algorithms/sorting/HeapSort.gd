extends RefCounted
class_name HeapSort

static func sort(values: Array) -> Array:
    var a := values.duplicate()
    var n := a.size()
    for i in range(n / 2 - 1, -1, -1):
        _sift_down(a, n, i)
    for end in range(n - 1, 0, -1):
        var temp = a[0]; a[0] = a[end]; a[end] = temp
        _sift_down(a, end, 0)
    return a

static func _sift_down(a: Array, size: int, root: int) -> void:
    var largest := root
    while true:
        var left := 2 * largest + 1
        var right := left + 1
        var candidate := largest
        if left < size and a[left] > a[candidate]: candidate = left
        if right < size and a[right] > a[candidate]: candidate = right
        if candidate == largest: return
        var temp = a[largest]; a[largest] = a[candidate]; a[candidate] = temp
        largest = candidate
