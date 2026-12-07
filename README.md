# Mouse Escape (Godot 4.7.2)

Abrir `project.godot` con Godot 4.7.2 y pulsar F5. Escena principal: `scenes/MainMenu.tscn`.
Renderer: Compatibility (ligero). Todo el arte se dibuja por código: no hay assets que importar.

## Estructura
- `scripts/Game.gd` (autoload): tema, pantalla de carga, guardado de estrellas.
- `scripts/Cfg.gd`, `RoomGen.gd` (generador aleatorio), `RoomLayout.gd`, `RoomData.gd`: cuarto aleatorio, muebles, agujeros.
- `scripts/NavGrid.gd`, `MinHeap.gd`, `Pathing.gd` (Dijkstra, A*), `Algos.gd` (Floyd-Warshall, Held-Karp (con capacidad), voraz), `Planner.gd` (ruta óptima por partida).
- `scripts/Level.gd`: partida (movimiento, colisiones, cámara, gato, resultados). `Hud.gd`, `Widgets.gd`: interfaz y minimapa.
- `scripts/Lab.gd`: laboratorio de comparaciones (Voraz vs Held-Karp, Dijkstra vs A*).

## Novedades
- HUD nuevo: barra de mochila (capacidad), barra de casita, barra de tiempo, barra de refugio, estrellas posibles y avisos animados.
- Terreno: muros con puertas, columnas, tuberías rotas con corriente de agua (`WaterStream.gd`), suciedad (frena), mesas/camas pasables (`UnderFurniture.gd`).
- Refugios: 3 s máximo en zonas seguras o bajo muebles, y solo corre si el gato está cerca (`Cfg.SHELTER_CAT_R`); luego el gato te saca (-1 vida, -1 estrella).
- Casita: refugio total. El gato se retira (`CatActor.set_retreat`) y no puede entrar en `Cfg.HOME_BAN_R`.
- HUD superior translúcido (`Hud._glass`).
- Agujeros: cada par está a distancia limitada y recargan `Cfg.HOLE_COOLDOWN` s.
