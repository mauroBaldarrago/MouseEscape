extends RefCounted
class_name MergeSort

static func sort(values: Array) -> Array:
    if values.size() <= 1:
        return values.duplicate()
    var middle := values.size() / 2
    return _merge(sort(values.slice(0, middle)), sort(values.slice(middle)))

static func _merge(left: Array, right: Array) -> Array:
    var result: Array = []
    var i := 0
    var j := 0
    while i < left.size() and j < right.size():
        if left[i] <= right[j]:
            result.append(left[i]); i += 1
        else:
            result.append(right[j]); j += 1
    while i < left.size(): result.append(left[i]); i += 1
    while j < right.size(): result.append(right[j]); j += 1
    return result
