extends RefCounted
class_name QuickSort

static func sort(values: Array) -> Array:
    var result := values.duplicate()
    _quick(result, 0, result.size() - 1)
    return result

static func _quick(a: Array, low: int, high: int) -> void:
    if low >= high: return
    var pivot = a[(low + high) / 2]
    var i := low
    var j := high
    while i <= j:
        while a[i] < pivot: i += 1
        while a[j] > pivot: j -= 1
        if i <= j:
            var temp = a[i]; a[i] = a[j]; a[j] = temp
            i += 1; j -= 1
    if low < j: _quick(a, low, j)
    if i < high: _quick(a, i, high)
