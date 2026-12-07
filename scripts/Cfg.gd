class_name Cfg
extends RefCounted
## Constantes globales del juego.

const ROOM_SIZE := Vector2(2400, 1440)
const WALL := 40.0
const CELL := 24
const COLS := 100
const ROWS := 60

const MOUSE_R := 11.0
const CAT_R := 26.0
const CAT_DRAW := 1.4
const MOUSE_SPEED := 250.0
const CARRY_SLOW := 0.05      # cada unidad de peso cargada resta 5 % de velocidad
const CAP := 5                # peso máximo que el ratón puede cargar
const RUG_COST := 1.6         # la alfombra frena (coste 1.6x)
const TUNNEL_TIME := 1.2      # segundos escondido al usar un agujero
const HOLE_USE_R := 44.0
const HOLE_SAFE_R := 90.0     # el gato no entra en este radio
const HOME_R := 58.0
const CHEESE_R := 30.0
const HOME_DWELL := 0.4       # segundos dentro de la casita antes de que el gato se retire
const HOME_BAN_R := 240.0     # mientras estas en casa, el gato no entra en este radio alrededor de ella

# --- refugios (agujeros y muebles) ---
const SHELTER_TIME := 3.0     # segundos que aguantas escondido antes de que el gato te saque
const SHELTER_REGEN := 0.7    # recarga (por segundo) cuando sales del refugio
const SHELTER_CAT_R := 420.0  # el contador de refugio solo corre si el gato esta a menos de esta distancia
const SHELTER_FAR_REGEN := 0.5 # si el gato esta lejos, el aguante se recupera estando escondido
const HOLE_COOLDOWN := 2.2    # espera entre un túnel y el siguiente (evita abusar)
const HOLE_PAIR_MIN := 380.0  # los dos agujeros de un par deben estar cerca...
const HOLE_PAIR_MAX := 900.0  # ...pero no en extremos opuestos del mapa

# --- superficies ---
const DIRT_COST := 2.0        # la suciedad frena a la mitad
const WATER_PUSH := 150.0     # tuberia rota: la corriente empuja al raton en su direccion (px/s)
const CAT_WATER_SLOW := 0.55  # al gato no le gusta el agua: va mas lento dentro del charco

const STAR3 := 0.80
const STAR2 := 0.55

## Dificultades: todo el mapa (muebles, alfombra, agujeros, casita, quesos y pesos) se genera al azar en cada partida.
const LEVELS := [
	{"name": "Fácil", "min_ch": 4, "max_ch": 5, "pairs": 3, "cat_speed": 150.0, "lives": 3,
	 "walls": 2, "pillars": 1, "dirt": 2, "leaks": 1, "desc": "4 a 5 quesos. Gato algo lento."},
	{"name": "Normal", "min_ch": 6, "max_ch": 8, "pairs": 4, "cat_speed": 190.0, "lives": 3,
	 "walls": 3, "pillars": 2, "dirt": 3, "leaks": 2, "desc": "6 a 8 quesos. El gato te persigue."},
	{"name": "Difícil", "min_ch": 9, "max_ch": 10, "pairs": 5, "cat_speed": 225.0, "lives": 3,
	 "walls": 4, "pillars": 3, "dirt": 4, "leaks": 2, "desc": "9 a 10 quesos. Casi tan rápido como tú."},
]
