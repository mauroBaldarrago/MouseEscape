# Mouse Escape Continuous v2 (Godot 4.7.2)

## Importación
1. Descomprime el ZIP.
2. En Godot 4.7.2 elige Importar y selecciona `project.godot`.
3. Ejecuta con F6 o F5.

## Controles
- WASD / flechas: mover el ratón.
- ESPACIO: entrar/salir del túnel (al entrar, espera 2 segundos y aparece en el agujero emparejado).
- P: pausar.
- R: generar otro mapa.

## Mecánicas de esta versión
- Mundo 2D continuo, sin cuadrícula visible (la malla interna solo se usa para A*).
- Seguimiento de cámara inicializado antes del primer dibujo y suavizado.
- Obstáculos separados durante la generación y colisión circular por tronco/roca.
- Doce quesos recolectables, contador de carga, entrega en la casita y reducción de velocidad al cargar.
- Diez agujeros organizados en cinco pares de túneles fijos.
- Escondite temporal de dos segundos; el gato persigue la última posición conocida y luego patrulla.
- Minimapa y HUD.

## Arquitectura
- `core/`: lógica y estructuras puras (RefCounted).
- `scenes/`: representación y control visual.
- `autoload/`: estado global y mediciones.
- `assets/sprites/`: sprites PNG de apoyo.

## Algoritmos incluidos
- BFS y DFS.
- Dijkstra.
- A* para la persecución en el mapa continuo (malla invisible), con heap binario.
- Greedy para sugerir el refugio pendiente más cercano.
- Floyd-Warshall para distancias entre puntos de interés.
- Held-Karp para ordenar visitas de hasta 15 puntos.
- Mochila 0/1 para seleccionar objetos según capacidad.
- MergeSort, QuickSort y HeapSort.
- Generador aleatorio con validación básica (todavía no es un CSP completo).

## Limitaciones pendientes
Esta versión es una iteración de corrección y jugabilidad. Aún faltan Minimax con y sin poda alfa-beta, D* Lite y un generador CSP auténtico con backtracking, restricciones y poda. También falta integrar todos los algoritmos en una pantalla experimental y generar tablas comparativas reproducibles. Held-Karp tiene límite práctico de 15 puntos por su complejidad exponencial.
