extends Control

const TEXT := """OBJETIVO
Eres un ratón en un cuarto de la casa. Recoge los quesos, llévalos a la casita y evita al gato.

CONTROLES
WASD o flechas: moverte      E o Espacio: entrar a un agujero
+/- o rueda del ratón: zoom      M: minimapa      Esc: pausa

QUESOS Y MOCHILA
Cada queso tiene una insignia redonda con su peso: verde = 1, naranja = 2, rojo = 3. Si con tu carga actual no cabe, la insignia se pone gris con una X.
La barra MOCHILA muestra tu capacidad (máximo 5) y la barra CASITA qué tan llena está de quesos. Cada unidad de peso que cargas te frena un 5 %.

TERRENO
- Alfombra: te frena un poco.
- Suciedad (charcos marrones): vas a la mitad de velocidad.
- Tubería rota (agua azul que sale de la pared): la corriente te arrastra en su dirección. A favor vas más rápido, en contra más lento. ¡Al gato no le gusta mojarse y se frena!
- Muros y columnas: no se atraviesan. Algunos tabiques tienen una puerta; el gato rodea todo con A*, así que no te acorrales.
- Mesa, mesa de comedor, escritorio y cama: puedes pasar por debajo (se vuelven translúcidos). El gato no.

REFUGIOS
Los agujeros del mismo color están conectados: entras por uno y sales por el otro (recargan unos segundos y los dos agujeros de un par están cerca). Alrededor de cada agujero hay una zona segura (círculo punteado) donde el gato no entra.
La CASITA es un refugio total: al entrar el gato no puede atraparte, se aleja y no se acerca mientras estés dentro; ahí puedes esconderte todo el tiempo que quieras (el reloj sigue corriendo).
Ojo: en una zona segura o bajo un mueble solo aguantas 3 segundos seguidos, pero la cuenta solo corre si el gato anda cerca; si está lejos estás a salvo y la barra se recupera. Cuando corre, la barra de refugio se vacía; si llega a cero el gato te saca, pierdes los quesos que cargabas, una vida y una estrella posible. Fuera del refugio la barra se recarga.

GATO
Te predice (apunta a donde vas), rodea muros, se abalanza cuando está cerca y, si te pierde, rastrea tu última posición y vigila la casita y los quesos que faltan.

CÓMO SE CALIFICA
Al iniciar la partida el juego calcula la mejor ruta posible, con varios viajes y atajos:
  Dijkstra (tiempos entre puntos clave)  >  Floyd-Warshall (mejor camino con túneles)  >  Held-Karp con capacidad (mejor orden y reparto de viajes).
Al terminar se compara tu tiempo con el óptimo:
  3 estrellas: 80 % o más      2 estrellas: 55 % o más      1 estrella: completar el nivel
Cada vez que te atrapan se pierde una estrella posible. Podrás ver la ruta óptima (verde) frente a la tuya (naranja)."""

func _ready() -> void:
	theme = Game.theme_main
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.09, 0.15)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var p := PanelContainer.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.offset_left = 90
	p.offset_right = -90
	p.offset_top = 36
	p.offset_bottom = -36
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var t := Game.label("Cómo jugar", 38, Color(1.0, 0.86, 0.3))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var l := Game.label(TEXT, 19)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(700, 0)
	sc.add_child(l)
	var b := Game.button("Volver", func(): Game.go_to("res://scenes/MainMenu.tscn"), Vector2(200, 50))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
