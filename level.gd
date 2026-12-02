class_name NotebookLevel
extends Node2D

signal star_collected(current: int, total: int)
signal level_won(current: int, total: int)
signal level_failed

const PEN_COLOR := Color("#1a3a8a")
const RED_PEN := Color("#d92626")
const ORANGE_PEN := Color("#e67e22")
const GREEN_PEN := Color("#1e8449")

var player: StickmanPlayer
var stars_collected: int = 0
var total_stars: int = 0
var finished: bool = false
var moving_platforms: Array[Dictionary] = []
var stars_list: Array[Area2D] = []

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

	player = StickmanPlayer.new()
	player.position = Vector2(90, 380)
	add_child(player)

func _physics_process(delta: float) -> void:
	if finished:
		return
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
