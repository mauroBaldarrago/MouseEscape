class_name Level
extends Node2D
## Partida: carga/planificación -> briefing -> juego -> resultados -> revisión de rutas.

enum State { LOADING, BRIEFING, PLAYING, PAUSED, DONE, REVIEW }

var state := State.LOADING
var cfg: Dictionary
var layout: RoomLayout
var rng := RandomNumberGenerator.new()
var seed_value := 0
var obst: Array[Rect2] = []
var grid: NavGrid
var cat_grid: NavGrid
var plan := Planner.new()
var hud: Hud
var cam: Camera2D
var mouse: MouseActor
var cat: CatActor
var cheeses: Array[CheeseItem] = []
var cheese_pos: Array[Vector2] = []
var user_trips: Array = []
var _heavy_t := 0.0
var routes: Widgets.RouteLayer
var cat_grid_open: NavGrid
var cat_grid_ban: NavGrid     # rejilla del gato con la casita vedada
var _home_t := 0.0
var unders: Array[UnderFurniture] = []
var under_cache: Array = []
var total_w := 0
var delivered_w := 0
var shake_t := 0.0
var _hot_t := 0.0

var elapsed := 0.0
var limit := 60.0
var lives := 3
var delivered := 0
var carried_list: Array[int] = []
var collect_order: Array[int] = []
var times_caught := 0

var cam_pos := Vector2.ZERO
var zoom_cur := 1.0
var zoom_target := 1.0
var _prog := 0.0
var _last_sec := -1
var _trail_t := 0.0
var _segments: Array = []
var _cur := PackedVector2Array()

func _ready() -> void:
	cfg = Cfg.LEVELS[Game.current_level]
	lives = cfg["lives"]
	_setup()

func _setup() -> void:
	_progress(0.03, "Generando un cuarto al azar...")
	await get_tree().process_frame
	seed_value = Game.forced_seed if Game.forced_seed != 0 else randi()
	Game.forced_seed = 0
	layout = RoomGen.generate(seed_value, cfg)
	seed_value = layout.seed_value
	obst = layout.rects(true)           # sólidos para el ratón (puede pasar bajo mesas y camas)
	under_cache = layout.under_list()
	cheese_pos = layout.cheese_pos
	_progress(0.08, "Construyendo la habitación...")
	var room := Room.new()
	room.layout = layout
	add_child(room)
	for lk in layout.leaks:
		var ws := WaterStream.new()
		ws.position = lk["o"]
		ws.rotation = (lk["dir"] as Vector2).angle()
		ws.flow_len = lk["len"]
		ws.flow_wid = lk["wid"]
		add_child(ws)
	grid = NavGrid.build(layout, Cfg.MOUSE_R + 2.0, true)
	cat_grid = NavGrid.build(layout, Cfg.CAT_R + 3.0, false)
	cat_grid_open = NavGrid.build(layout, Cfg.CAT_R + 3.0, false)   # modo alerta: sin zonas seguras
	for h in layout.holes:
		cat_grid.mark_circle(h, Cfg.HOLE_SAFE_R)
	cat_grid_ban = cat_grid.clone()
	cat_grid_ban.mark_circle(layout.home, Cfg.HOME_BAN_R)
	await get_tree().process_frame

	_progress(0.14, "Colocando los quesos...")
	for i in cheese_pos.size():
		var c := CheeseItem.new()
		c.idx = i
		c.weight = layout.cheese_w[i]
		c.position = cheese_pos[i]
		add_child(c)
		cheeses.append(c)

	cat = CatActor.new()
	cat.grid = cat_grid
	cat.open_grid = cat_grid_open
	cat.ban_grid = cat_grid_ban
	cat.speed = cfg["cat_speed"]
	cat.spawn = layout.cat_spawn
	cat.position = layout.cat_spawn
	add_child(cat)
	mouse = MouseActor.new()
	mouse.position = layout.start
	add_child(mouse)
	for o in under_cache:
		var u := UnderFurniture.new()
		u.rc = o["r"]
		u.kind = o["k"]
		add_child(u)
		unders.append(u)
	for w in layout.cheese_w:
		total_w += w
	routes = Widgets.RouteLayer.new()
	routes.visible = false
	routes.z_index = 5
	add_child(routes)
	cam = Camera2D.new()
	add_child(cam)
	cam_pos = mouse.position
	cam.position = cam_pos
	hud = Hud.new()
	add_child(hud)
	hud.minimap.lv = self
	hud.set_cheese(0, cheese_pos.size())
	hud.set_load(0)
	hud.set_lives(lives)
	hud.set_home(0, total_w)
	hud.set_stars_cap(3)
	hud.start_pressed.connect(_on_start)
	hud.resume_pressed.connect(_toggle_pause)
	hud.restart_pressed.connect(_on_restart)
	hud.menu_pressed.connect(_on_menu)
	hud.next_pressed.connect(_on_next)
	hud.review_pressed.connect(_enter_review)
	hud.back_pressed.connect(_leave_review)
	await get_tree().process_frame

	# Planificación óptima (cada partida, con los quesos de esta semilla)
	await plan.run(get_tree(), grid, layout, _on_plan_progress)
	limit = plan.opt_time * 2.2 + 25.0
	routes.opt_segments = plan.opt_segments
	routes.cheese_pos = cheese_pos
	routes.opt_order = plan.opt_order
	_progress(0.97, "Preparando la partida...")
	await get_tree().process_frame
	await Game.finish_loading()
	_enter_briefing()

func _progress(p: float, text: String) -> void:
	_prog = maxf(_prog, p)
	Game.set_progress(_prog, text)

func _on_plan_progress(p: float, text: String) -> void:
	_progress(0.2 + p * 0.7, text)

# ------------------------------------------------------------------ estados
func _enter_briefing() -> void:
	state = State.BRIEFING
	var note := "Mapa aleatorio #%d (%s). Mejor plan: %d viaje(s) y %d atajo(s); tu nota depende de qué tan cerca estés de ese tiempo.\n" % [seed_value % 10000, cfg["name"], plan.opt_trips.size(), plan.opt_tunnels]
	note += "Análisis de %d puntos clave: Dijkstra %.1f ms · Floyd-Warshall %d µs · Held-Karp %d µs." % [plan.m_nodes, plan.ms_dijkstra, plan.us_floyd, plan.us_hk]
	var legend := "Tubería rota (agua azul): la corriente te arrastra, más rápido a favor y más lento en contra; al gato no le gusta mojarse.   Suciedad (marrón): media velocidad.   Muros y columnas: hay que rodearlos o usar las puertas.\n"
	legend += "Agujeros y bajo mesas/camas son refugios, pero solo aguantas %d s seguidos si el gato anda cerca: después te saca y pierdes una estrella. Con el gato lejos estás a salvo.\n" % int(Cfg.SHELTER_TIME)
	legend += "La casita es refugio total: al entrar el gato se aleja y puedes quedarte sin límite (el tiempo sigue corriendo).\n"
	legend += "Los agujeros del mismo color se conectan (recargan %.1f s)." % Cfg.HOLE_COOLDOWN
	hud.show_briefing(true, {
		"n": cheese_pos.size(), "w": total_w,
		"trips": int(ceil(float(total_w) / float(Cfg.CAP))),
		"limit": _fmt(limit), "note": note, "legend": legend})

func _on_start() -> void:
	hud.show_briefing(false)
	hud.show_gameplay(true)
	hud.time_limit = limit
	hud.set_time(limit)
	_segments.clear()
	_cur = PackedVector2Array([mouse.position])
	state = State.PLAYING

func _toggle_pause() -> void:
	if state == State.PLAYING:
		state = State.PAUSED
		hud.show_pause(true)
	elif state == State.PAUSED:
		state = State.PLAYING
		hud.show_pause(false)

func _on_restart() -> void:
	Game.forced_seed = seed_value
	Game.go_to("res://scenes/Level.tscn", true)

func _on_menu() -> void:
	Game.go_to("res://scenes/MainMenu.tscn")

func _on_next() -> void:
	Game.forced_seed = 0
	Game.go_to("res://scenes/Level.tscn", true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.PLAYING:
		_toggle_pause()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_target = clampf(zoom_target + 0.1, _zoom_min(), 1.8)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_target = clampf(zoom_target - 0.1, _zoom_min(), 1.8)
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				if state == State.REVIEW:
					_leave_review()
				else:
					_toggle_pause()
			KEY_BACKSPACE:
				if state == State.REVIEW:
					_leave_review()
			KEY_E, KEY_SPACE:
				_try_hole()
			KEY_M:
				hud.minimap.visible = not hud.minimap.visible and state != State.REVIEW
			KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
				zoom_target = clampf(zoom_target + 0.15, _zoom_min(), 1.8)
			KEY_MINUS, KEY_KP_SUBTRACT:
				zoom_target = clampf(zoom_target - 0.15, _zoom_min(), 1.8)

# ------------------------------------------------------------------ bucle
func _process(delta: float) -> void:
	if cam == null:
		return
	delta = minf(delta, 0.05)
	if state == State.PLAYING:
		_play(delta)
	_update_camera(delta)

func _play(delta: float) -> void:
	elapsed += delta
	hud.set_time(limit - elapsed)
	if elapsed >= limit:
		_finish("timeout")
		return
	_move_mouse(delta)
	_update_shelter(delta)
	if state != State.PLAYING:
		return
	_hot_t -= delta
	if _hot_t <= 0.0:
		_hot_t = 1.0
		var hs: Array[Vector2] = [layout.home]
		for c in cheeses:
			if c.visible:
				hs.append(c.position)
		cat.hot_spots = hs
	cat.speed_mult = Cfg.CAT_WATER_SLOW if layout.on_water(cat.position) else 1.0
	# La casita es refugio total: el gato no puede atraparte y, tras un instante, se aleja.
	var at_home := _at_home()
	_home_t = _home_t + delta if at_home else 0.0
	cat.set_retreat(_home_t >= Cfg.HOME_DWELL, layout.home)
	var safe := mouse.in_tunnel or mouse.inv_t > 0.0 or at_home
	cat.tick(delta, mouse.position, safe, mouse.vel)
	if not safe and cat.position.distance_to(mouse.position) < Cfg.CAT_R + Cfg.MOUSE_R - 3.0:
		_caught("cat")
		return
	_pickups()
	_record_trail(delta)
	_update_prompt()

func _move_mouse(delta: float) -> void:
	mouse.hole_cd = maxf(mouse.hole_cd - delta, 0.0)
	mouse.inv_t = maxf(mouse.inv_t - delta, 0.0)
	if mouse.in_tunnel:
		mouse.moving = false
		mouse.in_water = false
		mouse.vel = Vector2.ZERO
		mouse.hide_t -= delta
		if mouse.hide_t <= 0.0:
			_segments.append(_cur)
			mouse.position = mouse.hide_to
			_cur = PackedVector2Array([mouse.position])
			mouse.in_tunnel = false
			mouse.hole_cd = Cfg.HOLE_COOLDOWN
		return
	var dir := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		dir.y += 1.0
	dir = dir.normalized()
	var p := mouse.position
	var flow := layout.water_flow(p)
	var in_water := flow != Vector2.ZERO
	var sp := Cfg.MOUSE_SPEED * maxf(1.0 - Cfg.CARRY_SLOW * float(mouse.weight), 0.3)
	var slow := 1.0
	if layout.rug.has_point(p):
		slow = Cfg.RUG_COST
	if layout.on_dirt(p):
		slow = maxf(slow, Cfg.DIRT_COST)
	sp /= slow
	# tuberia rota: la corriente te arrastra (mas rapido a favor, mas lento en contra, y te lleva aunque no te muevas)
	mouse.vel = dir * sp + flow * Cfg.WATER_PUSH
	mouse.in_water = in_water
	var speed := mouse.vel.length()
	mouse.moving = speed > 8.0
	if speed < 0.5:
		mouse.vel = Vector2.ZERO
		return
	var want := p + mouse.vel * delta
	mouse.position = _resolve(want)
	var face := dir if dir != Vector2.ZERO else (mouse.vel if in_water else Vector2.ZERO)
	if face != Vector2.ZERO:
		mouse.angle = lerp_angle(mouse.angle, face.angle(), 1.0 - exp(-18.0 * delta))

func _at_home() -> bool:
	return not mouse.in_tunnel and mouse.position.distance_to(layout.home) < Cfg.HOME_R

func _under_idx(p: Vector2) -> int:
	for i in under_cache.size():
		if (under_cache[i]["r"] as Rect2).grow(-4.0).has_point(p):
			return i
	return -1

## "under" bajo un mueble, "hole" dentro de la zona segura de un agujero, "" fuera de refugios.
func _refuge_at(p: Vector2) -> String:
	if _under_idx(p) != -1:
		return "under"
	for h in layout.holes:
		if p.distance_to(h) < Cfg.HOLE_SAFE_R:
			return "hole"
	return ""

## Refugios: el aguante solo baja si el gato anda cerca (SHELTER_CAT_R). Con el gato lejos estás a salvo y la barra se recupera.
## Si llega a cero el gato te saca (pierdes vida y una estrella).
func _update_shelter(delta: float) -> void:
	var ui := -1
	if mouse.in_tunnel:
		mouse.sheltered = false
		cat.alert = false
		hud.hide_shelter()
	elif _at_home():
		mouse.sheltered = false
		mouse.shelter_t = Cfg.SHELTER_TIME
		cat.alert = false
		hud.hide_shelter()
	else:
		ui = _under_idx(mouse.position)
		var zone := "under" if ui != -1 else _refuge_at(mouse.position)
		mouse.sheltered = zone != ""
		var cat_near := cat.position.distance_to(mouse.position) < Cfg.SHELTER_CAT_R
		var draining := false
		if zone != "" and mouse.inv_t <= 0.0:
			if cat_near:
				mouse.shelter_t = maxf(mouse.shelter_t - delta, 0.0)
				draining = true
			else:
				mouse.shelter_t = minf(mouse.shelter_t + delta * Cfg.SHELTER_FAR_REGEN, Cfg.SHELTER_TIME)
		elif zone == "":
			mouse.shelter_t = minf(mouse.shelter_t + delta * Cfg.SHELTER_REGEN, Cfg.SHELTER_TIME)
		cat.alert = draining and mouse.shelter_t < 1.3
		var label := "Escondido bajo el mueble" if zone == "under" else "Escondido junto al agujero"
		if zone != "" and not cat_near:
			label += ": el gato está lejos"
		elif draining and mouse.shelter_t < 1.3:
			label = "¡El gato te va a sacar! Muévete"
		elif draining:
			label += ": el gato está cerca"
		hud.set_shelter(mouse.shelter_t / Cfg.SHELTER_TIME, zone != "" or mouse.shelter_t < Cfg.SHELTER_TIME - 0.02, label)
		if draining and mouse.shelter_t <= 0.0:
			_caught("pulled")
	for i in unders.size():
		unders[i].alpha_target = 0.3 if i == ui else 0.74

## Empuja el círculo del ratón fuera de los muebles y lo mantiene dentro de las paredes.
func _resolve(p: Vector2) -> Vector2:
	var r := Cfg.MOUSE_R
	for _i in 3:
		for rc in obst:
			var cp := Vector2(clampf(p.x, rc.position.x, rc.end.x), clampf(p.y, rc.position.y, rc.end.y))
			var d := p - cp
			var l := d.length()
			if l >= r:
				continue
			if l > 0.001:
				p += d / l * (r - l)
			else:
				var dl := p.x - rc.position.x
				var dr := rc.end.x - p.x
				var dt := p.y - rc.position.y
				var db := rc.end.y - p.y
				var m := minf(minf(dl, dr), minf(dt, db))
				if m == dl:
					p.x = rc.position.x - r
				elif m == dr:
					p.x = rc.end.x + r
				elif m == dt:
					p.y = rc.position.y - r
				else:
					p.y = rc.end.y + r
		p.x = clampf(p.x, Cfg.WALL + r, Cfg.ROOM_SIZE.x - Cfg.WALL - r)
		p.y = clampf(p.y, Cfg.WALL + r, Cfg.ROOM_SIZE.y - Cfg.WALL - r)
	return p

func _pickups() -> void:
	if mouse.in_tunnel:
		return
	_heavy_t = maxf(_heavy_t - get_process_delta_time(), 0.0)
	for c in cheeses:
		c.blocked = mouse.weight + c.weight > Cfg.CAP
		if not c.collected and not c.delivered and c.position.distance_to(mouse.position) < Cfg.CHEESE_R:
			if mouse.weight + c.weight > Cfg.CAP:
				if _heavy_t <= 0.0:
					hud.shake_load()
					hud.toast("¡No cabe! Vacía la mochila en la casita", Color(1.0, 0.65, 0.3))
				_heavy_t = 1.2   # no cabe: hay que vaciar la carga en la casita
				continue
			c.set_state(true, false)
			carried_list.append(c.idx)
			collect_order.append(c.idx)
			mouse.carried += 1
			mouse.weight += c.weight
			hud.set_load(mouse.weight)
	if mouse.carried > 0 and mouse.position.distance_to(layout.home) < Cfg.HOME_R:
		var gained := 0
		for i in carried_list:
			cheeses[i].set_state(true, true)
			gained += cheeses[i].weight
		delivered_w += gained
		hud.set_home(delivered_w, total_w)
		hud.toast("+%d de peso en la casita" % gained, Color(0.6, 1.0, 0.6))
		delivered += carried_list.size()
		user_trips.append(carried_list.duplicate())
		carried_list.clear()
		mouse.carried = 0
		mouse.weight = 0
		hud.set_load(0)
		hud.set_cheese(delivered, cheeses.size())
		if delivered >= cheeses.size():
			_finish("done")

func _nearest_hole() -> int:
	var bi := -1
	var bd := Cfg.HOLE_USE_R
	for i in layout.holes.size():
		var d := mouse.position.distance_to(layout.holes[i])
		if d < bd:
			bd = d
			bi = i
	return bi

func _update_prompt() -> void:
	if mouse.in_tunnel:
		hud.set_prompt("")
		return
	if _at_home():
		hud.set_prompt("En casa: estás a salvo, el gato no puede entrar" if cat.retreat else "En casa: estás a salvo", "")
		return
	var h := _nearest_hole()
	if h == -1:
		if _heavy_t > 0.0:
			hud.set_prompt("Demasiado pesado: lleva tu carga a la casita (máx. %d)" % Cfg.CAP, "!")
		else:
			hud.set_prompt("")
	elif mouse.hole_cd > 0.0:
		hud.set_prompt("Agujero recargando... %.1f s" % (ceil(mouse.hole_cd * 10.0) / 10.0), "")
	else:
		var o := RoomData.pair_of(h)
		hud.set_prompt("Entrar al agujero %s%d  >  sales en %s%d" % [char(65 + (h >> 1)), (h & 1) + 1, char(65 + (o >> 1)), (o & 1) + 1], "E")

func _try_hole() -> void:
	if state != State.PLAYING or mouse.in_tunnel or mouse.hole_cd > 0.0:
		return
	var h := _nearest_hole()
	if h == -1:
		return
	mouse.position = layout.holes[h]
	_cur.append(mouse.position)
	mouse.vel = Vector2.ZERO
	mouse.in_tunnel = true
	mouse.hide_t = Cfg.TUNNEL_TIME
	mouse.hide_to = layout.holes[RoomData.pair_of(h)]
	hud.set_prompt("")

func _record_trail(delta: float) -> void:
	_trail_t += delta
	if _trail_t >= 0.1 and not mouse.in_tunnel:
		_trail_t = 0.0
		if _cur.is_empty() or _cur[_cur.size() - 1].distance_to(mouse.position) > 5.0:
			_cur.append(mouse.position)

func _max_stars() -> int:
	return clampi(3 - times_caught, 1, 3)

func _caught(reason: String = "cat") -> void:
	times_caught += 1
	lives -= 1
	hud.set_lives(lives)
	hud.set_stars_cap(_max_stars())
	hud.flash()
	shake_t = 1.0
	for i in carried_list:
		cheeses[i].set_state(false, false)
		collect_order.erase(i)
	carried_list.clear()
	mouse.carried = 0
	mouse.weight = 0
	mouse.vel = Vector2.ZERO
	mouse.shelter_t = Cfg.SHELTER_TIME
	mouse.sheltered = false
	_home_t = 0.0
	hud.hide_shelter()
	hud.set_load(0)
	hud.set_cheese(delivered, cheeses.size())
	if lives <= 0:
		_finish("caught")
		return
	hud.toast(("¡El gato te sacó del escondite!" if reason == "pulled" else "¡Te atrapó el gato!") + "  -1 estrella", Color(1.0, 0.5, 0.4))
	_segments.append(_cur)
	mouse.position = layout.start
	mouse.in_tunnel = false
	_cur = PackedVector2Array([mouse.position])
	mouse.inv_t = 2.5
	cat.reset()

# ------------------------------------------------------------------ resultados
func _fmt(t: float) -> String:
	var s := int(round(t))
	return "%d:%02d" % [s / 60, s % 60]

func _trips_text(trips: Array) -> String:
	var groups: PackedStringArray = []
	for tr in trips:
		var parts: PackedStringArray = []
		for o in tr:
			parts.append(str(int(o) + 1))
		if not parts.is_empty():
			groups.append("(" + ",".join(parts) + ")")
	return " > ".join(groups) if not groups.is_empty() else "-"

func _finish(reason: String) -> void:
	state = State.DONE
	mouse.moving = false
	mouse.sheltered = false
	mouse.in_water = false
	cat.alert = false
	hud.hide_overlays()   # quita barra de refugio, aviso y toast para que no tapen los resultados ni el mapa de rutas
	_segments.append(_cur)
	routes.trail = _segments
	var ok := reason == "done"
	var eff := clampf(plan.opt_time / maxf(elapsed, 0.01), 0.0, 1.0) if ok else 0.0
	var stars := 0
	if ok:
		stars = 3 if eff >= Cfg.STAR3 else (2 if eff >= Cfg.STAR2 else 1)
		stars = mini(stars, _max_stars())   # cada vez que te atrapan pierdes una estrella posible
	Game.submit_stars(Game.current_level, stars)
	var title := "¡Nivel completado!"
	if reason == "caught":
		title = "¡El gato te atrapó!"
	elif reason == "timeout":
		title = "¡Se acabó el tiempo!"
	var diff := plan.greedy_time - plan.opt_time
	var rows := [
		["Tu tiempo", _fmt(elapsed) if ok else "sin completar"],
		["Tiempo óptimo (Held-Karp)", "%.1f s" % plan.opt_time],
		["Eficiencia", "%d %%" % int(round(eff * 100.0))],
		["Voraz (vecino más cercano)", "%.1f s (+%.1f s)" % [plan.greedy_time, diff]],
		["Dificultad / mapa", "%s #%d" % [cfg["name"], seed_value % 10000]],
		["Viajes óptimos (quesos)", _trips_text(plan.opt_trips)],
		["Tus viajes", _trips_text(user_trips)],
		["Atajos en la ruta óptima", str(plan.opt_tunnels)],
		["Veces atrapado (-1 ★ c/u)", str(times_caught)],
	]
	await get_tree().create_timer(0.5).timeout
	hud.show_gameplay(false)
	hud.show_results(title, stars, rows, eff, ok)

func _enter_review() -> void:
	state = State.REVIEW
	hud.hide_results()
	hud.show_review(true)
	routes.visible = true

func _leave_review() -> void:
	state = State.DONE
	routes.visible = false
	hud.show_review(false)
	hud.show_gameplay(false)
	hud.show_results_again()

# ------------------------------------------------------------------ cámara
func view_rect() -> Rect2:
	var half := get_viewport_rect().size / (2.0 * zoom_cur)
	return Rect2(cam_pos - half, half * 2.0)

## Zoom mínimo: nunca mostrar nada fuera del cuarto.
func _zoom_min() -> float:
	var vp := get_viewport_rect().size
	return minf(1.0, maxf(vp.x / Cfg.ROOM_SIZE.x, vp.y / Cfg.ROOM_SIZE.y))

func _clamp_axis(v: float, half: float, size: float) -> float:
	if size <= half * 2.0:
		return size * 0.5
	return clampf(v, half, size - half)

func _update_camera(delta: float) -> void:
	var vp := get_viewport_rect().size
	if state == State.REVIEW:
		zoom_target = minf(vp.x / (Cfg.ROOM_SIZE.x + 30.0), vp.y / (Cfg.ROOM_SIZE.y + 30.0))
	if state != State.REVIEW:
		zoom_target = clampf(zoom_target, _zoom_min(), 1.8)
	zoom_cur = lerpf(zoom_cur, zoom_target, 1.0 - exp(-8.0 * delta))
	var half := vp / (2.0 * zoom_cur)
	var target := Cfg.ROOM_SIZE * 0.5 if state == State.REVIEW else mouse.position
	cam_pos = cam_pos.lerp(target, 1.0 - exp(-10.0 * delta))
	cam_pos.x = _clamp_axis(cam_pos.x, half.x, Cfg.ROOM_SIZE.x)
	cam_pos.y = _clamp_axis(cam_pos.y, half.y, Cfg.ROOM_SIZE.y)
	cam.zoom = Vector2(zoom_cur, zoom_cur)
	cam.position = cam_pos.round()
	if shake_t > 0.0:
		cam.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_t * 14.0
		shake_t = maxf(shake_t - delta * 2.2, 0.0)
	else:
		cam.offset = Vector2.ZERO
