extends Node
func measure(task: Callable) -> Dictionary:
    var before := OS.get_static_memory_usage()
    var start := Time.get_ticks_usec()
    var result = task.call()
    return {"result": result, "time_usec": Time.get_ticks_usec() - start,
        "memory_delta_bytes": max(0, OS.get_static_memory_usage() - before)}
