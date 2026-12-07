class_name MinHeap
extends RefCounted
## Cola de prioridad (montículo binario) para Dijkstra y A*.

var _k := PackedFloat32Array()
var _v := PackedInt32Array()
var size := 0
var last_key := 0.0

func push(key: float, val: int) -> void:
	if size < _k.size():
		_k[size] = key
		_v[size] = val
	else:
		_k.append(key)
		_v.append(val)
	var i := size
	size += 1
	while i > 0:
		var p := (i - 1) >> 1
		if _k[p] <= _k[i]:
			break
		var tk := _k[p]; _k[p] = _k[i]; _k[i] = tk
		var tv := _v[p]; _v[p] = _v[i]; _v[i] = tv
		i = p

func pop() -> int:
	var top := _v[0]
	last_key = _k[0]
	size -= 1
	if size > 0:
		_k[0] = _k[size]
		_v[0] = _v[size]
		var i := 0
		while true:
			var l := 2 * i + 1
			var r := l + 1
			var m := i
			if l < size and _k[l] < _k[m]:
				m = l
			if r < size and _k[r] < _k[m]:
				m = r
			if m == i:
				break
			var tk := _k[m]; _k[m] = _k[i]; _k[i] = tk
			var tv := _v[m]; _v[m] = _v[i]; _v[i] = tv
			i = m
	return top
