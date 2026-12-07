extends RefCounted
class_name Knapsack01

## items: Array de diccionarios {weight, value, id}; capacidad entera.
static func solve(items: Array, capacity: int) -> Dictionary:
    var n := items.size()
    var dp: Array = []
    for i in range(n + 1):
        dp.append(PackedInt32Array())
        dp[i].resize(capacity + 1)
    for i in range(1, n + 1):
        var weight := int(items[i - 1].weight)
        var value := int(items[i - 1].value)
        for c in range(capacity + 1):
            dp[i][c] = dp[i - 1][c]
            if weight <= c:
                dp[i][c] = maxi(dp[i][c], dp[i - 1][c - weight] + value)
    var selected: Array[int] = []
    var remaining := capacity
    for i in range(n, 0, -1):
        if dp[i][remaining] != dp[i - 1][remaining]:
            selected.push_front(i - 1)
            remaining -= int(items[i - 1].weight)
    return {"value": dp[n][capacity], "selected_indices": selected}
