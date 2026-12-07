class_name RoomData
extends RefCounted
## Colores de los pares de agujeros y utilidades. El diseño del cuarto lo genera RoomGen en cada partida.

const PAIR_COLORS := [
	Color(0.95, 0.35, 0.35), Color(0.35, 0.65, 0.95), Color(0.45, 0.85, 0.45),
	Color(0.95, 0.75, 0.25), Color(0.75, 0.5, 0.95),
]

static func pair_of(i: int) -> int:
	return i ^ 1
