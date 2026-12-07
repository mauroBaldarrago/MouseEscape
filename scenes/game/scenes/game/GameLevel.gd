extends Node2D

# Mundo continuo: las posiciones son Vector2 (pixeles), no celdas.
const WORLD := Vector2(1800, 1140)
const CELL := 30 # solo para navegación A*, invisible en pantalla
const COLS := 60
const ROWS := 38
const MOUSE_SPEED := 255.0
const CAT_SPEED := 218.0
const ACCEL := 1050.0
const FRICTION := 850.0

var rng := RandomNumberGenerator.new()
var mouse_pos := Vector2(115, 990)
var mouse_vel := Vector2.ZERO
var cat_pos := Vector2(1650, 130)
var cat_vel := Vector2.ZERO
var mouse_angle := 0.0
var cat_angle := 0.0
var time_left := 150.0
var elapsed := 0.0
var holes: Array = []
var cheeses: Array = []
var carrying := 0
var delivered := 0
var score := 0
var home_pos := Vector2(115, 990)
var obstacles: Array = []
var blocked := {}
var hidden_until := -1.0
var hidden_hole_id := -1
var last_known := Vector2.ZERO
var cat_path: Array[Vector2i] = []
var path_timer := 0.0
var patrol_target := Vector2.ZERO
var message := "Visita todos los refugios. Acércate a un agujero y pulsa ESPACIO para esconderte."
var running := false
var paused := false
var camera_pos := Vector2.ZERO
var anim_time := 0.0
var greedy_target: Dictionary = {}

func _ready() -> void:
    rng.randomize()
    generate_world()
    camera_pos = _camera_target(mouse_pos)
    running = true

func generate_world() -> void:
    holes.clear(); cheeses.clear(); obstacles.clear(); blocked.clear()
    carrying = 0; delivered = 0; score = 0
    mouse_pos = Vector2(115, 990); cat_pos = Vector2(1650, 130)
    time_left = 180.0; elapsed = 0.0; hidden_until = -1.0; hidden_hole_id = -1
    # Obstáculos orgánicos agrupados, dejando despejados inicio, gato y refugios.
    for cluster in range(13):
        var center := Vector2(rng.randf_range(180, WORLD.x-180), rng.randf_range(180, WORLD.y-180))
        if center.distance_to(mouse_pos) < 210 or center.distance_to(cat_pos) < 210: continue
        var count := rng.randi_range(3, 8)
        for i in range(count):
            var p := center + Vector2(rng.randf_range(-75,75), rng.randf_range(-65,65))
            if p.distance_to(mouse_pos) < 100 or p.distance_to(cat_pos) < 110: continue
            if p.x < 35 or p.y < 35 or p.x > WORLD.x-35 or p.y > WORLD.y-35: continue
            if obstacles.any(func(o): return o.position.distance_to(p) < 78.0): continue
            var kind := "rock" if rng.randf() < 0.25 else "tree"
            obstacles.append({"position":p, "kind":kind, "radius":rng.randf_range(20,29), "phase":rng.randf_range(0,TAU)})
    # Agujeros repartidos y no superpuestos con obstáculos.
    var tries := 0
    while holes.size() < 10 and tries < 3000:
        tries += 1
        var p := Vector2(rng.randf_range(120,WORLD.x-120),rng.randf_range(100,WORLD.y-100))
        if p.distance_to(mouse_pos) < 170 or p.distance_to(cat_pos) < 190: continue
        if holes.any(func(h): return h.position.distance_to(p) < 170): continue
        if obstacles.any(func(o): return o.position.distance_to(p) < 55): continue
        holes.append({"position":p, "visited":false, "id":holes.size()+1, "pair":-1})
    for i in range(0, holes.size(), 2):
        if i + 1 < holes.size():
            holes[i].pair = i + 1
            holes[i + 1].pair = i
    # Quesos en posiciones despejadas.
    tries = 0
    while cheeses.size() < 12 and tries < 4000:
        tries += 1
        var cp := Vector2(rng.randf_range(90,WORLD.x-90),rng.randf_range(90,WORLD.y-90))
        if cp.distance_to(mouse_pos) < 100 or cp.distance_to(cat_pos) < 120: continue
        if obstacles.any(func(o): return o.position.distance_to(cp) < 65.0): continue
        if holes.any(func(h): return h.position.distance_to(cp) < 65.0): continue
        if cheeses.any(func(c): return c.position.distance_to(cp) < 80.0): continue
        cheeses.append({"position":cp,"collected":false,"phase":rng.randf_range(0,TAU)})
    _rebuild_navigation()
    camera_pos = _camera_target(mouse_pos)
    greedy_target = GreedyTarget.nearest(mouse_pos, holes)
    message = "Explora los 10 refugios. El gato no puede verte mientras estés escondido."

func _rebuild_navigation() -> void:
    blocked.clear()
    for y in range(ROWS):
        for x in range(COLS):
            var p := Vector2((x+0.5)*CELL,(y+0.5)*CELL)
            for o in obstacles:
                if p.distance_to(o.position) < o.radius + 9:
                    blocked[Vector2i(x,y)] = true
                    break

func _process(delta: float) -> void:
    if not running or paused: return
    elapsed += delta; time_left -= delta; anim_time += delta
    if time_left <= 0:
        time_left = 0; running = false; message = "¡Tiempo agotado! Pulsa R para generar otro mapa."
    _update_mouse(delta)
    _collect_cheeses()
    _update_cat(delta)
    camera_pos = camera_pos.lerp(_camera_target(mouse_pos), 1.0 - exp(-7.0*delta))
    camera_pos.x = clamp(camera_pos.x,0,WORLD.x-1280)
    camera_pos.y = clamp(camera_pos.y,0,WORLD.y-720)
    queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo: return
    if event.keycode == KEY_R:
        generate_world(); camera_pos = _camera_target(mouse_pos); running = true; return
    if event.keycode == KEY_P:
        paused = not paused; return
    if event.keycode == KEY_SPACE and running:
        if is_hidden():
            _exit_tunnel()
        else:
            var hole = _nearest_available_hole()
            if not hole.is_empty() and mouse_pos.distance_to(hole.position) < 48:
                var hole_index := holes.find(hole)
                hole.visited = true
                hidden_hole_id = hole_index
                hidden_until = elapsed + 2.0
                last_known = mouse_pos
                mouse_vel = Vector2.ZERO
                message = "¡Escondido! El gato perdió tu rastro."
                greedy_target = GreedyTarget.nearest(mouse_pos, holes)
                if holes.all(func(h): return h.visited):
                    running = false; message = "¡Victoria! Visitaste todos los refugios. Pulsa R para jugar otra vez."
            else:
                message = "Acércate a un agujero libre para esconderte."

func _update_mouse(delta: float) -> void:
    if is_hidden():
        mouse_vel = Vector2.ZERO
        if elapsed >= hidden_until:
            _exit_tunnel()
        return
    var input := Vector2.ZERO
    input.x = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
    input.y = Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
    if Input.is_key_pressed(KEY_D): input.x += 1
    if Input.is_key_pressed(KEY_A): input.x -= 1
    if Input.is_key_pressed(KEY_S): input.y += 1
    if Input.is_key_pressed(KEY_W): input.y -= 1
    input = input.normalized()
    var speed := MOUSE_SPEED / (1.0 + float(carrying) * 0.055)
    if input != Vector2.ZERO:
        mouse_vel = mouse_vel.move_toward(input*speed, ACCEL*delta)
        mouse_angle = lerp_angle(mouse_angle,input.angle(),min(1.0,12.0*delta))
    else:
        mouse_vel = mouse_vel.move_toward(Vector2.ZERO,FRICTION*delta)
    _move_with_collisions(true, mouse_vel*delta)

func _move_with_collisions(is_mouse: bool, motion: Vector2) -> void:
    var pos := mouse_pos if is_mouse else cat_pos
    var radius := 13.0 if is_mouse else 15.0
    var candidate := pos + Vector2(motion.x,0)
    if not _hits_obstacle(candidate,radius): pos.x = candidate.x
    candidate = pos + Vector2(0,motion.y)
    if not _hits_obstacle(candidate,radius): pos.y = candidate.y
    pos.x = clamp(pos.x,radius,WORLD.x-radius); pos.y = clamp(pos.y,radius,WORLD.y-radius)
    if is_mouse: mouse_pos = pos
    else: cat_pos = pos

func _hits_obstacle(p: Vector2, radius: float) -> bool:
    for o in obstacles:
        var collision_radius: float = o.radius * (0.43 if o.kind == "tree" else 0.82)
        var center: Vector2 = o.position + Vector2(0,14 if o.kind == "tree" else 0)
        if p.distance_to(center) < radius + collision_radius: return true
    return false

func _update_cat(delta: float) -> void:
    path_timer -= delta
    var target := mouse_pos if not is_hidden() else last_known
    if is_hidden() and cat_pos.distance_to(last_known) < 100:
        if patrol_target == Vector2.ZERO or cat_pos.distance_to(patrol_target)<30:
            patrol_target = Vector2(rng.randf_range(100,WORLD.x-100),rng.randf_range(100,WORLD.y-100))
        target = patrol_target
    if path_timer <= 0:
        path_timer = 0.65
        var start := Vector2i(clampi(int(cat_pos.x/CELL),0,COLS-1),clampi(int(cat_pos.y/CELL),0,ROWS-1))
        var goal := Vector2i(clampi(int(target.x/CELL),0,COLS-1),clampi(int(target.y/CELL),0,ROWS-1))
        cat_path = AStarPath.find_path(start,goal,COLS,ROWS,blocked)
    var waypoint := target
    if cat_path.size() > 1:
        waypoint = (Vector2(cat_path[1])+Vector2(0.5,0.5))*CELL
        if cat_pos.distance_to(waypoint)<18 and cat_path.size()>2: cat_path.remove_at(0)
    var direction := (waypoint-cat_pos).normalized()
    cat_vel = cat_vel.move_toward(direction*CAT_SPEED,650*delta)
    if direction != Vector2.ZERO: cat_angle = lerp_angle(cat_angle,direction.angle(),min(1.0,7*delta))
    _move_with_collisions(false,cat_vel*delta)
    if not is_hidden() and cat_pos.distance_to(mouse_pos)<27:
        running = false; message = "¡El gato te atrapó! Pulsa R para reintentar."

func is_hidden() -> bool:
    return hidden_until > elapsed

func _camera_target(target: Vector2) -> Vector2:
    return Vector2(clamp(target.x - 640.0, 0.0, WORLD.x - 1280.0), clamp(target.y - 360.0, 0.0, WORLD.y - 720.0))

func _collect_cheeses() -> void:
    if is_hidden(): return
    for cheese in cheeses:
        if not cheese.collected and mouse_pos.distance_to(cheese.position) < 27.0:
            cheese.collected = true
            carrying += 1
            score += 5
            message = "¡Queso recogido! Carga: %d. Llévalo a la casita." % carrying
    if mouse_pos.distance_to(home_pos) < 55.0 and carrying > 0:
        delivered += carrying
        score += carrying * 20
        message = "¡Entregaste %d quesos! Total: %d/12." % [carrying, delivered]
        carrying = 0
        if delivered >= 12:
            running = false
            message = "¡Victoria! Entregaste todos los quesos. Pulsa R."

func _exit_tunnel() -> void:
    if hidden_hole_id >= 0 and hidden_hole_id < holes.size():
        var pair_index: int = holes[hidden_hole_id].pair
        if pair_index >= 0 and pair_index < holes.size():
            mouse_pos = holes[pair_index].position + Vector2(38, 0)
            holes[pair_index].visited = true
        else:
            mouse_pos = holes[hidden_hole_id].position + Vector2(42, 0)
    hidden_until = -1.0
    hidden_hole_id = -1
    mouse_vel = Vector2.ZERO
    message = "¡Saliste por el túnel conectado!"
    if holes.size() > 0 and holes.all(func(h): return h.visited):
        running = false
        message = "¡Victoria! Visitaste todos los refugios. Pulsa R para jugar otra vez."

func _nearest_available_hole() -> Dictionary:
    var best := {}; var dist := INF
    for h in holes:
        if h.visited: continue
        var d: float = mouse_pos.distance_to(h.position)
        if d < dist: dist=d; best=h
    return best

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO,Vector2(1280,720)),Color("#18291f"))
    draw_set_transform(-camera_pos)
    _draw_world()
    draw_set_transform(Vector2.ZERO)
    _draw_hud()

func _draw_world() -> void:
    # Base natural con variaciones orgánicas, sin líneas ni celdas.
    draw_rect(Rect2(Vector2.ZERO,WORLD),Color("#65984d"))
    for i in range(180):
        var x := fposmod(float(i*197+43),WORLD.x); var y := fposmod(float(i*313+71),WORLD.y)
        draw_circle(Vector2(x,y),rng_noise_radius(i),Color(0.50,0.69,0.34,0.13))
    # Senderos decorativos curvos.
    var path := PackedVector2Array([Vector2(0,850),Vector2(350,790),Vector2(620,900),Vector2(960,770),Vector2(1280,830),Vector2(1800,700)])
    draw_polyline(path,Color("#b6a078"),68,true); draw_polyline(path,Color("#c7ae80"),52,true)
    # Pequeñas manchas de hierba.
    for i in range(220):
        var x := fposmod(float(i*83+19),WORLD.x); var y := fposmod(float(i*149+33),WORLD.y)
        draw_line(Vector2(x,y),Vector2(x-3,y-8),Color("#a5c66b",0.48),2)
    var ordered_obstacles := obstacles.duplicate()
    ordered_obstacles.sort_custom(func(a, b): return a.position.y < b.position.y)
    for o in ordered_obstacles:
        if o.kind == "tree": _draw_tree(o.position,o.radius,o.phase)
        else: _draw_rock(o.position,o.radius)
    for h in holes: _draw_hole(h)
    _draw_home(home_pos)
    for cheese in cheeses:
        if not cheese.collected: _draw_cheese(cheese)
    if not is_hidden(): _draw_mouse(mouse_pos,mouse_angle)
    _draw_cat(cat_pos,cat_angle)
    if not greedy_target.is_empty() and not greedy_target.visited:
        draw_arc(greedy_target.position,40,0,TAU,48,Color("#ffd166",0.85),3,true)

func rng_noise_radius(i: int) -> float:
    return 18.0 + float((i*17)%30)

func _draw_tree(p: Vector2,r: float,phase: float) -> void:
    draw_ellipse(p+Vector2(8,15),Vector2(r*1.0,r*0.48),Color(0,0,0,0.22))
    draw_rect(Rect2(p+Vector2(-7,-3),Vector2(14,30)),Color("#795337"))
    draw_circle(p+Vector2(-r*0.25,-r*0.15),r*0.82,Color("#285b37"))
    draw_circle(p+Vector2(r*0.28,-r*0.28),r*0.72,Color("#397b43"))
    draw_circle(p+Vector2(0,-r*0.55),r*0.7,Color("#4f914e"))
    draw_circle(p+Vector2(-r*0.22,-r*0.7),r*0.22,Color("#75ad58",0.7))

func _draw_rock(p: Vector2,r: float) -> void:
    draw_ellipse(p+Vector2(5,10),Vector2(r,r*0.5),Color(0,0,0,0.2))
    var pts := PackedVector2Array([p+Vector2(-r,-r*.1),p+Vector2(-r*.55,-r*.8),p+Vector2(r*.25,-r),p+Vector2(r,.0),p+Vector2(r*.55,r*.65),p+Vector2(-r*.65,r*.7)])
    draw_colored_polygon(pts,Color("#7b8580")); draw_polyline(pts+[pts[0]],Color("#4e5a53"),3,true)
    draw_line(p+Vector2(-r*.4,-r*.3),p+Vector2(r*.2,-r*.65),Color("#b2b8a7"),3)

func _draw_hole(h: Dictionary) -> void:
    var p: Vector2 = h.position
    draw_ellipse(p+Vector2(0,9),Vector2(31,18),Color("#3b5734"))
    draw_ellipse(p,Vector2(28,18),Color("#b08b5f"))
    draw_ellipse(p+Vector2(0,-2),Vector2(22,13),Color("#30251e"))
    draw_ellipse(p+Vector2(0,-3),Vector2(16,8),Color("#080d0a"))
    if h.visited:
        draw_line(p+Vector2(19,-5),p+Vector2(19,-45),Color("#765039"),4)
        draw_colored_polygon(PackedVector2Array([p+Vector2(19,-45),p+Vector2(46,-37),p+Vector2(19,-29)]),Color("#ef5656"))
    else:
        draw_string(ThemeDB.fallback_font,p+Vector2(-4,5),str(h.id),HORIZONTAL_ALIGNMENT_CENTER,-1,12,Color("#fff1ce"))

func _draw_cheese(c: Dictionary) -> void:
    var p: Vector2 = c.position + Vector2(0, sin(anim_time * 3.0 + c.phase) * 3.0)
    draw_ellipse(p + Vector2(0,10), Vector2(16,6), Color(0,0,0,0.20))
    var pts := PackedVector2Array([p+Vector2(-14,8),p+Vector2(-10,-8),p+Vector2(13,-11),p+Vector2(16,5)])
    draw_colored_polygon(pts, Color("#ffd34e"))
    draw_polyline(pts, Color("#bd841d"), 2.0, true)
    draw_circle(p+Vector2(-4,0),3,Color("#c38b24"))
    draw_circle(p+Vector2(7,-5),2.5,Color("#c38b24"))

func _draw_home(p: Vector2) -> void:
    draw_ellipse(p+Vector2(3,25),Vector2(42,14),Color(0,0,0,0.22))
    draw_colored_polygon(PackedVector2Array([p+Vector2(-37,0),p+Vector2(0,-35),p+Vector2(37,0)]),Color("#a94d3e"))
    draw_rect(Rect2(p+Vector2(-29,0),Vector2(58,39)),Color("#e4c58e"))
    draw_rect(Rect2(p+Vector2(-9,17),Vector2(18,22)),Color("#81553b"))
    draw_rect(Rect2(p+Vector2(-24,8),Vector2(11,12)),Color("#8dc7d4"))

func _draw_mouse(p: Vector2,angle: float) -> void:
    draw_set_transform(p,angle)
    draw_ellipse(Vector2(-3,8),Vector2(18,10),Color(0,0,0,0.2))
    draw_line(Vector2(-13,0),Vector2(-27,-5+sin(anim_time*9)*3),Color("#d98fa0"),4)
    draw_circle(Vector2(-8,-10),8,Color("#aaa49b")); draw_circle(Vector2(7,-10),8,Color("#aaa49b"))
    draw_circle(Vector2(-8,-10),4,Color("#eea8b5")); draw_circle(Vector2(7,-10),4,Color("#eea8b5"))
    draw_ellipse(Vector2.ZERO,Vector2(17,12),Color("#d5d0c5")); draw_circle(Vector2(11,-1),8,Color("#d5d0c5"))
    draw_circle(Vector2(13,-4),1.8,Color("#171717")); draw_circle(Vector2(13,2),1.8,Color("#171717")); draw_circle(Vector2(19,0),2.2,Color("#ec8297"))
    draw_set_transform(Vector2.ZERO)

func _draw_cat(p: Vector2,angle: float) -> void:
    draw_set_transform(p,angle)
    draw_ellipse(Vector2(-2,10),Vector2(22,12),Color(0,0,0,0.2))
    draw_line(Vector2(-16,1),Vector2(-28,-7+sin(anim_time*7)*4),Color("#b85e25"),6)
    draw_ellipse(Vector2.ZERO,Vector2(19,14),Color("#d97732"))
    draw_circle(Vector2(13,0),11,Color("#e68b3e"))
    draw_colored_polygon(PackedVector2Array([Vector2(5,-7),Vector2(7,-20),Vector2(16,-9)]),Color("#d97732"))
    draw_colored_polygon(PackedVector2Array([Vector2(17,-7),Vector2(24,-18),Vector2(25,-4)]),Color("#d97732"))
    draw_circle(Vector2(15,-3),2,Color("#171717")); draw_circle(Vector2(15,3),2,Color("#171717")); draw_circle(Vector2(23,0),2,Color("#f2c0a5"))
    draw_set_transform(Vector2.ZERO)

func draw_ellipse(center: Vector2,size: Vector2,color: Color) -> void:
    draw_set_transform(center)
    draw_set_transform(Vector2.ZERO)
    var points := PackedVector2Array()
    for i in range(24):
        var a := TAU*float(i)/24.0
        points.append(center+Vector2(cos(a)*size.x,sin(a)*size.y))
    draw_colored_polygon(points,color)

func _draw_hud() -> void:
    draw_rect(Rect2(20,18,500,84),Color(0.07,0.09,0.07,0.82),true,14)
    draw_string(ThemeDB.fallback_font,Vector2(40,48),"MOUSE ESCAPE",HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color("#fff0d8"))
    var visited := holes.filter(func(h): return h.visited).size()
    draw_string(ThemeDB.fallback_font,Vector2(40,78),"Refugios: %d/%d    Quesos: %d/12" % [visited,holes.size(),delivered],HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("#f5b65d"))
    draw_string(ThemeDB.fallback_font,Vector2(40,101),"Carga: %d    Tiempo: %03d s    Puntos: %d" % [carrying,int(time_left),score],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#fff0d8"))
    draw_rect(Rect2(20,116,500,50),Color(0.07,0.09,0.07,0.78),true,10)
    draw_string(ThemeDB.fallback_font,Vector2(36,146),message,HORIZONTAL_ALIGNMENT_LEFT,470,14,Color("#fff0d8"))
    # Minimapa transparente.
    var r := Rect2(1040,18,220,145)
    draw_rect(r,Color(0.04,0.08,0.06,0.72),true,10)
    for o in obstacles:
        var q := Vector2(1048+o.position.x/WORLD.x*204,26+o.position.y/WORLD.y*129)
        draw_circle(q,2.2,Color("#71836a"))
    for h in holes:
        var q := Vector2(1048+h.position.x/WORLD.x*204,26+h.position.y/WORLD.y*129)
        draw_circle(q,3.5,Color("#63d58b") if h.visited else Color("#17130f"))
    draw_circle(Vector2(1048+cat_pos.x/WORLD.x*204,26+cat_pos.y/WORLD.y*129),4,Color("#ef5350"))
    draw_circle(Vector2(1048+mouse_pos.x/WORLD.x*204,26+mouse_pos.y/WORLD.y*129),4,Color("#53c9ef"))
    draw_string(ThemeDB.fallback_font,Vector2(1045,184),"WASD mover · ESPACIO túnel · P pausa · R reiniciar",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("#f1e8d8"))
