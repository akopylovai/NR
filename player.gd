extends Node2D

const INK := Color("#1a3a8a")

var world_pos := Vector2.ZERO
var vx := 0.0
var vy := 0.0
var on_floor := false
var dir := 1
var jumps := 2
var spin := false
var spin_ang := 0.0
var meters := 0
var slide_t := 0.0
var slide_buf := 0.0
var fast_drop := false
var land_t := 0.0
var land_pos := Vector2.ZERO

var grab_plat: Dictionary = {}
var grab_t := 0.0
var grab_side := 1
var grab_cd := 0.0

var run_t := 0.0
var step_t := 0.0
var slide_snd_t := 0.0
var t0 := 0.0

func reset_state(start_pos: Vector2, grounded := false) -> void:
	world_pos = start_pos
	vx = 0.0
	vy = 0.0
	on_floor = grounded
	dir = 1
	jumps = 2
	spin = false
	spin_ang = 0.0
	meters = 0
	slide_t = 0.0
	slide_buf = 0.0
	fast_drop = false
	land_t = 0.0
	grab_plat = {}
	grab_t = 0.0
	grab_cd = 0.0
	run_t = 0.0

func jump(sfx: Node) -> void:
	if not grab_plat.is_empty():
		grab_plat = {}
		grab_t = 0.0
		grab_cd = 0.18
		jumps = 2
	if jumps > 0:
		slide_t = 0.0
		slide_buf = 0.0
		fast_drop = false
		vy = -430.0
		on_floor = false
		jumps -= 1
		if jumps == 0:
			spin = true
			spin_ang = 0.0
			sfx.jump(true)
		else:
			sfx.jump(false)

func slide(sfx: Node) -> void:
	if not grab_plat.is_empty():
		grab_plat = {}
		grab_t = 0.0
		grab_cd = 0.25
		vy = 180.0
		return
	if on_floor:
		slide_t = 0.48
		slide_buf = 0.0
		slide_snd_t = 0.0
		sfx.slide()
	else:
		slide_buf = 0.35
		fast_drop = true
		spin = false
		vy = maxf(vy + 320.0, 680.0)
		sfx.noise(0.06, 0.32, 0.08)

func step_physics(dt: float, move_dir: float, hold_down: bool, plats: Array, sfx: Node) -> void:
	t0 += dt
	if slide_buf > 0.0: slide_buf -= dt
	if land_t > 0.0: land_t -= dt
	if grab_cd > 0.0: grab_cd -= dt
	if slide_t > 0.0:
		slide_t -= dt
		if hold_down and on_floor:
			slide_t = maxf(slide_t, 0.08)

	var spd := 430.0 if slide_t > 0.0 else 350.0

	if not grab_plat.is_empty():
		if grab_plat.gone:
			grab_plat = {}
			grab_t = 0.0
		else:
			grab_t += dt
			var prog: float = minf(1.0, grab_t / 0.24)
			var edge_x: float = grab_plat.x - grab_side * (grab_plat.w * 0.5)
			var top_y: float = grab_plat.y - 8.0
			dir = grab_side
			vx = 0.0
			vy = 0.0
			on_floor = false
			spin = false
			fast_drop = false
			world_pos.x = edge_x - grab_side * (14.0 - 26.0 * prog)
			world_pos.y = top_y + 14.0 - 52.0 * prog
			if prog >= 1.0:
				var finished_plat := grab_plat
				grab_plat = {}
				grab_t = 0.0
				world_pos.y = top_y - 38.0
				on_floor = true
				jumps = 2
				land_t = 0.16
				land_pos = Vector2(world_pos.x, top_y)
				sfx.land(false)
				if finished_plat.get("type") == "frag" and finished_plat.ft == 0.0:
					finished_plat.ft = 0.01
					sfx.crack()
	else:
		vx = dir * spd if slide_t > 0.0 else move_dir * spd
		if move_dir != 0.0 and slide_t <= 0.0:
			dir = int(sign(move_dir))
		var prev_y := world_pos.y
		var was_floor := on_floor
		vy += 980.0 * dt
		world_pos += Vector2(vx, vy) * dt
		on_floor = false

		for b in plats:
			if not b.gone and vy >= 0.0 and absf(world_pos.x - b.x) <= b.w * 0.5 + 10.0:
				if prev_y + 38.0 <= b.y - 4.0 and world_pos.y + 38.0 >= b.y - 8.0:
					var hard_drop := fast_drop or vy > 650.0
					world_pos.y = b.y - 46.0
					vy = 0.0
					on_floor = true
					jumps = 2
					spin = false
					fast_drop = false
					if not was_floor:
						land_t = 0.34 if hard_drop else 0.20
						land_pos = Vector2(world_pos.x, b.y - 8.0)
						sfx.land(hard_drop)
					if b.type == "frag" and b.ft == 0.0:
						b.ft = 0.01
						sfx.crack()
					if slide_buf > 0.0:
						slide_t = 0.48
						slide_buf = 0.0
						slide_snd_t = 0.0
						sfx.slide()

		if not on_floor and not fast_drop and slide_t <= 0.0 and grab_cd <= 0.0 and vy > -240.0:
			for b in plats:
				if b.gone:
					continue
				var top_y: float = b.y - 8.0
				var dy := world_pos.y - top_y
				if dy >= -12.0 and dy <= 46.0:
					var left_edge: float = b.x - b.w * 0.5
					var right_edge: float = b.x + b.w * 0.5
					if dir >= 0 and world_pos.x >= left_edge - 22.0 and world_pos.x <= left_edge + 8.0 and vx >= 0.0:
						grab_plat = b; grab_side = 1; grab_t = 0.0; spin = false; vx = 0.0; vy = 0.0
						world_pos = Vector2(left_edge - 14.0, top_y + 14.0)
						if b.type == "frag" and b.ft == 0.0: b.ft = 0.01; sfx.crack()
						sfx.grab()
						break
					if dir <= 0 and world_pos.x <= right_edge + 22.0 and world_pos.x >= right_edge - 8.0 and vx <= 0.0:
						grab_plat = b; grab_side = -1; grab_t = 0.0; spin = false; vx = 0.0; vy = 0.0
						world_pos = Vector2(right_edge + 14.0, top_y + 14.0)
						if b.type == "frag" and b.ft == 0.0: b.ft = 0.01; sfx.crack()
						sfx.grab()
						break

	if on_floor and absf(vx) > 10.0 and slide_t <= 0.0:
		run_t += dt * (absf(vx) / 350.0) * 13.8
	if on_floor and slide_t > 0.0:
		slide_snd_t += dt
		if slide_snd_t > 0.12: slide_snd_t = 0.0; sfx.slide()
	elif on_floor and absf(vx) > 20.0:
		step_t += dt
		if step_t > 0.228: step_t = 0.0; sfx.step()
	else:
		step_t = 0.14

	if spin:
		spin_ang += dt * 16.0
		if spin_ang >= TAU:
			spin = false
			spin_ang = 0.0
	queue_redraw()

func _wbl(s: float) -> float:
	return sin(s * 12.98 + floorf(t0 * 5.0) * 78.23) * 0.2

func _seg(a: Vector2, b: Vector2, d: Vector2, k: float) -> void:
	var p1 := b + Vector2(_wbl(k), _wbl(k + 1.0))
	var p2 := d + Vector2(_wbl(k + 2.0), _wbl(k + 3.0))
	draw_line(a, p1, INK, 4.0, true)
	draw_line(p1, p2, INK, 4.0, true)

func _draw() -> void:
	if spin:
		rotation = spin_ang * dir
	elif slide_t <= 0.0 and grab_plat.is_empty():
		rotation = 0.14 * dir if vx != 0.0 else 0.0
	else:
		rotation = 0.0

	var s1 := sin(run_t)
	var c1 := cos(run_t)
	var s2 := sin(run_t + PI)
	var c2 := cos(run_t + PI)

	if not grab_plat.is_empty():
		var pr: float = minf(1.0, grab_t / 0.24)
		var hx := 14.0 - 12.0 * pr
		var hy := -14.0 + 20.0 * pr
		draw_arc(Vector2(-2.0 + 4.0 * pr, -22.0 - 4.0 * pr), 9.0, 0.0, TAU, 20, INK, 4.0, true)
		draw_line(Vector2(-2.0 + 4.0 * pr, -13.0 - 4.0 * pr), Vector2(8.0 * pr, 10.0 - 2.0 * pr), INK, 4.0, true)
		_seg(Vector2(4.0 * pr, -9.0 - 2.0 * pr), Vector2(hx - 3.0, hy - 10.0), Vector2(hx, hy), 18.0)
		_seg(Vector2(4.0 * pr, -9.0 - 2.0 * pr), Vector2(hx - 8.0, hy - 6.0), Vector2(hx - 4.0, hy), 22.0)
		_seg(Vector2(8.0 * pr, 10.0 - 2.0 * pr), Vector2(10.0 + 2.0 * pr, 22.0 - 2.0 * pr), Vector2(4.0 + 2.0 * pr, 34.0 + 4.0 * pr), 10.0)
		_seg(Vector2(8.0 * pr, 10.0 - 2.0 * pr), Vector2(-4.0 + 6.0 * pr, 24.0 + 2.0 * pr), Vector2(-8.0 + 10.0 * pr, 37.0 + pr), 14.0)
	elif slide_t > 0.0:
		draw_arc(Vector2(-18.0, 18.0), 9.0, 0.0, TAU, 20, INK, 4.0, true)
		draw_line(Vector2(-10.0, 22.0), Vector2(6.0, 33.0), INK, 4.0, true)
		_seg(Vector2(6.0, 33.0), Vector2(22.0, 35.0), Vector2(36.0, 36.0), 10.0)
		_seg(Vector2(6.0, 33.0), Vector2(-4.0, 38.0), Vector2(-16.0, 37.0), 14.0)
		_seg(Vector2(-6.0, 24.0), Vector2(-16.0, 34.0), Vector2(-26.0, 38.0), 18.0)
		_seg(Vector2(-6.0, 24.0), Vector2(6.0, 29.0), Vector2(16.0, 27.0), 22.0)
	elif fast_drop:
		draw_arc(Vector2(0.0, -8.0), 9.0, 0.0, TAU, 20, INK, 4.0, true)
		draw_line(Vector2(0.0, 1.0), Vector2(0.0, 18.0), INK, 4.0, true)
		_seg(Vector2(0.0, 18.0), Vector2(12.0, 14.0), Vector2(8.0, 28.0), 10.0)
		_seg(Vector2(0.0, 18.0), Vector2(-6.0, 16.0), Vector2(-10.0, 30.0), 14.0)
		_seg(Vector2(0.0, 5.0), Vector2(15.0, 11.0), Vector2(11.0, 24.0), 18.0)
		_seg(Vector2(0.0, 5.0), Vector2(-13.0, 13.0), Vector2(-9.0, 26.0), 22.0)
	else:
		draw_arc(Vector2(0.0, -26.0), 9.0, 0.0, TAU, 20, INK, 4.0, true)
		draw_line(Vector2(0.0, -17.0), Vector2(0.0, 8.0), INK, 4.0, true)
		if spin:
			_seg(Vector2(0.0, 8.0), Vector2(10.0, 14.0), Vector2(2.0, 24.0), 10.0)
			_seg(Vector2(0.0, 8.0), Vector2(12.0, 12.0), Vector2(4.0, 22.0), 14.0)
			_seg(Vector2(0.0, -11.0), Vector2(9.0, -7.0), Vector2(12.0, 8.0), 18.0)
			_seg(Vector2(0.0, -11.0), Vector2(11.0, -7.0), Vector2(14.0, 8.0), 22.0)
		elif not on_floor:
			_seg(Vector2(0.0, 8.0), Vector2(4.0, 21.0), Vector2(-6.0, 33.0), 10.0)
			_seg(Vector2(0.0, 8.0), Vector2(12.0, 18.0), Vector2(7.0, 31.0), 14.0)
			_seg(Vector2(0.0, -11.0), Vector2(-11.0, -17.0), Vector2(-18.0, -26.0), 18.0)
			_seg(Vector2(0.0, -11.0), Vector2(11.0, -17.0), Vector2(18.0, -28.0), 22.0)
		elif absf(vx) > 10.0:
			_seg(Vector2(0.0, 8.0), Vector2(s1 * 9.0 + 4.0, 23.0 - maxf(0.0, c1) * 4.0), Vector2(s1 * 14.0 - maxf(0.0, c1) * 4.0, 38.0 - maxf(0.0, c1) * 6.0), 10.0)
			_seg(Vector2(0.0, 8.0), Vector2(s2 * 9.0 + 4.0, 23.0 - maxf(0.0, c2) * 4.0), Vector2(s2 * 14.0 - maxf(0.0, c2) * 4.0, 38.0 - maxf(0.0, c2) * 6.0), 14.0)
			_seg(Vector2(0.0, -11.0), Vector2(s2 * 9.0 - 2.0, 1.0), Vector2(s2 * 14.0 + 4.0, 9.0), 18.0)
			_seg(Vector2(0.0, -11.0), Vector2(s1 * 9.0 - 2.0, 1.0), Vector2(s1 * 14.0 + 4.0, 9.0), 22.0)
		else:
			_seg(Vector2(0.0, 8.0), Vector2(-2.0, 23.0), Vector2(-4.0, 38.0), 10.0)
			_seg(Vector2(0.0, 8.0), Vector2(4.0, 23.0), Vector2(4.0, 38.0), 14.0)
			_seg(Vector2(0.0, -11.0), Vector2(-8.0, 0.0), Vector2(-11.0, 13.0), 18.0)
			_seg(Vector2(0.0, -11.0), Vector2(8.0, 0.0), Vector2(11.0, 13.0), 22.0)
