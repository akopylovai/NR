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
var eraser_node: Area2D = null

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

	var grav := 1.0
	if level_num == 1:
		_build_level_1()
	elif level_num == 2:
		_build_level_2()
	elif level_num == 3:
		grav = 0.52
		_build_level_3()
	else:
		_build_level_4()

	player = StickmanPlayer.new()
	player.position = Vector2(90, 380)
	player.gravity_scale = grav
	add_child(player)

func _build_level_1() -> void:
	_platform(Vector2(220, 460), 420)
	_spikes(Vector2(290, 444))
	_star(Vector2(290, 380))
	_platform(Vector2(560, 410), 130)
	_star(Vector2(560, 355))
	_platform(Vector2(790, 350), 120)
	_star(Vector2(790, 295))
	_platform(Vector2(1140, 380), 420)
	_spikes(Vector2(1060, 364))
	_spikes(Vector2(1210, 364))
	_star(Vector2(1135, 310))
	_moving_platform(Vector2(1500, 320), 160, Vector2(0, -140), 2.2)
	_star(Vector2(1500, 140))
	_platform(Vector2(1820, 190), 240)
	_spikes(Vector2(1820, 174))
	_star(Vector2(1820, 110))
	_platform(Vector2(2180, 340), 130)
	_star(Vector2(2180, 280))
	_moving_platform(Vector2(2460, 320), 150, Vector2(160, 0), 2.5)
	_star(Vector2(2540, 260))
	_platform(Vector2(2920, 300), 380)
	_spikes(Vector2(2820, 284))
	_door(Vector2(3030, 254))

func _build_level_2() -> void:
	_platform(Vector2(200, 460), 360)
	_spring(Vector2(310, 444), -720.0)
	_star(Vector2(310, 240))
	_platform(Vector2(580, 220), 220)
	_spikes(Vector2(580, 204))
	_star(Vector2(580, 140))
	_platform(Vector2(920, 420), 260)
	_spring(Vector2(990, 404), -780.0)
	_star(Vector2(990, 180))
	_moving_platform(Vector2(1260, 180), 150, Vector2(180, 0), 2.4)
	_star(Vector2(1350, 120))
	_platform(Vector2(1740, 380), 340)
	_spikes(Vector2(1660, 364))
	_spring(Vector2(1840, 364), -750.0)
	_star(Vector2(1840, 160))
	_platform(Vector2(2180, 200), 320)
	_spikes(Vector2(2120, 184))
	_door(Vector2(2280, 154))

func _build_level_3() -> void:
	_platform(Vector2(180, 460), 300)
	_star(Vector2(420, 300))
	_platform(Vector2(660, 380), 140)
	_star(Vector2(890, 220))
	_platform(Vector2(1140, 320), 140)
	_spikes(Vector2(1140, 304))
	_star(Vector2(1140, 170))
	_moving_platform(Vector2(1480, 340), 140, Vector2(0, -180), 2.8)
	_star(Vector2(1480, 110))
	_platform(Vector2(1920, 240), 150)
	_star(Vector2(2180, 140))
	_platform(Vector2(2520, 300), 380)
	_spikes(Vector2(2420, 284))
	_spikes(Vector2(2520, 284))
	_door(Vector2(2650, 254))

func _build_level_4() -> void:
	_platform(Vector2(260, 460), 500)
	_spikes(Vector2(340, 444))
	_star(Vector2(340, 380))
	_platform(Vector2(680, 420), 220)
	_star(Vector2(680, 360))
	_spring(Vector2(740, 404), -680.0)
	_platform(Vector2(1050, 260), 280)
	_star(Vector2(1050, 200))
	_platform(Vector2(1480, 360), 340)
	_spikes(Vector2(1440, 344))
	_star(Vector2(1550, 300))
	_platform(Vector2(1860, 310), 180)
	_star(Vector2(1860, 250))
	_platform(Vector2(2260, 280), 420)
	_spikes(Vector2(2160, 264))
	_door(Vector2(2400, 234))
	_create_eraser(Vector2(-240, 300))
func _create_eraser(pos: Vector2) -> void:
	eraser_node = Area2D.new()
	eraser_node.position = pos
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(180, 1200)
	col.shape = sh
	eraser_node.add_child(col)
	eraser_node.draw.connect(func():
		eraser_node.draw_rect(Rect2(Vector2(-90, -600), Vector2(180, 1200)), Color(0.85, 0.25, 0.25, 0.35), true)
		eraser_node.draw_line(Vector2(90, -600), Vector2(90, 600), RED_PEN, 5.0, false)
	)
	eraser_node.body_entered.connect(func(b):
		if b == player and not finished:
			finished = true
			level_failed.emit()
	)
	add_child(eraser_node)

func _physics_process(delta: float) -> void:
	if finished:
		return
	if is_instance_valid(eraser_node):
		eraser_node.position.x += 255.0 * delta
		if is_instance_valid(player):
			eraser_node.position.y = player.position.y
	for mp in moving_platforms:
		mp["time"] += delta * mp["speed"]
		mp["node"].position = mp["start"] + mp["offset"] * ((sin(mp["time"]) + 1.0) * 0.5)
	for s in stars_list:
		if is_instance_valid(s):
			var ph: float = s.get_meta("phase") + delta * 4.0
			s.set_meta("phase", ph)
			s.position.y = s.get_meta("base_y") + sin(ph) * 4.0
	if is_instance_valid(player) and player.position.y > 950:
		finished = true
		level_failed.emit()

func _platform(pos: Vector2, w: float) -> StaticBody2D:
	var p := StaticBody2D.new()
	p.position = pos
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(w, 16)
	col.shape = sh
	p.add_child(col)
	p.draw.connect(func():
		p.draw_line(Vector2(-w / 2, -8), Vector2(w / 2, -8), PEN_COLOR, 4.0, false)
	)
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
		if b == player and not finished:
			player.bounce(force)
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
	a.draw.connect(func():
		a.draw_polyline(PackedVector2Array([Vector2(-30, 8), Vector2(-20, -10), Vector2(-10, 8), Vector2(0, -10), Vector2(10, 8), Vector2(20, -10), Vector2(30, 8)]), RED_PEN, 3.5, false)
	)
	a.body_entered.connect(func(b):
		if b == player and not finished:
			finished = true
			level_failed.emit()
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

	var font := ThemeDB.fallback_font
	var ink := Color(0.1, 0.23, 0.54, 0.22)
	var red_ink := Color(0.85, 0.15, 0.15, 0.28)

	var ox := 192.0
	var oy := 224.0
	node.draw_line(Vector2(ox - 96, oy), Vector2(ox + 96, oy), ink, 1.5, false)
	node.draw_line(Vector2(ox, oy + 32), Vector2(ox, oy - 128), ink, 1.5, false)
	var parab := PackedVector2Array()
	for i in range(-12, 13):
		var px := i * 6.0
		var py := -(px * px) * 0.022
		parab.append(Vector2(ox + px, oy + py))
	node.draw_polyline(parab, ink, 1.5, false)
	node.draw_string(font, Vector2(ox + 45, oy - 95), "y = x^2", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink)

	var tx := 928.0
	var ty := 544.0
	node.draw_polyline(PackedVector2Array([Vector2(tx, ty), Vector2(tx + 96, ty), Vector2(tx, ty - 64), Vector2(tx, ty)]), ink, 1.5, false)
	node.draw_string(font, Vector2(tx - 18, ty - 26), "a", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
	node.draw_string(font, Vector2(tx + 44, ty + 18), "b", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
	node.draw_string(font, Vector2(tx + 54, ty - 38), "c", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
	node.draw_string(font, Vector2(tx - 10, ty + 42), "a^2 + b^2 = c^2", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink)

	node.draw_string(font, Vector2(544, 128), "E = mc^2", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ink)
	node.draw_string(font, Vector2(896, 160), "sin^2(a) + cos^2(a) = 1", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink)
	node.draw_string(font, Vector2(160, 576), "F = m * a", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink)
	node.draw_string(font, Vector2(576, 512), "g = 1.62", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink)
	node.draw_string(font, Vector2(1088, 96), "Д/З №4", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, red_ink)
	node.draw_string(font, Vector2(64, 96), "См.!", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, red_ink)
