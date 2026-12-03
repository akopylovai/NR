class_name NotebookLevel
extends Node2D

signal star_collected(current: int, total: int)
signal level_won(current: int, total: int)
signal level_failed

const PEN_COLOR := Color("#1a3a8a")
const RED_PEN := Color("#d92626")
const ORANGE_PEN := Color("#e67e22")
const GREEN_PEN := Color("#1e8449")

var level_num: int = 1
var player: StickmanPlayer
var stars_collected: int = 0
var total_stars: int = 0
var finished: bool = false
var moving_platforms: Array[Dictionary] = []
var stars_list: Array[Area2D] = []
var respawn_pos := Vector2(90, 380)

var eraser_node: Area2D = null
var eraser_trigger_x: float = 999999.0
var eraser_stop_x: float = 999999.0
var eraser_active: bool = false
var moon_zone_start_x: float = 999999.0
var base_gravity: float = 1.0

func _ready() -> void:
	var parallax := Parallax2D.new()
	parallax.repeat_size = Vector2(1280, 736)
	parallax.repeat_times = 3
	parallax.z_index = -10
	var grid := Control.new()
	grid.size = Vector2(1280, 736)
	grid.draw.connect(func(): draw_sheet(grid, grid.size))
	parallax.add_child(grid)
	add_child(parallax)

	_load_level_data(level_num)

	player = StickmanPlayer.new()
	player.position = respawn_pos
	player.gravity_scale = base_gravity
	add_child(player)
func _load_level_data(num: int) -> void:
	var plats := []
	var m_plats := []
	var spikes := []
	var springs := []
	var stars := []
	var checks := []
	var span := 5900.0
	var door_pos := Vector2.ZERO

	if num == 1:
		plats = [[240,460,460],[620,420,180],[920,360,160],[1280,380,420],[1980,210,240],[2820,260,340],[3180,360,130],[3460,300,120],[3760,240,120],[4140,320,480],[4620,320,280],[5820,220,420]]
		m_plats = [[1660,360,160,0,-150,2.0],[2320,220,160,180,0,2.2],[4960,320,150,0,-160,2.4],[5320,180,150,180,0,2.5]]
		spikes = [[300,444],[1200,364],[1350,364],[1980,194],[4020,304],[4140,304],[4260,304],[5710,204]]
		stars = [[300,380],[620,360],[920,300],[1275,300],[1660,170],[1980,130],[2410,160],[2880,200],[3180,300],[3460,240],[3760,180],[4140,210],[4960,120],[5410,120],[5820,140]]
		checks = [[2760,252],[4580,312]]
		span = 5950.0
		door_pos = Vector2(5960 + span, 174)
	elif num == 2:
		plats = [[220,460,400],[640,210,260],[1020,440,240],[1380,220,200],[1780,40,320],[2260,260,320],[3140,360,300],[3620,160,300],[4040,420,220],[4420,420,220],[4860,200,420]]
		m_plats = [[2760,180,160,0,150,2.2]]
		springs = [[340,444,-720],[1080,424,-760],[1430,204,-760],[2360,244,-740],[3230,344,-780],[4090,404,-760],[4470,404,-760]]
		spikes = [[640,194],[1740,24],[3080,344],[4760,184],[4880,184]]
		stars = [[340,220],[640,130],[1080,190],[1430,-20],[1840,-20],[2560,40],[2760,120],[3230,120],[3680,100],[4090,180],[4470,180]]
		checks = [[2200,252],[3560,152]]
		span = 5050.0
		door_pos = Vector2(5000 + span, 154)
	elif num == 3:
		base_gravity = 0.52
		plats = [[200,460,340],[760,360,160],[1340,280,160],[2220,200,180],[2880,280,340],[3420,360,150],[4040,260,150],[5340,260,460]]
		m_plats = [[1740,320,160,0,-190,2.4],[4680,240,160,220,0,2.5]]
		spikes = [[1340,264],[4040,244],[5220,244],[5360,244]]
		stars = [[480,280],[1040,180],[1340,140],[1740,80],[2520,80],[2940,220],[3720,180],[4360,110],[4790,160],[5290,140]]
		checks = [[2820,272]]
		span = 5450.0
		door_pos = Vector2(5500 + span, 214)
	else:
		plats = [[240,460,440],[620,400,150],[1280,220,360],[1720,300,340],[2160,80,240],[2560,380,240],[3480,260,360],[4040,340,160],[4660,260,160],[5280,320,220],[5820,240,460]]
		m_plats = [[920,360,160,0,-150,2.2],[2960,180,160,180,0,2.4]]
		springs = [[1820,284,-750],[2620,364,-780],[5340,304,-620]]
		spikes = [[320,444],[1220,204],[1360,204],[2160,64],[4660,244],[5700,224],[5840,224]]
		stars = [[320,380],[620,340],[920,170],[1290,130],[1820,60],[2160,0],[2620,140],[3050,120],[4340,160],[4960,100],[5340,60],[5770,120]]
		checks = [[1660,292],[3420,252],[5800,232]]
		span = 5950.0
		moon_zone_start_x = 3480.0 + span
		eraser_trigger_x = 3550.0
		eraser_stop_x = 5720.0 + span
		_create_eraser(Vector2(-5000, 0))
		door_pos = Vector2(5980 + span, 194)

	for mult in [0.0, 1.0]:
		var dx: float = span * mult
		for p in plats: _platform(Vector2(p[0] + dx, p[1]), p[2])
		for m in m_plats: _moving_platform(Vector2(m[0] + dx, m[1]), m[2], Vector2(m[3], m[4]), m[5] + mult * 0.25)
		for sp in springs: _spring(Vector2(sp[0] + dx, sp[1]), sp[2])
		for sk in spikes: _spikes(Vector2(sk[0] + dx, sk[1]))
		for st in stars: _star(Vector2(st[0] + dx, st[1]))
		for ch in checks: _checkpoint(Vector2(ch[0] + dx, ch[1]))
	_checkpoint(Vector2(span + 120, 452))
	_door(door_pos)
func _create_eraser(pos: Vector2) -> void:
	eraser_node = Area2D.new()
	eraser_node.position = pos
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(220, 1400)
	col.shape = sh
	eraser_node.add_child(col)
	eraser_node.draw.connect(func():
		eraser_node.draw_rect(Rect2(Vector2(-110, -700), Vector2(220, 1400)), Color(0.85, 0.25, 0.25, 0.35), true)
		eraser_node.draw_line(Vector2(110, -700), Vector2(110, 700), RED_PEN, 5.0, false)
	)
	eraser_node.body_entered.connect(func(b):
		if b == player and not finished: _respawn_player()
	)
	add_child(eraser_node)

func _checkpoint(pos: Vector2) -> void:
	var a := Area2D.new()
	a.position = pos
	a.set_meta("active", false)
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(36, 64)
	col.shape = sh
	a.add_child(col)
	a.draw.connect(func():
		var fc := GREEN_PEN if a.get_meta("active") else PEN_COLOR
		a.draw_line(Vector2(0, 0), Vector2(0, -48), PEN_COLOR, 3.0, false)
		a.draw_polyline(PackedVector2Array([Vector2(0, -48), Vector2(24, -38), Vector2(0, -28)]), fc, 3.0, false)
	)
	a.body_entered.connect(func(b):
		if b == player and not a.get_meta("active"):
			a.set_meta("active", true)
			a.queue_redraw()
			respawn_pos = pos + Vector2(0, -45)
			RetroSFX.play(self, "star")
	)
	add_child(a)

func _respawn_player() -> void:
	RetroSFX.play(self, "die")
	player.position = respawn_pos
	player.velocity = Vector2.ZERO
	if is_instance_valid(eraser_node):
		eraser_active = false
		eraser_node.position = Vector2(-5000, 0)

func _physics_process(delta: float) -> void:
	if finished: return
	if is_instance_valid(player):
		if level_num == 4:
			player.gravity_scale = 0.52 if player.position.x >= moon_zone_start_x else 1.0
		if is_instance_valid(eraser_node):
			if not eraser_active and player.position.x >= eraser_trigger_x and player.position.x < eraser_stop_x:
				eraser_active = true
				eraser_node.position = Vector2(player.position.x - 260.0, player.position.y)
			if eraser_active:
				if eraser_node.position.x < eraser_stop_x:
					eraser_node.position.x += 235.0 * delta
					eraser_node.position.y = player.position.y
				else:
					eraser_active = false
					eraser_node.position = Vector2(-5000, 0)
	for mp in moving_platforms:
		mp["time"] += delta * mp["speed"]
		mp["node"].position = mp["start"] + mp["offset"] * ((sin(mp["time"]) + 1.0) * 0.5)
	for s in stars_list:
		if is_instance_valid(s):
			var ph: float = s.get_meta("phase") + delta * 4.0
			s.set_meta("phase", ph)
			s.position.y = s.get_meta("base_y") + sin(ph) * 4.0
	if is_instance_valid(player) and player.position.y > 950:
		_respawn_player()

func _platform(pos: Vector2, w: float) -> StaticBody2D:
	var p := StaticBody2D.new()
	p.position = pos
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(w, 16)
	col.shape = sh
	p.add_child(col)
	p.draw.connect(func(): p.draw_line(Vector2(-w / 2, -8), Vector2(w / 2, -8), PEN_COLOR, 4.0, false))
	add_child(p)
	return p

func _moving_platform(pos: Vector2, w: float, offset: Vector2, speed: float) -> void:
	moving_platforms.append({"node": _platform(pos, w), "start": pos, "offset": offset, "speed": speed, "time": 0.0})

func _spring(pos: Vector2, force: float) -> void:
	var a := Area2D.new()
	a.position = pos
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(36, 16)
	col.shape = sh
	a.add_child(col)
	a.draw.connect(func():
		a.draw_line(Vector2(-16, 8), Vector2(16, 8), GREEN_PEN, 3.0, false)
		a.draw_polyline(PackedVector2Array([Vector2(-12, 8), Vector2(12, 2), Vector2(-12, -4), Vector2(12, -10)]), GREEN_PEN, 3.0, false)
		a.draw_line(Vector2(-18, -10), Vector2(18, -10), GREEN_PEN, 4.0, false)
	)
	a.body_entered.connect(func(b):
		if b == player and not finished: player.bounce(force)
	)
	add_child(a)

func _spikes(pos: Vector2) -> void:
	var a := Area2D.new()
	a.position = pos
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(54, 14)
	col.shape = sh
	a.add_child(col)
	a.draw.connect(func(): a.draw_polyline(PackedVector2Array([Vector2(-30, 8), Vector2(-20, -10), Vector2(-10, 8), Vector2(0, -10), Vector2(10, 8), Vector2(20, -10), Vector2(30, 8)]), RED_PEN, 3.5, false))
	a.body_entered.connect(func(b):
		if b == player and not finished: _respawn_player()
	)
	add_child(a)

func _star(pos: Vector2) -> void:
	total_stars += 1
	var a := Area2D.new()
	a.position = pos
	a.set_meta("base_y", pos.y)
	a.set_meta("phase", randf() * TAU)
	var col := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 16.0
	col.shape = sh
	a.add_child(col)
	a.draw.connect(func():
		var pts := PackedVector2Array()
		for i in range(10):
			var ang := -PI / 2.0 + i * PI / 5.0
			var r := 13.0 if i % 2 == 0 else 5.5
			pts.append(Vector2(cos(ang) * r, sin(ang) * r))
		pts.append(pts[0])
		a.draw_polyline(pts, ORANGE_PEN, 2.5, false)
	)
	a.body_entered.connect(func(b):
		if b == player and not finished:
			stars_collected += 1
			star_collected.emit(stars_collected, total_stars)
			stars_list.erase(a)
			a.queue_free()
	)
	add_child(a)
	stars_list.append(a)

func _door(pos: Vector2) -> void:
	var a := Area2D.new()
	a.position = pos
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(44, 76)
	col.shape = sh
	a.add_child(col)
	a.draw.connect(func():
		a.draw_rect(Rect2(Vector2(-22, -38), Vector2(44, 76)), PEN_COLOR, false, 3.5, false)
		a.draw_circle(Vector2(12, 2), 3.0, PEN_COLOR)
		a.draw_line(Vector2(-10, -52), Vector2(-2, -44), GREEN_PEN, 3.5, false)
		a.draw_line(Vector2(-2, -44), Vector2(12, -60), GREEN_PEN, 3.5, false)
	)
	a.body_entered.connect(func(b):
		if b == player and not finished:
			finished = true
			level_won.emit(stars_collected, total_stars)
	)
	add_child(a)

static func draw_sheet(node: Control, sheet_size: Vector2) -> void:
	node.draw_rect(Rect2(Vector2.ZERO, sheet_size), Color("#fdfbf7"))
	for x in range(0, int(sheet_size.x) + 32, 32):
		node.draw_line(Vector2(x, 0), Vector2(x, sheet_size.y), Color("#cde0f5"), 1.0, false)
	for y in range(0, int(sheet_size.y) + 32, 32):
		node.draw_line(Vector2(0, y), Vector2(sheet_size.x, y), Color("#cde0f5"), 1.0, false)
	var f := ThemeDB.fallback_font
	var ink := Color(0.1, 0.23, 0.54, 0.22)
	var red := Color(0.85, 0.15, 0.15, 0.28)
	node.draw_line(Vector2(96, 224), Vector2(288, 224), ink, 1.5, false)
	node.draw_line(Vector2(192, 256), Vector2(192, 96), ink, 1.5, false)
	var parab := PackedVector2Array()
	for i in range(-12, 13): parab.append(Vector2(192 + i * 6.0, 224 - (i * i * 36.0) * 0.022))
	node.draw_polyline(parab, ink, 1.5, false)
	node.draw_string(f, Vector2(237, 129), "y = x^2", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink)
	node.draw_polyline(PackedVector2Array([Vector2(928, 544), Vector2(1024, 544), Vector2(928, 480), Vector2(928, 544)]), ink, 1.5, false)
	node.draw_string(f, Vector2(918, 586), "a^2 + b^2 = c^2", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink)
	node.draw_string(f, Vector2(544, 128), "E = mc^2", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ink)
	node.draw_string(f, Vector2(896, 160), "sin^2(a) + cos^2(a) = 1", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink)
	node.draw_string(f, Vector2(160, 576), "F = m * a", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink)
	node.draw_string(f, Vector2(576, 512), "g = 1.62", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink)
	node.draw_string(f, Vector2(1088, 96), "Д/З №4", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, red)
	node.draw_string(f, Vector2(64, 96), "См.!", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, red)
