class_name CatActor
extends Node2D
## Gato: A* sobre una rejilla que excluye las zonas seguras de los agujeros.
## Inteligencia: predice hacia dónde corre el ratón, rodea muros, se abalanza de cerca,
## al perderte rastrea la última posición y luego patrulla los puntos calientes (casita y quesos que faltan).
## Si te quedas demasiado en un refugio (alert), cambia a la rejilla sin zonas seguras y va a por ti.

var grid: NavGrid          # rejilla con zonas seguras de agujeros
var open_grid: NavGrid     # rejilla sin zonas seguras (modo alerta)
var ban_grid: NavGrid      # rejilla con la casita vedada (el raton esta en casa: el gato se retira)
var retreat := false
var retreat_home := Vector2.ZERO
var speed := 120.0
var speed_mult := 1.0      # el hielo lo frena
var chasing := false
var alert := false
var path := PackedVector2Array()
var path_i := 0
var lost_t := 0.0
var last_known := Vector2.ZERO
var repath_t := 0.0
var angle := 0.0
var spawn := Vector2.ZERO
var hot_spots: Array[Vector2] = []
var search_t := 0.0
var _t := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()

func reset() -> void:
	position = spawn
	path = PackedVector2Array()
	path_i = 0
	chasing = false
	alert = false
	retreat = false
	lost_t = 2.0
	search_t = 0.0

func _process(delta: float) -> void:
	_t += delta
	rotation = lerp_angle(rotation, angle, 1.0 - exp(-12.0 * delta))
	queue_redraw()

func _draw() -> void:
	# el nodo rota; dibujamos con ángulo 0
	Art.draw_cat(self, Vector2.ZERO, 0.0, _t, chasing, Cfg.CAT_DRAW)

func _active_grid() -> NavGrid:
	if retreat and ban_grid != null:
		return ban_grid
	return open_grid if (alert and open_grid != null) else grid

## El raton esta a salvo en su casita: el gato se aleja (y no vuelve a acercarse mientras siga ahi).
func set_retreat(on: bool, home_pos: Vector2) -> void:
	retreat_home = home_pos
	if on == retreat:
		return
	retreat = on
	path = PackedVector2Array()
	path_i = 0
	if on:
		chasing = false
		alert = false
		lost_t = 0.0
		_flee()

## Elige el punto del cuarto mas lejano de la casita al que pueda llegar y va hacia alli.
func _flee() -> void:
	var g := _active_grid()
	var w := Cfg.ROOM_SIZE.x
	var h := Cfg.ROOM_SIZE.y
	var cands: Array[Vector2] = [spawn, Vector2(150, 150), Vector2(w - 150, 150), Vector2(150, h - 150), Vector2(w - 150, h - 150), Vector2(w * 0.5, h * 0.5)]
	cands.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(retreat_home) > b.distance_to(retreat_home))
	for c in cands:
		if g.is_solid_at(c):
			continue
		_plan_to(c)
		if not path.is_empty():
			return

func tick(delta: float, mpos: Vector2, mouse_safe: bool, mvel: Vector2) -> void:
	# Siempre sabe dónde estás (te persigue desde el inicio), salvo si estás en el túnel o protegido.
	if retreat:
		# huye de la casita y patrulla lejos de ella mientras el raton siga dentro
		chasing = false
		lost_t = 0.0
		if path.is_empty() or path_i >= path.size():
			_pick_patrol()
		_follow(delta)
		return
	var seen := not mouse_safe
	if seen:
		lost_t = 2.0
		last_known = mpos
		search_t = 0.0
	else:
		lost_t -= delta
	chasing = lost_t > 0.0
	repath_t -= delta
	if chasing:
		if repath_t <= 0.0 or path.is_empty():
			repath_t = 0.3
			_plan_to(_predict(mpos, mvel))
	else:
		search_t += delta
		if path.is_empty() or path_i >= path.size():
			_pick_patrol()
	_follow(delta)

## Apunta a donde estará el ratón en ~0.45 s si ese punto es alcanzable en línea recta.
func _predict(mpos: Vector2, mvel: Vector2) -> Vector2:
	if mvel.length() < 20.0:
		return mpos
	var g := _active_grid()
	var p := mpos + mvel * 0.45
	p.x = clampf(p.x, Cfg.WALL + 30.0, Cfg.ROOM_SIZE.x - Cfg.WALL - 30.0)
	p.y = clampf(p.y, Cfg.WALL + 30.0, Cfg.ROOM_SIZE.y - Cfg.WALL - 30.0)
	if g.is_solid_at(p) or not g.line_clear(mpos, p):
		return mpos
	return p

func _plan_to(goal: Vector2) -> void:
	var g := _active_grid()
	var s := g.idx(g.nearest_free(g.cell_of(position)))
	var t := g.idx(g.nearest_free(g.cell_of(goal)))
	var p := Pathing.astar(g, s, t, false)
	if p.is_empty():
		return
	path = Pathing.smooth(g, p)
	path_i = 1 if path.size() > 1 else 0

func _pick_patrol() -> void:
	# primero rastrea alrededor de donde te vio por última vez; después va a los puntos calientes
	var gg := _active_grid()
	for i in 6:
		var goal: Vector2
		if retreat:
			goal = Vector2(_rng.randf_range(90, Cfg.ROOM_SIZE.x - 90), _rng.randf_range(90, Cfg.ROOM_SIZE.y - 90))
			if goal.distance_to(retreat_home) < Cfg.HOME_BAN_R + 300.0:
				continue
		elif search_t < 3.0:
			goal = last_known + Vector2(_rng.randf_range(-260.0, 260.0), _rng.randf_range(-260.0, 260.0))
		elif not hot_spots.is_empty() and _rng.randf() < 0.7:
			goal = hot_spots[_rng.randi() % hot_spots.size()] + Vector2(_rng.randf_range(-120.0, 120.0), _rng.randf_range(-120.0, 120.0))
		else:
			goal = Vector2(_rng.randf_range(90, Cfg.ROOM_SIZE.x - 90), _rng.randf_range(90, Cfg.ROOM_SIZE.y - 90))
		goal.x = clampf(goal.x, 90.0, Cfg.ROOM_SIZE.x - 90.0)
		goal.y = clampf(goal.y, 90.0, Cfg.ROOM_SIZE.y - 90.0)
		if gg.is_solid_at(goal):
			continue
		_plan_to(goal)
		if not path.is_empty():
			return

func _follow(delta: float) -> void:
	if path_i >= path.size():
		return
	var target := path[path_i]
	var to := target - position
	var pounce := 1.0
	if chasing and not alert and position.distance_to(last_known) < 260.0:
		pounce = 1.12   # se abalanza cuando está cerca
	var step := speed * speed_mult * pounce * (1.0 if (chasing or retreat) else 0.7) * delta
	if to.length() <= step:
		position = target
		path_i += 1
	else:
		position += to.normalized() * step
		angle = to.angle()
